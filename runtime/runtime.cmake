# Copyright (C) 2026 Lubos Dolezel
#
# libswiftCore.dylib, built from the sources of the Swift release in version.txt (SWIFT_RUNTIME_SOURCE_DIR, the main
# repository's src/external/swift-runtime submodule) instead of installing the one in this directory. The source has
# an index of the protocol conformances, which the release has not; see runtime/README.md.
#
# The other libraries still link the libswiftCore.dylib of this directory: both export the same symbols, and the
# parts of the build that need the Swift toolchain are not needed for a link.
#
# DARLING_SWIFT_RUNTIME: ON builds the library and stops the configuration when it cannot, OFF installs the prebuilt
# one, AUTO (the default) builds it when everything that it needs is there and otherwise says what is missing. Same
# convention as DARLING_CRYPTOKIT.

set(DARLING_SWIFT_RUNTIME AUTO CACHE STRING "Build libswiftCore.dylib from source: ON, OFF, or AUTO (when its sources and tools are there)")
set_property(CACHE DARLING_SWIFT_RUNTIME PROPERTY STRINGS AUTO ON OFF)
set(SWIFT_RUNTIME_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-runtime" CACHE PATH
	"Checkout of the Swift runtime sources for the release in version.txt")

if (NOT DARLING_SWIFT_RUNTIME MATCHES "^(AUTO|ON|OFF)$")
	message(FATAL_ERROR "DARLING_SWIFT_RUNTIME must be AUTO, ON or OFF, not '${DARLING_SWIFT_RUNTIME}'")
endif()
if (DARLING_SWIFT_RUNTIME STREQUAL "OFF" OR NOT BUILD_TARGET_64BIT)
	return()
endif()

find_program(DARLING_NINJA NAMES ninja ninja-build)
mark_as_advanced(DARLING_NINJA)
file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/version.txt" runtime_version LIMIT_COUNT 1)
string(REGEX REPLACE "\\.[0-9]+$" "" runtime_series "${runtime_version}")
set(runtime_missing)
if (NOT SWIFT_TOOLCHAIN_FOUND)
	set(runtime_missing "there is no Swift toolchain")
elseif (NOT SWIFT_TOOLCHAIN_VERSION MATCHES "^${runtime_series}(\\.|$)")
	# The standard library belongs to the compiler of its own release.
	set(runtime_missing "the Swift toolchain is ${SWIFT_TOOLCHAIN_VERSION}, and the sources need ${runtime_series}")
elseif (NOT EXISTS "${SWIFT_TOOLCHAIN_USR}/bin/clang++")
	set(runtime_missing "the Swift toolchain has no clang++")
elseif (NOT EXISTS "${SWIFT_RUNTIME_SOURCE_DIR}/Runtimes/Core/CMakeLists.txt")
	set(runtime_missing "SWIFT_RUNTIME_SOURCE_DIR (${SWIFT_RUNTIME_SOURCE_DIR}) is not a checkout (git submodule update --init)")
elseif (CMAKE_VERSION VERSION_LESS 3.29)
	set(runtime_missing "it needs CMake 3.29, and this is ${CMAKE_VERSION}")
elseif (NOT DARLING_NINJA)
	set(runtime_missing "it needs ninja")
endif()
if (runtime_missing)
	if (DARLING_SWIFT_RUNTIME STREQUAL "ON")
		message(FATAL_ERROR "libswiftCore.dylib cannot be built from source: ${runtime_missing}")
	endif()
	message(STATUS "libswiftCore.dylib is not built from source, the prebuilt one is installed: ${runtime_missing} (DARLING_SWIFT_RUNTIME=AUTO)")
	return()
endif()

message(STATUS "libswiftCore.dylib is built from source (${SWIFT_RUNTIME_SOURCE_DIR})")

# The macOS version that the library in this directory is built for.
set(runtime_deployment_target 13.0)
set(runtime_dir "${CMAKE_CURRENT_SOURCE_DIR}/runtime")
set(runtime_binary_dir "${CMAKE_CURRENT_BINARY_DIR}/runtime")
set(runtime_tools "${CMAKE_BINARY_DIR}/src/external/cctools-port/cctools/ar/${APPLE_TARGET_TRIPLET_PRIMARY}")

