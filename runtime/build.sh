#!/bin/bash
# Builds the arm64 slice of libswiftCore.dylib from the swift-6.3.3-RELEASE sources plus runtime/patches/*.patch,
# then merges it with the unmodified swift.org x86_64 slice already committed in ../libswiftCore.dylib.
#
# Linux build host, cross-compiling with the swift.org 6.3.3 toolchain against the Darling SDK and the Darling ld64.
# Every input is a required environment variable; see runtime/README.md.
set -euo pipefail

: "${SWIFT_TOOLCHAIN:?directory of the swift.org 6.3.3 Linux toolchain bin (clang, clang++, swiftc, llvm-ar, llvm-ranlib, llvm-objdump, llvm-nm)}"
: "${DARLING_SDK:?Darling macOS SDK sysroot}"
: "${LD64:?the Darling ld64 (cctools-port aarch64-apple-darwin20-ld)}"
: "${DYLIB_FILE_MAP:?file of -dylib_file install-name:path pairs, one per line, for the Darling libraries}"
: "${SDK_LIBS_DIR:?directory with the Darling libSystem, libc++ and libobjc dylibs}"
: "${SWIFT_RESOURCE_DIR:?clang resource dir (contains clang/include)}"
: "${LIBDISPATCH_IMPLIB:?Darling libdispatch.dylib to link against}"
: "${LIBCXX_INCLUDE:?the Darling libc++ headers}"
: "${XNU_INCLUDE:?include dir from the open xnu tree that holds System/kern/cs_blobs.h}"
: "${ADHOC_SIGN:?adhoc-sign from the Darling buildtools}"
: "${WORK_DIR:?empty or reusable build directory}"
LIPO=${LIPO:-lipo}
LLVM_OBJDUMP=${LLVM_OBJDUMP:-$SWIFT_TOOLCHAIN/llvm-objdump}
LLVM_NM=${LLVM_NM:-$SWIFT_TOOLCHAIN/llvm-nm}

repo=$(cd "$(dirname "$0")/.." && pwd)
tag=swift-6.3.3-RELEASE
mkdir -p "$WORK_DIR/bin"
cd "$WORK_DIR"

want_blob=c977f70e471eb647cfda0f5d54dfd4f9e34213ca
file=stdlib/public/runtime/ProtocolConformance.cpp
want_darwin_blob=1450f08f809b07024b7e46fee17101e01edf0f55
darwin_file=include/swift/Threading/Impl/Darwin.h
if [ "$("$SWIFT_TOOLCHAIN/swiftc" --version 2>&1 | grep -c 'Swift version 6\.3\.3 ')" -eq 0 ]; then
	echo "build.sh: SWIFT_TOOLCHAIN must be the swift.org 6.3.3 toolchain" >&2
	exit 1
fi

# Reuse src only when it already holds every patched file; otherwise start from a fresh tag checkout.
if [ ! -f "src/$file" ] || [ "$(git hash-object --no-filters "src/$file")" != "$want_blob" ] \
	|| [ ! -f "src/Runtimes/Core/runtime/ProtocolConformance.cpp" ] \
	|| [ "$(git hash-object --no-filters "src/Runtimes/Core/runtime/ProtocolConformance.cpp")" != "$want_blob" ] \
	|| [ ! -f "src/$darwin_file" ] || [ "$(git hash-object --no-filters "src/$darwin_file")" != "$want_darwin_blob" ]; then
	[ -d src ] && mv src "src.stale.$(date +%s)"
	curl -L "https://github.com/swiftlang/swift/archive/refs/tags/$tag.tar.gz" -o src.tar.gz
	mkdir src
	tar -xzf src.tar.gz -C src --strip-components=1
	for p in "$repo"/runtime/patches/*.patch; do
		patch -F0 -d src -p1 < "$p"
	done
	got=$(git hash-object --no-filters "src/$file")
	if [ "$got" != "$want_blob" ]; then
		echo "build.sh: patched $file is blob $got, expected $want_blob" >&2
		exit 1
	fi
	got_darwin=$(git hash-object --no-filters "src/$darwin_file")
	if [ "$got_darwin" != "$want_darwin_blob" ]; then
		echo "build.sh: patched $darwin_file is blob $got_darwin, expected $want_darwin_blob" >&2
		exit 1
	fi
	(cd src/Runtimes && cmake -P Resync.cmake)
fi

# Darwin linker wrapper: stock Darling ld64 plus the dylib_file map.
cat > bin/ld <<LD
#!/bin/bash
args=()
for a in "\$@"; do
	case "\$a" in
		*/libclang_rt.*.a) [ -e "\$a" ] && args+=("\$a") ;;
		*) args+=("\$a") ;;
	esac
done
extra=(-L"$SDK_LIBS_DIR")
while read -r m; do extra+=(-dylib_file "\$m"); done < "$DYLIB_FILE_MAP"
exec "$LD64" "\${args[@]}" "\${extra[@]}"
LD
chmod +x bin/ld

# Keep build paths out of the binary: sources become relative, the build directory becomes /build.
cmap="-ffile-prefix-map=$WORK_DIR=/build -ffile-prefix-map=$WORK_DIR/src=."
smap="-file-prefix-map $WORK_DIR=/build -file-prefix-map $WORK_DIR/src=."
# Availability builtins (compiler-rt's libclang_rt.osx.a is not in the Linux toolchain).
"$SWIFT_TOOLCHAIN/clang" -target arm64-apple-macosx13.0 -isysroot "$DARLING_SDK" -O2 $cmap \
	-c "$repo/runtime/os_version_check.c" -o os_version_check.o

