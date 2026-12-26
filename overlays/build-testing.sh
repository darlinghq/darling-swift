#!/usr/bin/env bash
# Builds an overlay module (overlays/<Module>/*.swift, or <Module>/Sources/*.swift) with -enable-testing into its own module directory, for
# `@testable import <Module>` tests.
# Usage: build-testing.sh <Module> <out-dir>. WT defaults to this checkout; TC, SDK, R, LD64 and SLOT have no defaults and must be
# set (toolchain usr dir, macOS SDK, Darling Foundation build output, aarch64-apple-darwin20-ld, Darling prefix libexec/darling).
# SWIFTC_FLAGS adds frontend flags the module's cmake target passes (AppIntents: -enable-experimental-feature CompileTimeValues).
# LINK_FLAGS adds libraries that autolinking does not bring in (GroupActivities: -framework Combine).
# Both are split on whitespace, so a single flag value cannot contain a space.
# Output: <out-dir>/modules/<Module>.swiftmodule and <out-dir>/lib/<Module>Testing.dylib, whose install name is
# @rpath/<Module>Testing.dylib. Link a test against the dylib with `-Wl,-rpath,<guest path of out-dir/lib>` (or run it with
# DYLD_LIBRARY_PATH set to that directory), and stage the dylib there in the guest.
set -euo pipefail
MOD=${1:?module name, e.g. AppIntents}
OUT=${2:?out dir}
WT=${WT:-$(cd "$(dirname "$0")/.." && pwd)}
TC=${TC:?swift toolchain usr dir}
SDK=${SDK:?macOS SDK}
R=${R:?Darling Foundation build output (swift-resource, modules/arm64, linkdir)}
LD64=${LD64:?aarch64-apple-darwin20-ld}
SLOT=${SLOT:?darling prefix libexec/darling}
mkdir -p "$OUT/modules" "$OUT/obj" "$OUT/cache" "$OUT/lib"
SRCS=("$WT/overlays/$MOD"/*.swift)
[ -e "${SRCS[0]}" ] || SRCS=("$WT/overlays/$MOD/Sources"/*.swift)
"$TC/bin/swiftc" -frontend -c "${SRCS[@]}" -target arm64-apple-macosx26.0 -sdk "$SDK" -resource-dir "$R/swift-resource" \
  -I "$WT/stdlib-modules" -I "$R/modules/arm64" -module-cache-path "$OUT/cache" -swift-version 5 -O -target-cpu generic \
  -define-availability "SwiftStdlib 5.7:macOS 13.0" \
  -Xcc -iframework -Xcc "$SDK/System/Library/Frameworks/CoreServices.framework/Frameworks" \
  -Xcc -fmodule-map-file="$WT/overlays/shims/overlay-shims.modulemap" \
  -plugin-path "$TC/lib/swift/host/plugins" -module-name "$MOD" -parse-as-library -module-link-name "swift$MOD" \
  -enable-library-evolution -enable-testing ${SWIFTC_FLAGS:-} \
  -emit-module-path "$OUT/modules/$MOD.swiftmodule" -o "$OUT/obj/$MOD.o"
/usr/bin/clang -target aarch64-apple-darwin20 -arch arm64 -mmacosx-version-min=26.0 -fuse-ld="$LD64" -nostdlib -dynamiclib \
  -Wl,-syslibroot,"$SLOT" -L"$R/linkdir" -L"$SLOT/usr/lib" -F"$SLOT/System/Library/Frameworks" \
  -install_name "@rpath/${MOD}Testing.dylib" \
  "$OUT/obj/$MOD.o" "$SLOT/usr/lib/libSystem.B.dylib" "$SLOT/usr/lib/libobjc.A.dylib" "$R/linkdir/libswiftCore.dylib" \
  -framework Foundation ${LINK_FLAGS:-} -o "$OUT/lib/${MOD}Testing.dylib"
echo built "$OUT/lib/${MOD}Testing.dylib"
