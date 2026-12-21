#!/bin/bash
# Builds the Swift 5.2.2 SDK overlays that Darling does not build from source (Accelerate, AVFoundation, CloudKit,
# Contacts, CoreImage, simd, ...) from the open-source overlay sources, as universal (arm64 and x86_64) dylibs.
# It writes only under $OUT (default overlays/sdk-arm64/build, ignored by git); install the results from $OUT/dylibs.
# XCTest is not built: Xcode ships XCTest.framework without a .tbd, so linking it would read an Apple binary.
#
# Unlike the overlays of sdk-frameworks.cmake these are compiled against the headers, Clang module maps and
# .swiftinterface files of a macOS SDK (the one in Xcode.app), because Darling does not ship the headers of Metal,
# AVFoundation, Vision, ... The SDK is read for headers, .tbd and .swiftinterface only. The result is linked with
# lld against the SDK's .tbd files, so the load commands name the frameworks by their macOS install names.
#
# Accelerate and simd are the full 5.2.2 overlays plus the additions of overlays/Accelerate and overlays/simd (which
# sdk-frameworks.cmake builds alone as the thin overlays): the SDK declares the BNNS types that
# overlays/Accelerate/shims stands in for, and the 5.2.2 simd source already declares the quaternions' Equatable.
#
# Required environment:
#   SWIFT_TOOLCHAIN    usr/ directory of a Swift 6.3 toolchain (the Linux release works)
#   SWIFT_RESOURCE_DIR usr/lib/swift of swift-6.3.3-RELEASE-osx.pkg (the macOS Swift stdlib modules, shims, clang headers)
#   MACOS_SDK          MacOSX.sdk of Xcode (usr/lib/swift/*.tbd, System/Library/Frameworks/*.framework/{Headers,Modules})
# Optional:
#   SWIFT_522_SRC      checkout of apple/swift at swift-5.2.2-RELEASE (commit d66af16429153d81a8f5791a6da9d9b3d4b61bc7)
#                      with stdlib/public/{Darwin,SwiftShims} and utils/gyb.py; cloned (sparse) into $OUT/swift-5.2.2 when unset
#   LD64_LLD           Mach-O linker (default ld64.lld)
#   ARCHS              architectures to build and lipo together (default "arm64 x86_64")
#   OUT                build directory (default overlays/sdk-arm64/build)
# Arguments: the modules to build (default: all).
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
: "${SWIFT_TOOLCHAIN:?}" "${SWIFT_RESOURCE_DIR:?}" "${MACOS_SDK:?}"
OUT=${OUT:-$here/build}
LD64_LLD=${LD64_LLD:-ld64.lld}
read -r -a ARCH_LIST <<< "${ARCHS:-arm64 x86_64}"
SWIFT_BACKTRACE=${SWIFT_BACKTRACE:-enable=no}
export SWIFT_BACKTRACE

SWIFT_522_COMMIT=d66af16429153d81a8f5791a6da9d9b3d4b61bc7

# Deployment targets of the dylibs this script replaces: the x86_64 prebuilts carry LC_VERSION_MIN_MACOSX 10.9 (sdk
# 10.15.4; llvm-objdump --macho --private-headers), but Swift's macOS minimum is 10.13, so x86_64 uses
# that; arm64 macOS starts at 11.0. A higher target would make every bind to a symbol newer than it strong, so a Mac
# older than the target fails at load instead of at the call. The SDK version in the load commands stays that of the
# SDK in use.
deployment_target() {
	case "$1" in
		arm64) echo 11.0 ;;
		x86_64) echo 10.13 ;;
	esac
}

# Topological order so -I "$OUT/<arch>/modules" sees upstream overlays before dependents (independent of prior runs).
ALL=(
	simd Metal CoreMedia CoreAudio CoreLocation CoreData CoreImage
	Accelerate AVFoundation CloudKit Compression Contacts CryptoTokenKit
	GLKit IOKit Intents MapKit ModelIO MetalKit NaturalLanguage Network
	OpenCL Photos SafariServices SpriteKit GameplayKit Vision
)
if [ "$#" -gt 0 ]; then
	MODULES=("$@")