# Swift's Runtimes directory is filled with copies of the library's sources before it is built (its Resync.cmake). That
# is done in the build directory: a view of the checkout with links to its other directories.
set(runtime_view "${runtime_binary_dir}/source")
file(MAKE_DIRECTORY "${runtime_view}")
foreach(entry include lib stdlib utils)
	file(CREATE_LINK "${SWIFT_RUNTIME_SOURCE_DIR}/${entry}" "${runtime_view}/${entry}" SYMBOLIC)
endforeach()
file(GLOB_RECURSE runtime_sources CONFIGURE_DEPENDS "${SWIFT_RUNTIME_SOURCE_DIR}/Runtimes/*" "${SWIFT_RUNTIME_SOURCE_DIR}/stdlib/*")
set(runtime_view_stamp "${runtime_binary_dir}/source.stamp")
add_custom_command(
	OUTPUT "${runtime_view_stamp}"
	COMMAND "${CMAKE_COMMAND}" -E copy_directory_if_different "${SWIFT_RUNTIME_SOURCE_DIR}/Runtimes" "${runtime_view}/Runtimes"
	COMMAND "${CMAKE_COMMAND}" -DStringProcessing_ROOT_DIR=none -P "${runtime_view}/Runtimes/Resync.cmake"
	COMMAND "${CMAKE_COMMAND}" -E touch "${runtime_view_stamp}"
	DEPENDS ${runtime_sources}
	COMMENT "Collecting the sources of the Swift runtime"
	VERBATIM)
add_custom_target(swiftCore_source DEPENDS "${runtime_view_stamp}")

# SWIFT_RUNTIME_PUBLIC_HEADERS_ONLY: Darling's SDK has headers that Apple's public one has not (dyld_priv.h, ...). The
# release was built without them, and what the runtime does with them differs in more than speed.
set(runtime_cxx_flags "-DSWIFT_RUNTIME_PUBLIC_HEADERS_ONLY=1 -nostdinc++ -isystem \"${DARLING_TOP_DIRECTORY}/src/external/libcxx/include\" -isystem \"${DARLING_TOP_DIRECTORY}/src/external/libcxxabi/include\"")

