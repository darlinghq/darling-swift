#!/bin/sh
# Builds swiftui_smoke.swift against the SwiftUI module of a build tree, links it against an installed tree, and runs it in a
# Darling guest, with and without the libraries the framework binds, and checks what dyld does when it loads the framework.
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
trap 'rm -rf "$work"' EXIT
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
compile_and_link "$here/swiftui_smoke.swift" "$work/smoke" "$framework/SwiftUI.framework/Versions/A/SwiftUI" \
	"$framework/Combine.framework/Versions/A/Combine" "$framework/Symbols.framework/Versions/A/Symbols"
compile_and_link "$here/swiftui_load.swift" "$work/load" "$framework/Combine.framework/Versions/A/Combine"

libs=/usr/lib/libLogging.dylib:/usr/lib/libOpenObservation.dylib:/usr/lib/libOpenRenderBox.dylib:/usr/lib/libOpenAttributeGraph.dylib
guest() { # <insert> <collect missing: yes|no> <program> [args]
	insert=$1; collect=$2; prog=$3; shift 3
	if [ "$collect" = yes ]; then missing="DARLING_DYLD_COLLECT_MISSING=/Volumes/SystemRoot$work/missing.txt"; else missing="DARLING_NOTHING=1"; fi
	DARLING_ROOTLESS=1 DPREFIX="$work/prefix" DARLING_DISABLE_PTRAUTH=1 timeout 300 "$darling" shell env "$missing" \
		DYLD_INSERT_LIBRARIES="$insert" "/Volumes/SystemRoot$prog" "$@"
}
guest "$libs" yes "$work/smoke" > "$work/smoke.out" 2>&1 && smoke=0 || smoke=$?
grep -a "ok:\|FAIL:\|PASS:" "$work/smoke.out" | tail -3
check "the smoke program passes with the libraries inserted and the missing names collected" test "$smoke" -eq 0 -a "$(grep -ac '^PASS: swiftui_smoke' "$work/smoke.out")" -eq 1
check "dyld lists only the allowed names as missing" test -z "$(grep -a "SwiftUI.framework" "$work/missing.txt" | cut -f2 | sort -u | grep -avxFf "$here/../OpenSwiftUI/undefined-allowlist.txt" || true)"
guest "" yes "$work/smoke" > "$work/nolibs.out" 2>&1 && nolibs=0 || nolibs=$?
check "without the inserted libraries the program does not run" test "$nolibs" -ne 0
# What a program that loads SwiftUI gets while the framework imports names Darling does not have, without the collection
# of missing names: swiftui_load.swift calls dlopen, which returns an error that can be read.
guest "$libs" no "$work/load" > "$work/load.out" 2>&1 && load=0 || load=$?
tail -4 "$work/load.out"
check "a program that dlopens SwiftUI without the missing names collected gets an error it can read and survives" test "$load" -eq 0 -a "$(grep -ac '^probe survived' "$work/load.out")" -eq 1

# A program that links SwiftUI, strongly or weakly, and runs without the missing names collected.
compile_and_link "$here/swiftui_load.swift" "$work/weak" "$framework/Combine.framework/Versions/A/Combine" \
	-weak_library "$framework/SwiftUI.framework/Versions/A/SwiftUI"
guest "$libs" no "$work/smoke" > "$work/strong.out" 2>&1 && strong=0 || strong=$?
guest "$libs" no "$work/weak" > "$work/weaklink.out" 2>&1 && weaklink=0 || weaklink=$?
# dyld stops a program that links the framework, strongly or weakly, at the first missing name; only dlopen returns an error.
check "a program that links SwiftUI strongly is stopped by dyld while names are missing" \
	test "$strong" -ne 0 -a "$(grep -ac 'dyld: Symbol not found' "$work/strong.out")" -ge 1
check "a program that links SwiftUI weakly is stopped as well" \
	test "$weaklink" -ne 0 -a "$(grep -ac 'dyld: Symbol not found' "$work/weaklink.out")" -ge 1

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_smoke"; else echo "FAIL: openswiftui_smoke"; exit 1; fi
