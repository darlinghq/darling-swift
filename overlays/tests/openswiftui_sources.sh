#!/bin/sh
# Fetches the OpenSwiftUI sources with overlays/OpenSwiftUI/fetch-sources.cmake and checks the result against pins.cmake:
# every checkout is at its pinned commit, every patch is applied (a marker line from each patch is in the tree), a second
# run changes nothing and a pin that is not a commit is refused. Needs git, cmake and network access to GitHub.
#
#   overlays/tests/openswiftui_sources.sh [<scratch directory>]
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dir=$here/../OpenSwiftUI
scratch=${1:-$(mktemp -d)}
mkdir -p "$scratch"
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
# One marker per patch of each project: a line that only the patch adds.
check "OpenSwiftUI 0001: CADisplayLink category is gated" grep -q "OPENSWIFTUI" "$(tree OpenSwiftUI)/Sources/OpenSwiftUI_SPI/Shims/QuartzCore/CoreAnimation_Private.h"
check "OpenSwiftUI 0004: contentShape exists" test -f "$(tree OpenSwiftUI)/Sources/OpenSwiftUICore/Event/Responder/ContentShapeModifier.swift"
check "OpenSwiftUI 0005: mask effect exists" test -f "$(tree OpenSwiftUI)/Sources/OpenSwiftUICore/Render/RendererEffect/MaskEffect.swift"
check "OpenSwiftUI 0009: DragGesture exists" test -f "$(tree OpenSwiftUI)/Sources/OpenSwiftUI/Event/Gesture/DragGesture.swift"
check "OpenAttributeGraph 0001: archiveJSON is compiled out" grep -q "OPENATTRIBUTEGRAPH_DARLING" "$(tree OpenAttributeGraph)/Sources/OpenAttributeGraph/Graph/Graph.swift"
check "OpenAttributeGraph 0002: ctzll" grep -q "__builtin_ctzll" "$(tree OpenAttributeGraph)/Sources/OpenAttributeGraphCxx/Data/table.cpp"
check "OpenRenderBox 0001: Optional alias" grep -q "ORB::Optional" "$(tree OpenRenderBox)/Sources/OpenRenderBoxCxx/Color/ColorSpace.cpp"
check "OpenRenderBox 0002: public CGPathApply" grep -q "cgPathFromStorage" "$(tree OpenRenderBox)/Sources/OpenRenderBoxCxx/Path/ORBPathCallbacks.cpp"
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

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_sources"; else echo "FAIL: openswiftui_sources"; exit 1; fi
