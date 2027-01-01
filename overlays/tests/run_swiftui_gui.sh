#!/bin/sh
# Builds the swiftui_gui_*.swift programs against the SwiftUI module of a build tree, links them against an installed tree, and
# runs each in a Darling guest on the display of the caller: they host views in a window (NSHostingView) and read back what
# SwiftUI built. DISPLAY (X11) or WAYLAND_DISPLAY (an absolute socket path, with XDG_RUNTIME_DIR) must name a compositor of
# your own; with neither, the script says so and fails. CTest runs it (openswiftui_gui) when DARLING_OPENSWIFTUI_TEST_GUI is ON.
#
#   run_swiftui_gui.sh <build dir of the swift overlays> <swiftc> <sdk> <root: installed libexec/darling> <darling> <ld64>
#                      <overlay module dir> <swift resource dir> <stdlib module dir>
set -eu

[ $# -eq 9 ] || { echo "usage: $0 <build dir> <swiftc> <sdk> <root> <darling> <ld64> <module dir> <resource dir> <stdlib module dir> (9 arguments, got $#)" >&2; exit 2; }
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then echo "error: set DISPLAY or WAYLAND_DISPLAY to a display of your own" >&2; exit 2; fi

here=$(cd "$(dirname "$0")" && pwd)
build=$1; swiftc=$2; sdk=$3; root=$4; darling=$5; ld=$6; modules=$7; resource=$8; stdlib=$9
arch=$(basename "$modules")
work=$(mktemp -d)
prefix=$work/prefix
# See run_swiftui_smoke.sh: the prefix goes with the guest's server; its overlay work directory stays, owned by root.
cleanup() {
	status=$?
	DARLING_ROOTLESS=1 DPREFIX="$prefix" timeout 60 "$darling" shutdown >/dev/null 2>&1 || true
	rm -rf "$work" 2>/dev/null || echo "note: $work/prefix.workdir holds the overlay work directory of the guest prefix (owned by root, empty); remove it with sudo" >&2
	exit $status
}
trap cleanup EXIT
[ ${#prefix} -le 80 ] || { echo "error: $prefix is too long for a socket path: set TMPDIR to a shorter directory" >&2; exit 2; }
fail=0

common="-target $arch-apple-macosx26.0 -sdk $sdk -resource-dir $resource -I $stdlib -I $modules -module-cache-path $work/cache
	-Xcc -iframework -Xcc $sdk/System/Library/Frameworks/CoreServices.framework/Frameworks -swift-version 5 -D DARLING"
framework=$root/System/Library/Frameworks
# The AppKit, CoreGraphics and QuartzCore the programs use are bound by name when they load: the stubs of the build only carry
# the install names that the framework links, so the programs resolve their own references at run time.
# Compiles and links one program. What a compiler or linker says stays in a log of the program's own, and a program that does
# not compile leaves the file <name>.failed: the loop that runs the programs reports both.
compile() {
	src=$1
	name=$(basename "$src" .swift)
	# A test that needs more options for the compiler has a line "// swiftc: <options>".
	options=$(sed -n 's|^// swiftc: ||p' "$src")
	# shellcheck disable=SC2086
	"$swiftc" -c $common $options @"$build/openswiftui-test-flags.rsp" -o "$work/$name.o" "$src" 2> "$work/$name.compile.log" || { : > "$work/$name.failed"; return 0; }
	charts=
	grep -q "^import Charts" "$src" && charts=$framework/Charts.framework/Versions/A/Charts
	"$ld" -arch "$arch" -platform_version macos 26.0 26.0 -syslibroot "$root" -o "$work/$name" "$work/$name.o" -L "$root/usr/lib" -L "$root/usr/lib/swift" \
		-F "$framework" -lSystem -lobjc "$framework/SwiftUI.framework/Versions/A/SwiftUI" ${charts:+"$charts"} "$framework/Combine.framework/Versions/A/Combine" \
		"$framework/Symbols.framework/Versions/A/Symbols" -undefined dynamic_lookup > "$work/$name.link.log" 2>&1 || true
}

# The programs are built at most four at a time.
jobs=0
for src in "$here"/swiftui_gui_*.swift; do
	compile "$src" &
	jobs=$((jobs + 1))
	[ "$jobs" -lt 4 ] || { wait; jobs=0; }
done
wait

# They run one after another: each needs the focus.
for src in "$here"/swiftui_gui_*.swift; do
	name=$(basename "$src" .swift)
	[ ! -e "$work/$name.failed" ] || { grep -a "error" "$work/$name.compile.log"; echo "FAIL: $name does not compile"; fail=1; continue; }
	grep -av "^ld: warning" "$work/$name.link.log" || true
	envs="DARLING_NOTHING=1"
	[ -z "${DISPLAY:-}" ] || envs="$envs DISPLAY=$DISPLAY DARLING_APPKIT_BACKEND=x11"
	[ -z "${WAYLAND_DISPLAY:-}" ] || envs="DARLING_NOTHING=1 DARLING_APPKIT_BACKEND=wayland WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
	# shellcheck disable=SC2086
	DARLING_ROOTLESS=1 DPREFIX="$prefix" DARLING_DISABLE_PTRAUTH=1 timeout 300 "$darling" shell env $envs \
		"/Volumes/SystemRoot$work/$name" \
		> "$work/$name.out" 2>&1 && rc=0 || rc=$?
	grep -a "^ok:\|^FAIL:\|^PASS:" "$work/$name.out" | tail -40
	if [ "$rc" -eq 0 ] && [ "$(grep -ac "^PASS: $name" "$work/$name.out")" -eq 1 ]; then echo "ok: $name"; else echo "FAIL: $name (exit $rc)"; fail=1; fi
done

if [ "$fail" -eq 0 ]; then echo "PASS: openswiftui_gui"; else echo "FAIL: openswiftui_gui"; exit 1; fi
