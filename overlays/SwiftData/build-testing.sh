#!/usr/bin/env bash
# Builds SwiftData with -enable-testing into its own module directory, for `@testable import SwiftData` tests.
# Usage: build-testing.sh <out-dir>. Paths below default to the local cross-build layout; override by environment.
set -euo pipefail
OUT=${1:?out dir}
WT=${WT:-$(cd "$(dirname "$0")/../.." && pwd)}
TC=${TC:?swift toolchain usr dir}
SDK=${SDK:?macOS SDK}
R=${R:?Darling Foundation build output (swift-resource, modules/arm64, linkdir)}
LD64=${LD64:?aarch64-apple-darwin20-ld}
SLOT=${SLOT:?darling prefix libexec/darling}
mkdir -p "$OUT/modules" "$OUT/obj" "$OUT/cache" "$OUT/lib"
SRCS=("$WT"/overlays/SwiftData/*.swift)
"$TC/bin/swiftc" -frontend -c "${SRCS[@]}" -target arm64-apple-macosx26.0 -sdk "$SDK" -resource-dir "$R/swift-resource" \
  -I "$WT/stdlib-modules" -I "$R/modules/arm64" -module-cache-path "$OUT/cache" -swift-version 5 -O -target-cpu generic \
  -define-availability "SwiftStdlib 5.7:macOS 13.0" \
  -Xcc -iframework -Xcc "$SDK/System/Library/Frameworks/CoreServices.framework/Frameworks" \
  -Xcc -fmodule-map-file="$WT/overlays/shims/overlay-shims.modulemap" \
  -plugin-path "$TC/lib/swift/host/plugins" -module-name SwiftData -parse-as-library -module-link-name swiftSwiftData \
  -enable-library-evolution -enable-testing -enable-experimental-feature ExtensionMacros \
  -emit-module-path "$OUT/modules/SwiftData.swiftmodule" -o "$OUT/obj/SwiftData.o"
/usr/bin/clang -target aarch64-apple-darwin20 -arch arm64 -mmacosx-version-min=26.0 -fuse-ld="$LD64" -nostdlib -dynamiclib \
  -Wl,-syslibroot,"$SLOT" -L"$R/linkdir" -L"$SLOT/usr/lib" -F"$SLOT/System/Library/Frameworks" \
  -install_name @rpath/SwiftDataTesting.dylib \
  "$OUT/obj/SwiftData.o" "$SLOT/usr/lib/libSystem.B.dylib" "$SLOT/usr/lib/libobjc.A.dylib" "$R/linkdir/libswiftCore.dylib" \
  -framework Foundation -o "$OUT/lib/SwiftData"
echo built "$OUT/lib/SwiftData"