_darling_swift_archs(runtime_archs)
set(runtime_archives)
foreach(arch IN LISTS runtime_archs)
	set(dir "${runtime_binary_dir}/${arch}")
	set(archive "${dir}/Core/libswiftCore.dylib")
	add_custom_command(
		OUTPUT "${dir}/build.ninja"
		COMMAND "${CMAKE_COMMAND}" -E env PYTHONDONTWRITEBYTECODE=1
			"${CMAKE_COMMAND}" -G Ninja -S "${runtime_view}/Runtimes/Core" -B "${dir}"
			"-DCMAKE_MAKE_PROGRAM=${DARLING_NINJA}"
			"-DCMAKE_TOOLCHAIN_FILE=${runtime_dir}/toolchain.cmake"
			"-DCMAKE_PROJECT_INCLUDE=${runtime_dir}/archive.cmake"
			"-DRUNTIME_ARCH=${arch}" "-DRUNTIME_DEPLOYMENT_TARGET=${runtime_deployment_target}"
			"-DRUNTIME_SDK=${DARLING_SWIFT_SDK}" "-DRUNTIME_TOOLCHAIN_USR=${SWIFT_TOOLCHAIN_USR}"
			"-DRUNTIME_AR=${runtime_tools}-ar" "-DRUNTIME_RANLIB=${runtime_tools}-ranlib"
			-C "${runtime_view}/Runtimes/Core/cmake/caches/Vendors/Apple/apple-common.cmake"
			-DCMAKE_BUILD_TYPE=Release "-DCMAKE_CXX_FLAGS=${runtime_cxx_flags}"
			# The sources put Swift.swiftmodule in a directory; without this, CMake 4.4.3 to 4.5.1 write a file of that name.
			-DCMAKE_POLICY_DEFAULT_CMP0195=NEW
			"-DSwiftCore_ARCH_SUBDIR=${arch}" -DSwiftCore_PLATFORM_SUBDIR=macosx
			# As in the release; the first three differ from the defaults for Apple's own build.
			-DSwiftCore_ENABLE_RUNTIME_FUNCTION_COUNTERS=OFF -DSwiftCore_ENABLE_STRICT_AVAILABILITY=OFF
			-DSwiftCore_OPTIMIZATION_REMARKS=OFF -DSwiftCore_ENABLE_ENVIRONMENT=ON
			-DSwiftCore_ENABLE_STDLIB_TRACING=ON
			# Needs a function that no public header declares.
			-DSwiftCore_ENABLE_OS_TRACE_LAZY_INIT=OFF
			-DSwiftCore_ENABLE_ONONESUPPORT=OFF
		DEPENDS "${runtime_dir}/toolchain.cmake" "${runtime_dir}/archive.cmake" swiftCore_source "${runtime_view_stamp}"
		COMMENT "Configuring the Swift runtime for ${arch}"
		VERBATIM)
	# Always run: ninja knows when there is nothing to do, also after a change of an SDK header.
	add_custom_target(swiftCore_${arch}
		# The generator scripts in the checkout's utils would leave their byte code there.
		COMMAND "${CMAKE_COMMAND}" -E env PYTHONDONTWRITEBYTECODE=1
			"${CMAKE_COMMAND}" --build "${dir}" --parallel 4 --target Core/libswiftCore.dylib
		BYPRODUCTS "${archive}"
		DEPENDS "${dir}/build.ninja"
		COMMENT "Building the Swift runtime for ${arch}"
		VERBATIM)
	add_dependencies(swiftCore_${arch} "${APPLE_TARGET_TRIPLET_PRIMARY}-ar" ranlib)
	list(APPEND runtime_archives "${archive}")
endforeach()

# One archive for all slices
set(runtime_archive "${runtime_binary_dir}/libswiftCore.a")
set(runtime_lipo "${CMAKE_BINARY_DIR}/src/external/cctools-port/cctools/misc/lipo")
set(runtime_targets)
foreach(arch IN LISTS runtime_archs)
	list(APPEND runtime_targets swiftCore_${arch})
endforeach()
add_custom_command(
	OUTPUT "${runtime_archive}"
	COMMAND "${runtime_lipo}" -create ${runtime_archives} -output "${runtime_archive}"
	DEPENDS ${runtime_archives} lipo
	COMMENT "Joining the slices of the Swift runtime"
	VERBATIM)
add_custom_target(swiftCore_objects DEPENDS "${runtime_archive}")
add_dependencies(swiftCore_objects ${runtime_targets})

set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswiftCore.dylib")
set(DARLING_LIB_ARCHS ${runtime_archs})
add_darling_library(swiftCore SHARED "${runtime_dir}/variant_version_check.c")
unset(DARLING_LIB_ARCHS)
unset(DYLIB_INSTALL_NAME)
list(GET runtime_archs 0 runtime_first_arch)
set_property(TARGET swiftCore APPEND_STRING PROPERTY LINK_FLAGS
	" -mmacosx-version-min=${runtime_deployment_target} -Wl,-force_load,\"${runtime_archive}\" -Wl,-sectcreate,__TEXT,__info_plist,\"${runtime_binary_dir}/${runtime_first_arch}/Core/Info.plist\"")
set_property(TARGET swiftCore APPEND PROPERTY LINK_DEPENDS "${runtime_archive}")
add_dependencies(swiftCore swiftCore_objects)
# The version checks of the compiler's runtime are linked in, not part of the library's interface.
set_property(TARGET swiftCore APPEND_STRING PROPERTY LINK_FLAGS
	" -Wl,-unexported_symbol,___isPlatformVersionAtLeast -Wl,-unexported_symbol,___isOSVersionAtLeast")
target_link_libraries(swiftCore cxx objc system clang_rt_osx)
install(TARGETS swiftCore DESTINATION libexec/darling/usr/lib/swift)