triple=arm64-apple-macosx13.0
cat > toolchain.cmake <<TC
set(CMAKE_SYSTEM_NAME Darwin)
set(CMAKE_SYSTEM_PROCESSOR arm64)
set(CMAKE_C_COMPILER $SWIFT_TOOLCHAIN/clang)
set(CMAKE_CXX_COMPILER $SWIFT_TOOLCHAIN/clang++)
set(CMAKE_Swift_COMPILER $SWIFT_TOOLCHAIN/swiftc)
foreach(lang C CXX ASM Swift)
  set(CMAKE_\${lang}_COMPILER_TARGET $triple)
endforeach()
set(CMAKE_OSX_SYSROOT $DARLING_SDK)
set(CMAKE_OSX_DEPLOYMENT_TARGET 13.0)
set(CMAKE_OSX_ARCHITECTURES "")
set(common "-B$WORK_DIR/bin")
set(CMAKE_C_FLAGS_INIT "\${common} $cmap")
set(CMAKE_ASM_FLAGS_INIT "\${common} $cmap")
set(CMAKE_CXX_FLAGS_INIT "\${common} -nostdinc++ -isystem $LIBCXX_INCLUDE $cmap")
set(CMAKE_Swift_FLAGS_INIT "-tools-directory $WORK_DIR/bin -resource-dir $SWIFT_RESOURCE_DIR $smap")
set(CMAKE_AR $SWIFT_TOOLCHAIN/llvm-ar)
set(CMAKE_RANLIB $SWIFT_TOOLCHAIN/llvm-ranlib)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
TC

cmake -G Ninja -S src/Runtimes/Core -B build \
	-DCMAKE_TOOLCHAIN_FILE="$WORK_DIR/toolchain.cmake" \
	-DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS_RELEASE="-O2 -DNDEBUG" -DCMAKE_CXX_FLAGS_RELEASE="-O2 -DNDEBUG" \
	-DCMAKE_Swift_COMPILER_WORKS=ON -DCMAKE_C_COMPILER_WORKS=ON -DCMAKE_CXX_COMPILER_WORKS=ON \
	-DBUILD_SHARED_LIBS=ON -DCMAKE_POLICY_DEFAULT_CMP0195=NEW \
	-Ddispatch_IMPLIB="$LIBDISPATCH_IMPLIB" \
	-DCMAKE_INSTALL_NAME_DIR=/usr/lib/swift -DCMAKE_BUILD_WITH_INSTALL_NAME_DIR=ON \
	-DSwiftCore_ENABLE_VECTOR_TYPES=ON \
	-DSwiftCore_ENABLE_BACKDEPLOYMENT_SUPPORT=ON -DSwiftCore_ENABLE_BACKTRACING=ON \
	-DCMAKE_CXX_FLAGS="-B$WORK_DIR/bin -nostdinc++ -isystem $LIBCXX_INCLUDE -I$XNU_INCLUDE $cmap" \
	-DCMAKE_SHARED_LINKER_FLAGS="$WORK_DIR/os_version_check.o -Wl,-not_for_dyld_shared_cache -Wl,-fixup_chains -Wl,-platform_version,macos,13.0,15.2 -Wl,-unexported_symbol,___isPlatformVersionAtLeast -Wl,-unexported_symbol,___isPlatformOrVariantPlatformVersionAtLeast"
ninja -C build ${NINJA_JOBS:+-j"$NINJA_JOBS"} swiftCore

arm64=$WORK_DIR/build/Core/libswiftCore.dylib
# Guard against direct-TSD regression (raw TPIDRRO_EL0 reads crash on Darling arm64).
trap 'rm -f "$WORK_DIR/arm64.dis" "$WORK_DIR/arm64.undef"' EXIT
"$LLVM_OBJDUMP" -d "$arm64" > "$WORK_DIR/arm64.dis"
if grep -qi 'tpidrro_el0' "$WORK_DIR/arm64.dis"; then
	echo "build.sh: $arm64 contains TPIDRRO_EL0 references" >&2
	exit 1
fi
"$LLVM_NM" -u "$arm64" > "$WORK_DIR/arm64.undef"
for sym in _pthread_getspecific _pthread_setspecific _pthread_key_init_np; do
	if ! grep -qxF "$sym" "$WORK_DIR/arm64.undef"; then
		echo "build.sh: $arm64 is missing required import $sym" >&2
		exit 1
	fi
done
if grep -qxF "_sys_thread_get_tsd_base" "$WORK_DIR/arm64.undef"; then
	echo "build.sh: $arm64 unexpectedly imports _sys_thread_get_tsd_base" >&2
	exit 1
fi
rm -f "$WORK_DIR/arm64.dis" "$WORK_DIR/arm64.undef"
trap - EXIT
"$ADHOC_SIGN" --identifier=libswiftCore "$arm64"

# The committed universal file's x86_64 slice is the unmodified swift.org one; keep it.
"$LIPO" "$repo/libswiftCore.dylib" -thin x86_64 -output x86_64.dylib
"$LIPO" -create x86_64.dylib "$arm64" -output libswiftCore.universal.dylib
mv libswiftCore.universal.dylib "$repo/libswiftCore.dylib"
