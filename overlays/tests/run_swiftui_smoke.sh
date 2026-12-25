#!/bin/sh
# Builds swiftui_smoke.swift against the SwiftUI module of a build tree, links it against an installed tree, and runs it in a
# Darling guest without DYLD_INSERT_LIBRARIES, and checks what dyld does when it loads the framework.
# CTest runs it (openswiftui_smoke) when DARLING_OPENSWIFTUI_TEST_ROOT and DARLING_OPENSWIFTUI_TEST_DARLING are given.
#
#   run_swiftui_smoke.sh <build dir of the swift overlays> <swiftc> <sdk> <root: installed libexec/darling> <darling> <ld64>
#                        <overlay module dir> <swift resource dir> <stdlib module dir>
set -eu

[ $# -eq 9 ] || { echo "usage: $0 <build dir> <swiftc> <sdk> <root> <darling> <ld64> <module dir> <resource dir> <stdlib module dir> (9 arguments, got $#)" >&2; exit 2; }

here=$(cd "$(dirname "$0")" && pwd)
build=$1; swiftc=$2; sdk=$3; root=$4; darling=$5; ld=$6; modules=$7; resource=$8; stdlib=$9
# The architecture is the one of the module directory (<build>/swift-overlay-modules/<arch>).
arch=$(basename "$modules")
work=$(mktemp -d)
prefix=$work/prefix
# The guest's darlingserver stays up after the last shell and holds the overlay mount of the prefix, which leaves the prefix (about
# 40 MB) and the server behind at every run. Shutting the server down first lets the prefix go. What stays is the overlay's work
# directory, <prefix>.workdir/private/work, which the kernel makes owned by root with no permissions: it is empty, rm cannot remove
# it, and it must not turn the result of the test into a failure (the exit status is the one of the checks).
cleanup() {
	status=$?
	DARLING_ROOTLESS=1 DPREFIX="$prefix" timeout 60 "$darling" shutdown >/dev/null 2>&1 || true
	rm -rf "$work" 2>/dev/null || echo "note: $work/prefix.workdir holds the overlay work directory of the guest prefix (owned by root, empty); remove it with sudo" >&2
	exit $status
}
trap cleanup EXIT
# darlingserver binds <prefix>/.darlingserver.sock, and a socket path longer than 107 bytes is cut: two prefixes would then share a
# socket ("Failed to bind socket: Address already in use"). A temporary directory that is too deep is refused here.
[ ${#prefix} -le 80 ] || { echo "error: $prefix is too long for a socket path: set TMPDIR to a shorter directory" >&2; exit 2; }
fail=0
check() { label=$1; shift; if "$@" >/dev/null 2>&1; then echo "ok: $label"; else echo "FAIL: $label"; fail=1; fi; }

common="-target $arch-apple-macosx26.0 -sdk $sdk -resource-dir $resource -I $stdlib -I $modules -module-cache-path $work/cache
	-Xcc -iframework -Xcc $sdk/System/Library/Frameworks/CoreServices.framework/Frameworks -swift-version 5"
compile_and_link() { # <source> <output> [extra ld inputs...]
	src=$1; out=$2; shift 2
	# shellcheck disable=SC2086
	"$swiftc" -c $common @"$build/openswiftui-test-flags.rsp" -o "$out.o" "$src" 2> "$work/compile.log" || { grep -a "error" "$work/compile.log"; exit 1; }
	"$ld" -arch $arch -platform_version macos 26.0 26.0 -syslibroot "$root" -o "$out" "$out.o" -L "$root/usr/lib" -L "$root/usr/lib/swift" \
		-F "$root/System/Library/Frameworks" -lSystem -lobjc "$@" 2>&1 | grep -av "^ld: warning" || true
}
framework=$root/System/Library/Frameworks
check "SwiftUICore.framework exists" test -f "$framework/SwiftUICore.framework/Versions/A/SwiftUICore"
nm_tool=$(dirname "$swiftc")/llvm-nm
otool_tool=$(dirname "$swiftc")/llvm-otool
check 'SwiftUICore exports _$s7SwiftUI4ViewMp' sh -c '"$1" -gU --defined-only --arch="$2" "$3" | grep -q " _\$s7SwiftUI4ViewMp$"' _ "$nm_tool" "$arch" "$framework/SwiftUICore.framework/Versions/A/SwiftUICore"
check 'SwiftUI exports _$s7SwiftUI13NSHostingViewCMn' sh -c '"$1" -gU --defined-only --arch="$2" "$3" | grep -q " _\$s7SwiftUI13NSHostingViewCMn$"' _ "$nm_tool" "$arch" "$framework/SwiftUI.framework/Versions/A/SwiftUI"
check 'SwiftUI does not locally define _$s7SwiftUI4ViewMp' sh -c 'out=$("$1" -gU --defined-only --arch="$2" "$3") || exit 1; ! printf "%s\n" "$out" | grep -q " _\$s7SwiftUI4ViewMp$"' _ "$nm_tool" "$arch" "$framework/SwiftUI.framework/Versions/A/SwiftUI"
check "SwiftUI re-exports SwiftUICore" sh -c '"$1" -arch "$2" -l "$3" | grep -A2 LC_REEXPORT_DYLIB | grep -q "/System/Library/Frameworks/SwiftUICore.framework/Versions/A/SwiftUICore"' _ "$otool_tool" "$arch" "$framework/SwiftUI.framework/Versions/A/SwiftUI"
compile_and_link "$here/swiftui_smoke.swift" "$work/smoke" "$framework/SwiftUI.framework/Versions/A/SwiftUI" \
	"$framework/Combine.framework/Versions/A/Combine" "$framework/Symbols.framework/Versions/A/Symbols" \
	"$framework/DeveloperToolsSupport.framework/Versions/A/DeveloperToolsSupport"
compile_and_link "$here/swiftui_load.swift" "$work/load" "$framework/Combine.framework/Versions/A/Combine"

guest() { # <collect missing: yes|no> <program> [args]
	collect=$1; prog=$2; shift 2
	if [ "$collect" = yes ]; then missing="DARLING_DYLD_COLLECT_MISSING=/Volumes/SystemRoot$work/missing.txt"; else missing="DARLING_NOTHING=1"; fi
	DARLING_ROOTLESS=1 DPREFIX="$prefix" DARLING_DISABLE_PTRAUTH=1 timeout 300 "$darling" shell env "$missing" \
		"/Volumes/SystemRoot$prog" "$@"
}
guest yes "$work/smoke" > "$work/smoke.out" 2>&1 && smoke=0 || smoke=$?
grep -a "ok:\|FAIL:\|PASS:" "$work/smoke.out" | tail -3
check "the smoke program passes without DYLD_INSERT_LIBRARIES" test "$smoke" -eq 0 -a "$(grep -ac '^PASS: swiftui_smoke' "$work/smoke.out")" -eq 1
# The allow list is what this build cannot find; a root that is older than the build (a CoreFoundation or Foundation without
# the names the build had) lists more, and the names are printed.
# No file means nothing was collected; any other failure of grep (exit 2) is an error, not an empty list.
: > "$work/missing-names.txt"
if [ -f "$work/missing.txt" ]; then
	grep -aE "SwiftUI(Core)?\.framework" "$work/missing.txt" > "$work/missing-lines.txt" || [ $? -eq 1 ]
	cut -f2 "$work/missing-lines.txt" | sort -u > "$work/missing-names.txt"
fi
rc=0
unexpected=$(grep -avxFf "$here/../OpenSwiftUI/undefined-allowlist.txt" "$work/missing-names.txt") || rc=$?
[ "$rc" -le 1 ] || { echo "FAIL: grep of the allow list failed ($rc)"; fail=1; }
[ -z "$unexpected" ] || echo "names dyld lists as missing that are not on the allow list (is the root the one this build was installed into?): $unexpected"
check "dyld lists only the allowed names as missing" test -z "$unexpected"
# What a program that loads SwiftUI gets while the framework imports names Darling does not have, without the collection
# of missing names: swiftui_load.swift calls dlopen, which returns an error that can be read.
guest no "$work/load" > "$work/load.out" 2>&1 && load=0 || load=$?
tail -4 "$work/load.out"
check "a program that dlopens SwiftUI without the missing names collected survives (with an error it can read when names are missing)" test "$load" -eq 0 -a "$(grep -ac '^probe survived' "$work/load.out")" -eq 1

# A program that links SwiftUI, strongly or weakly, and runs without the missing names collected. dyld stops it only while a
# name that is bound at load is missing: when the root has every name (the allow list is empty, or the root defines what it
# lists) nothing stops it and these two checks do not apply.
if [ -s "$work/missing-names.txt" ]; then
	compile_and_link "$here/swiftui_load.swift" "$work/weak" "$framework/Combine.framework/Versions/A/Combine" \
		-weak_library "$framework/SwiftUI.framework/Versions/A/SwiftUI"
	guest no "$work/smoke" > "$work/strong.out" 2>&1 && strong=0 || strong=$?
	guest no "$work/weak" > "$work/weaklink.out" 2>&1 && weaklink=0 || weaklink=$?
	# dyld stops a program that links the framework, strongly or weakly, at the first missing name; only dlopen returns an error.
	check "a program that links SwiftUI strongly is stopped by dyld while names are missing" \
		test "$strong" -ne 0 -a "$(grep -ac 'dyld: Symbol not found' "$work/strong.out")" -ge 1
	check "a program that links SwiftUI weakly is stopped as well" \
		test "$weaklink" -ne 0 -a "$(grep -ac 'dyld: Symbol not found' "$work/weaklink.out")" -ge 1
else
	echo "skip: no name is missing in this root, so dyld has nothing to stop a program that links SwiftUI at"
	guest no "$work/smoke" > "$work/strong.out" 2>&1 && strong=0 || strong=$?
	check "a program that links SwiftUI strongly runs when no name is missing" \
		test "$strong" -eq 0 -a "$(grep -ac '^PASS: swiftui_smoke' "$work/strong.out")" -eq 1
fi

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_smoke"; else echo "FAIL: openswiftui_smoke"; exit 1; fi
