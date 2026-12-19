# Run with: cmake -P tests/lfs_pointer_check_test.cmake (exits non-zero on failure)
include("${CMAKE_CURRENT_LIST_DIR}/../lfs_pointer_check.cmake")

set(dir "${CMAKE_CURRENT_BINARY_DIR}/lfs_pointer_check_test")
file(REMOVE_RECURSE "${dir}")
file(MAKE_DIRECTORY "${dir}")

# A pointer as git lfs writes it (Git LFS specification, "The pointer").
file(WRITE "${dir}/libswiftPointer.dylib" "version https://git-lfs.github.com/spec/v1
oid sha256:4d7a214614ab2935c943f9e0ff69d22eadbb8f32b1258daaa5e2ca24d17e2393
size 12345
")
# The start of a 64-bit Mach-O file: MH_MAGIC_64 in little-endian order.
string(ASCII 207 250 237 254 macho)
file(WRITE "${dir}/libswiftReal.dylib" "${macho}")
# Shorter than the pointer header, and a file that only mentions it later on.
file(WRITE "${dir}/libswiftShort.dylib" "version")
file(WRITE "${dir}/libswiftLater.dylib" "x version https://git-lfs.github.com/spec/v1")
file(WRITE "${dir}/libswiftEmpty.dylib" "")
# A symlink to the pointer (like libswiftCompatibilitySpan.dylib) and a dangling one are not reported or read.
file(CREATE_LINK "libswiftPointer.dylib" "${dir}/libswiftLink.dylib" SYMBOLIC)
file(CREATE_LINK "libswiftMissing.dylib" "${dir}/libswiftDangling.dylib" SYMBOLIC)

darling_swift_lfs_pointers(found
	"${dir}/libswiftReal.dylib" "${dir}/libswiftPointer.dylib" "${dir}/libswiftShort.dylib"
	"${dir}/libswiftLater.dylib" "${dir}/libswiftEmpty.dylib" "${dir}/libswiftLink.dylib" "${dir}/libswiftDangling.dylib")
if (NOT found STREQUAL "${dir}/libswiftPointer.dylib")
	message(FATAL_ERROR "expected only libswiftPointer.dylib, got: ${found}")
endif()

darling_swift_lfs_pointers(none "${dir}/libswiftReal.dylib")
if (none)
	message(FATAL_ERROR "expected no pointers, got: ${none}")
endif()

file(REMOVE_RECURSE "${dir}")
message(STATUS "PASS")
