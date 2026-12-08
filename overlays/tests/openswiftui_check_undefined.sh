#!/bin/sh
# Tests overlays/OpenSwiftUI/check-undefined.py with a stand-in llvm-nm, so that it needs no Mach-O file: an nm that fails
# must fail the check (it used to print "ok: 0 imported names"), a name nothing defines and that is not allowed fails it,
# the allowed names pass, and an allowed name that is not imported (or is defined) fails it, as the allow list says.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
script=$here/../OpenSwiftUI/check-undefined.py
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
mkdir "$work/libs"
: > "$work/image"

nm_prints() { # <exit code> <imported names...>: a stand-in llvm-nm
	code=$1; shift
	{
		echo '#!/bin/sh'
		echo 'case "$1" in -u) '"for n in $*; do echo \"U \$n\"; done"'; exit '"$code"';; *) exit 0;; esac'
	} > "$work/llvm-nm"
	chmod +x "$work/llvm-nm"
}
allow() { printf '%s\n' "# comment" "$@" > "$work/allow.txt"; }
run() { python3 "$script" "$work/llvm-nm" "$work/allow.txt" "$work/image" "$work/libs" > "$work/out.txt" 2>&1; }
expect() { # expect <pass|fail> <label>
	want=$1; label=$2
	if run; then got=pass; else got=fail; fi
	if [ "$got" = "$want" ]; then echo "ok: $label"; else echo "FAIL: $label (got $got)"; sed 's/^/    /' "$work/out.txt"; fail=1; fi
}

nm_prints 1 _a; allow _a
expect fail "an nm that fails does not read as nothing imported"
nm_prints 0; allow _a
expect fail "an image that imports nothing is refused"
nm_prints 0 _a _b; allow _a
expect fail "a name nothing defines and that is not allowed fails"
grep -q "_b" "$work/out.txt" || { echo "FAIL: the name is not reported"; fail=1; }
nm_prints 0 _a _b; allow _a _b
expect pass "allowed names pass"
nm_prints 0 _a; allow _a _gone
expect fail "an allowed name that is not imported fails"
nm_prints 0 _a; allow
expect fail "an empty allow list still rejects undefined symbols"

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_check_undefined"; else echo "FAIL: openswiftui_check_undefined"; exit 1; fi