else
	MODULES=("${ALL[@]}")
fi

export PATH="$SWIFT_TOOLCHAIN/bin:$PATH"

[ "${#ARCH_LIST[@]}" -gt 0 ] || { echo "ARCHS is empty" >&2; exit 1; }
for arch in "${ARCH_LIST[@]}"; do
	case "$arch" in
		arm64|x86_64) ;;
		*) echo "Unsupported architecture in ARCHS: $arch" >&2; exit 1 ;;
	esac
done
for tool in clang python3 git swiftc llvm-lipo "$LD64_LLD"; do
	command -v "$tool" >/dev/null 2>&1 || { echo "Missing required tool: $tool" >&2; exit 1; }
done
[ -x "$SWIFT_TOOLCHAIN/bin/swiftc" ] || { echo "Missing swiftc in SWIFT_TOOLCHAIN=$SWIFT_TOOLCHAIN" >&2; exit 1; }
[ -d "$MACOS_SDK" ] || { echo "Missing MACOS_SDK=$MACOS_SDK" >&2; exit 1; }
[ -d "$SWIFT_RESOURCE_DIR" ] || { echo "Missing SWIFT_RESOURCE_DIR=$SWIFT_RESOURCE_DIR" >&2; exit 1; }

mkdir -p "$OUT/dylibs" "$OUT/gen" "$OUT/patched" "$OUT/additions" "$OUT/module-cache" "$OUT/shims"
for arch in "${ARCH_LIST[@]}"; do
	mkdir -p "$OUT/$arch/modules" "$OUT/$arch/obj" "$OUT/$arch/dylibs" "$OUT/$arch/logs"
done

if [ -z "${SWIFT_522_SRC:-}" ]; then
	SWIFT_522_SRC=$OUT/swift-5.2.2
	if [ ! -f "$SWIFT_522_SRC/utils/gyb.py" ] || [ ! -d "$SWIFT_522_SRC/stdlib/public/Darwin" ] || [ ! -d "$SWIFT_522_SRC/stdlib/public/SwiftShims" ]; then
		rm -rf "$SWIFT_522_SRC" "$SWIFT_522_SRC.tmp"
		git clone -q --depth 1 --filter=blob:none --sparse -b swift-5.2.2-RELEASE https://github.com/swiftlang/swift.git "$SWIFT_522_SRC.tmp"
		git -C "$SWIFT_522_SRC.tmp" sparse-checkout set --no-cone /stdlib/public/Darwin /stdlib/public/SwiftShims /utils/gyb.py /utils/gyb \
			/utils/gyb_foundation_support.py /utils/gyb_stdlib_support.py /utils/SwiftIntTypes.py /utils/SwiftFloatingPointTypes.py /utils/UnicodeData
		head_sha=$(git -C "$SWIFT_522_SRC.tmp" rev-parse HEAD)
		if [ "$head_sha" != "$SWIFT_522_COMMIT" ]; then
			echo "Unexpected swift-5.2.2-RELEASE commit $head_sha (expected $SWIFT_522_COMMIT)" >&2
			rm -rf "$SWIFT_522_SRC.tmp"
			exit 1
		fi
		mv "$SWIFT_522_SRC.tmp" "$SWIFT_522_SRC"
	fi
fi

for req in "$SWIFT_522_SRC/stdlib/public/Darwin" "$SWIFT_522_SRC/stdlib/public/SwiftShims"; do
	[ -d "$req" ] || { echo "Incomplete SWIFT_522_SRC: missing $req" >&2; exit 1; }
done
[ -f "$SWIFT_522_SRC/utils/gyb.py" ] || { echo "Incomplete SWIFT_522_SRC: missing $SWIFT_522_SRC/utils/gyb.py" >&2; exit 1; }
if [ -e "$SWIFT_522_SRC/.git" ]; then
	head_sha=$(git -C "$SWIFT_522_SRC" rev-parse HEAD)
	if [ "$head_sha" != "$SWIFT_522_COMMIT" ]; then
		echo "SWIFT_522_SRC commit mismatch: got $head_sha, expected $SWIFT_522_COMMIT" >&2
		exit 1
	fi
