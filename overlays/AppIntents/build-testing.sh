#!/usr/bin/env bash
# Builds AppIntents with -enable-testing into its own module directory, for `@testable import AppIntents` tests.
# Usage: build-testing.sh <out-dir>. WT defaults to this checkout; TC, SDK, R, LD64 and SLOT have no defaults and must be set
# (toolchain usr dir, macOS SDK, Darling Foundation build output, aarch64-apple-darwin20-ld, Darling prefix libexec/darling).
# Output: <out-dir>/modules/AppIntents.swiftmodule and <out-dir>/lib/AppIntentsTesting.dylib, whose install name is
# @rpath/AppIntentsTesting.dylib. Link a test against the dylib with `-Wl,-rpath,<guest path of out-dir/lib>` (or run it with
# DYLD_LIBRARY_PATH set to that directory), and stage the dylib there in the guest.
set -euo pipefail
OUT=${1:?out dir}
WT=${WT:-$(cd "$(dirname "$0")/../.." && pwd)}
TC=${TC:?swift toolchain usr dir}
SDK=${SDK:?macOS SDK}
R=${R:?Darling Foundation build output (swift-resource, modules/arm64, linkdir)}
LD64=${LD64:?aarch64-apple-darwin20-ld}
SLOT=${SLOT:?darling prefix libexec/darling}
mkdir -p "$OUT/modules" "$OUT/obj" "$OUT/cache" "$OUT/lib"
SRCS=("$WT"/overlays/AppIntents/*.swift)
"$TC/bin/swiftc" -frontend -c "${SRCS[@]}" -target arm64-apple-macosx26.0 -sdk "$SDK" -resource-dir "$R/swift-resource" \
  -I "$WT/stdlib-modules" -I "$R/modules/arm64" -module-cache-path "$OUT/cache" -swift-version 5 -O -target-cpu generic \
  -define-availability "SwiftStdlib 5.7:macOS 13.0" \
  -Xcc -iframework -Xcc "$SDK/System/Library/Frameworks/CoreServices.framework/Frameworks" \
  -Xcc -fmodule-map-file="$WT/overlays/shims/overlay-shims.modulemap" \
  -plugin-path "$TC/lib/swift/host/plugins" -module-name AppIntents -parse-as-library -module-link-name swiftAppIntents \
  -enable-library-evolution -enable-testing -enable-experimental-feature CompileTimeValues \
  -emit-module-path "$OUT/modules/AppIntents.swiftmodule" -o "$OUT/obj/AppIntents.o"
/usr/bin/clang -target aarch64-apple-darwin20 -arch arm64 -mmacosx-version-min=26.0 -fuse-ld="$LD64" -nostdlib -dynamiclib \
  -Wl,-syslibroot,"$SLOT" -L"$R/linkdir" -L"$SLOT/usr/lib" -F"$SLOT/System/Library/Frameworks" \
  -install_name @rpath/AppIntentsTesting.dylib \
  "$OUT/obj/AppIntents.o" "$SLOT/usr/lib/libSystem.B.dylib" "$SLOT/usr/lib/libobjc.A.dylib" "$R/linkdir/libswiftCore.dylib" \
  -framework Foundation -o "$OUT/lib/AppIntentsTesting.dylib"
echo built "$OUT/lib/AppIntentsTesting.dylib"
