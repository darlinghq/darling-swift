#!/bin/sh
# Fetches the OpenSwiftUI sources with overlays/OpenSwiftUI/fetch-sources.cmake and checks the result against pins.cmake:
# every checkout is at its pinned commit, every patch is applied and changes something the pin does not have, a second
# run changes nothing, a pin that is not a commit is refused, and nothing needs network access that is already there. Needs
# python3, git, cmake and network access to GitHub.
#
#   overlays/tests/openswiftui_sources.sh [<scratch directory>]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dir=$here/../OpenSwiftUI
if [ $# -ge 1 ]; then
	scratch=$1
	mkdir -p "$scratch"
else
	scratch=$(mktemp -d)
	trap 'rm -rf "$scratch"' EXIT
fi
dest=$scratch/sources
fail=0
check() { # check <label> <command...>
	label=$1; shift
	if "$@" >/dev/null 2>&1; then echo "ok: $label"; else echo "FAIL: $label"; fail=1; fi
}

cmake -DOPENSWIFTUI_DEST="$dest" -P "$dir/fetch-sources.cmake" > "$scratch/first.log" 2>&1 || { cat "$scratch/first.log"; echo "FAIL: fetch"; exit 1; }

# The entries of pins.cmake: name|url|commit|paths
sed -n 's/^[[:space:]]*"\([^|"]*\)|[^|"]*|\([0-9a-f]\{40\}\)|.*"$/\1 \2/p' "$dir/pins.cmake" > "$scratch/pins.txt"
[ "$(wc -l < "$scratch/pins.txt")" -eq 7 ] || { echo "FAIL: pins.cmake does not list 7 sources"; exit 1; }
while read -r name commit; do
	tree=$(ls -d "$dest/$name"-"$(echo "$commit" | cut -c1-12)"-* 2>/dev/null | head -1)
	check "$name is checked out" test -f "$tree/.fetched"
	check "$name is at $commit" test "$(git -C "$tree" rev-parse HEAD)" = "$commit"
done < "$scratch/pins.txt"

tree() { ls -d "$dest/$1"-[0-9a-f]*; }
# Every patch is applied and changes something that the pin does not have; and no patch is missing (the counts are the
# patches of this directory: adding or removing one means changing the number here).
for project in OpenSwiftUI:15 OpenAttributeGraph:7 OpenRenderBox:1; do
	name=${project%%:*}; want=${project##*:}
	check "$name has $want patches" test "$(ls "$dir/patches/$name"/*.patch | wc -l)" -eq "$want"
	check "$name: every patch is applied and changes the pin" python3 "$here/openswiftui_patch_check.py" "$dir/patches/$name" "$(tree "$name")"
done
check "swift: the runtime headers are there" test -f "$(tree swift)/include/swift/Runtime/CMakeConfig.h.in"
check "swift: only the sparse paths are checked out" test ! -d "$(tree swift)/lib"
check "unpatched projects have no changes" test -z "$(git -C "$(tree OpenObservation)" status --porcelain --untracked-files=no)"

# Idempotent: nothing is fetched again.
cmake -DOPENSWIFTUI_DEST="$dest" -P "$dir/fetch-sources.cmake" > "$scratch/second.log" 2>&1
check "a second run fetches nothing" test "$(grep -c "Fetching" "$scratch/second.log")" -eq 0

# A pin that is not a commit stops the fetch instead of building something else.
mkdir -p "$scratch/bad/patches"
sed 's/0f791a97a64ac82ded659fd5475876a25e2d6001/0000000000000000000000000000000000000001/' "$dir/pins.cmake" > "$scratch/bad/pins.cmake"
cp "$dir/fetch-sources.cmake" "$scratch/bad/"
if cmake -DOPENSWIFTUI_DEST="$scratch/bad-dest" -P "$scratch/bad/fetch-sources.cmake" > "$scratch/bad.log" 2>&1; then
	echo "FAIL: a pin that is not a commit was accepted"; fail=1
else
	echo "ok: a pin that is not a commit is refused"
fi

# Without network access a complete directory is used as it is, and an empty one fails clearly and leaves no source behind.
offline() { HTTPS_PROXY=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 GIT_TERMINAL_PROMPT=0 "$@"; }
check "a complete directory needs no network access" offline cmake -DOPENSWIFTUI_DEST="$dest" -P "$dir/fetch-sources.cmake"
if offline cmake -DOPENSWIFTUI_DEST="$scratch/offline" -P "$dir/fetch-sources.cmake" > "$scratch/offline.log" 2>&1; then
	echo "FAIL: a fetch without network access succeeded"; fail=1
else
	echo "ok: a fetch without network access fails"
fi
check "the failed fetch left no source directory" test -z "$(ls -d "$scratch"/offline/*-[0-9a-f]*-[0-9a-f]* 2>/dev/null | grep -v '\.partial\.' || true)"
check "the next run is not blocked by what was left over" test "$(cmake -DOPENSWIFTUI_DEST="$scratch/offline" -P "$dir/fetch-sources.cmake" 2>&1 | grep -c 'Fetching OpenSwiftUI')" -eq 1
check "sources.cmake holds paths relative to itself" test -z "$(grep -c "$scratch" "$dest/sources.cmake" | grep -v '^0$' || true)"

# A complete directory needs no git, and is checked to be the pinned commit.
mkdir -p "$scratch/nogit"; ln -sf "$(command -v cmake)" "$scratch/nogit/cmake"
check "a complete directory needs no git" env PATH="$scratch/nogit" "$scratch/nogit/cmake" -DOPENSWIFTUI_DEST="$dest" -P "$dir/fetch-sources.cmake"
cp -a "$dest/swift-log-"* "$scratch/swiftlog.keep"
stamp=$(ls -d "$dest"/swift-log-[0-9a-f]*)/.fetched
echo 0000000000000000000000000000000000000001 > "$stamp"
if cmake -DOPENSWIFTUI_DEST="$dest" -P "$dir/fetch-sources.cmake" > "$scratch/tamper.log" 2>&1; then
	echo "FAIL: a directory whose stamp is not the pinned commit was accepted"; fail=1
else
	echo "ok: a directory whose stamp is not the pinned commit is refused"
fi
cat "$scratch/swiftlog.keep/.fetched" > "$stamp"
# Two fetches into one directory at once both end well.
cmake -DOPENSWIFTUI_DEST="$scratch/concurrent" -P "$dir/fetch-sources.cmake" > "$scratch/c1.log" 2>&1 & p1=$!
cmake -DOPENSWIFTUI_DEST="$scratch/concurrent" -P "$dir/fetch-sources.cmake" > "$scratch/c2.log" 2>&1 & p2=$!
wait $p1 && r1=0 || r1=$?
wait $p2 && r2=0 || r2=$?
check "two fetches into one directory both succeed" test "$r1" -eq 0 -a "$r2" -eq 0
check "and leave a complete tree" test -f "$(ls -d "$scratch"/concurrent/swift-log-[0-9a-f]*)/.fetched"

# The guard on the checkout: a pin that is not a full commit id (here a branch name, which fetches fine) is not accepted,
# whatever it resolves to. A local repository makes the fetch itself succeed, so it is the guard that has to refuse.
git init -q "$scratch/guard-repo"
git -C "$scratch/guard-repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m one
git -C "$scratch/guard-repo" branch -M main
mkdir -p "$scratch/guard/patches"
cp "$dir/fetch-sources.cmake" "$scratch/guard/"
printf 'set(OPENSWIFTUI_SOURCES "guard|file://%s|main|")\n' "$scratch/guard-repo" > "$scratch/guard/pins.cmake"
if cmake -DOPENSWIFTUI_DEST="$scratch/guard-dest" -P "$scratch/guard/fetch-sources.cmake" > "$scratch/guard.log" 2>&1; then
	echo "FAIL: a checkout that is not the pinned commit was accepted"; fail=1
elif tr "\n" " " < "$scratch/guard.log" | grep -q "not the *pinned"; then
	echo "ok: a checkout that is not the pinned commit is refused by the guard"
else
	echo "FAIL: the fetch failed, but not at the guard"; fail=1
fi

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_sources"; else echo "FAIL: openswiftui_sources"; exit 1; fi