fi

SRC=$SWIFT_522_SRC/stdlib/public/Darwin

# The overlay shim modules (stdlib/public/SwiftShims/module.modulemap) that the SDK does not provide.
for h in Network SafariServices; do
	cp "$SWIFT_522_SRC/stdlib/public/SwiftShims/${h}OverlayShims.h" "$OUT/shims/"
done
for h in Network SafariServices; do
	printf 'module _Swift%sOverlayShims { header "%sOverlayShims.h" }\n' "$h" "$h"
done > "$OUT/shims/module.modulemap"

# gyb templates of the overlays (simd, Accelerate's BNNS, the NSValue extensions, GLKit's math, SpriteKit's quick looks)
for m in "${MODULES[@]}"; do
	shopt -s nullglob
	gybs=("$SRC/$m"/*.gyb)
	shopt -u nullglob
	for t in "${gybs[@]}"; do
		mkdir -p "$OUT/gen/$m"
		PYTHONPATH="$SWIFT_522_SRC/utils" python3 -W ignore "$SWIFT_522_SRC/utils/gyb.py" -DCMAKE_SIZEOF_VOID_P=8 \
			--line-directive '' "$t" -o "$OUT/gen/$m/$(basename "$t" .gyb)"
	done
done

# The 5.2.2 CloudKit overlay names the C types that the SDK has since renamed (CKShare_Participant_Role is now
# CKShare.ParticipantRole, ...); the aliases it declares are the same API. The renames follow the SDK's headers, not
# the deployment target, so they are needed whatever target is used. The overlay's ParticipantType alias
# (CKShare_Participant.swift:34) names CKShare_Participant_ParticipantType, which the SDK lacks; CloudKit.apinotes maps
# CKShareParticipantType to CKShare.ParticipantType. That type is obsoleted only at macOS 16.0, above our 10.13/11.0 targets.
# (ParticipantRole, the old rewrite target, is a different enum.)
patch_cloudkit() {
	mkdir -p "$OUT/patched/CloudKit" || return 1
	cp "$SRC"/CloudKit/*.swift "$OUT/patched/CloudKit/" || return 1
	sed -i -e 's/CKContainer_Application_PermissionStatus/CKContainer.ApplicationPermissionStatus/g' \
		-e 's/CKContainer_Application_PermissionBlock/CKContainer.ApplicationPermissionBlock/g' \
		-e 's/CKContainer_Application_Permissions/CKContainer.ApplicationPermissions/g' \
		-e 's/CKRecord_Reference_Action/CKRecord.ReferenceAction/g' \
		-e 's/CKShare_Participant_AcceptanceStatus/CKShare.ParticipantAcceptanceStatus/g' \
		-e 's/CKShare_Participant_Permission/CKShare.ParticipantPermission/g' \
		-e 's/CKShare_Participant_Role/CKShare.ParticipantRole/g' \
		-e 's/CKShare_Participant_ParticipantType/CKShare.ParticipantType/g' "$OUT"/patched/CloudKit/*.swift || return 1
}

# Copies overlays/<m>/*.swift under a Darling prefix (the frontend rejects two sources with one basename, and the 5.2.2
# sources have Accelerate.swift and Quaternion.swift), minus what the full overlay declares itself.
prepare_additions() {
	local m=$1 f dst stripped
	rm -rf "$OUT/additions/$m" && mkdir -p "$OUT/additions/$m" || return 1
	for f in "$repo/overlays/$m"/*.swift; do
		dst=$OUT/additions/$m/Darling$(basename "$f")
		sed '/^@_exported import _DarlingBNNSShims$/d' "$f" \
			| awk '/^extension simd_quat[fd]: Equatable \{$/ { skip = 1 } !skip { print } skip && /^}$/ { skip = 0 }' > "$dst" || return 1
		# Only the Equatable extensions may go: every other extension of the source must survive.
		stripped=$(grep -c -E '^extension simd_quat[fd]: Equatable \{$' "$f" || true)
		if grep -q -E '^(@_exported import _DarlingBNNSShims|extension simd_quat[fd]: Equatable)' "$dst" \
			|| [ "$(grep -c '^extension ' "$dst")" -ne "$(( $(grep -c '^extension ' "$f") - stripped ))" ]; then
			echo "$m: could not strip the shim import or Equatable from $dst" >&2
			return 1
		fi
	done
}

build_slice() {
	local m=$1 arch=$2
	local dir=$SRC/$m
	local native_args=()
	local link_args=(-framework "$m")
	local obj=$OUT/$arch/obj logs=$OUT/$arch/logs

	case "$m" in
		CloudKit) dir=$OUT/patched/CloudKit ;;
		Compression) link_args=(-lcompression) ;;
		simd) link_args=() ;;
		CoreData)
			# The NSFetchRequestResult conformances of NSNumber and friends, as the 5.2.2 source has them.
			clang -target "$arch-apple-macosx$(deployment_target "$arch")" -isysroot "$MACOS_SDK" -fobjc-arc -O2 -x objective-c \
				-c "$SRC/CoreData/CoreData.mm" -o "$obj/CoreData.mm.o" || return 1
			native_args=("$obj/CoreData.mm.o") ;;
	esac

	shopt -s nullglob
	local srcs=("$dir"/*.swift "$OUT/gen/$m"/*.swift "$OUT/additions/$m"/*.swift)
	shopt -u nullglob
	[ "${#srcs[@]}" -gt 0 ] || { echo "$m: no Swift sources found" >&2; return 1; }

	# Library evolution, like Apple's overlays, so binaries built against the macOS SDK use the same access patterns.
	swiftc -frontend -c "${srcs[@]}" \
		-target "$arch-apple-macosx$(deployment_target "$arch")" -sdk "$MACOS_SDK" -resource-dir "$SWIFT_RESOURCE_DIR" \
		-I "$OUT/$arch/modules" \
		-module-cache-path "$OUT/module-cache" -swift-version 5 \
		-module-name "$m" -module-link-name "swift$m" -autolink-force-load \
		-enable-library-evolution -parse-as-library -O -runtime-compatibility-version none \
		-Xcc -fmodule-map-file="$OUT/shims/module.modulemap" \
		-emit-module-path "$OUT/$arch/modules/$m.swiftmodule" -o "$obj/$m.o" > "$logs/$m.swiftc.log" 2>&1 \
		|| { echo "$m ($arch): swiftc failed, see $logs/$m.swiftc.log" >&2; return 1; }

	"$LD64_LLD" -dylib -arch "$arch" -platform_version macos "$(deployment_target "$arch")" 26.0 -syslibroot "$MACOS_SDK" \
		-install_name "/usr/lib/swift/libswift$m.dylib" -compatibility_version 1.0.0 -current_version 1.0.0 \
		-L "$MACOS_SDK/usr/lib/swift" \
		"$obj/$m.o" "${native_args[@]}" -lSystem -lswiftCore "${link_args[@]}" -framework Foundation \
		-o "$OUT/$arch/dylibs/libswift$m.dylib" > "$logs/$m.ld.log" 2>&1 \
		|| { echo "$m ($arch): link failed, see $logs/$m.ld.log" >&2; return 1; }
}

build_module() {
	local m=$1 arch
	local slices=()

	case "$m" in
		CloudKit) patch_cloudkit || return 1 ;;
		Accelerate|simd) prepare_additions "$m" || return 1 ;;
	esac
	for arch in "${ARCH_LIST[@]}"; do
		build_slice "$m" "$arch" || return 1
		slices+=("$OUT/$arch/dylibs/libswift$m.dylib")
	done
	llvm-lipo -create "${slices[@]}" -output "$OUT/dylibs/libswift$m.dylib" || return 1
	echo "$m: ok, $(llvm-lipo -archs "$OUT/dylibs/libswift$m.dylib")"
}

fail=0
for m in "${MODULES[@]}"; do
	set +e
	( set -euo pipefail; build_module "$m" )
	rc=$?
	set -e
	[ "$rc" -eq 0 ] || fail=1
done

exit "$fail"
