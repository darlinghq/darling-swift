# SwiftUI.framework, built from OpenSwiftUI as the Swift module SwiftUI, so that the mangled names are the ones
# applications import from Apple's framework. Included from the parent CMakeLists.txt when DARLING_BUILD_OPENSWIFTUI is ON
# and the Swift toolchain was found, after the overlays it imports; README.md says what is built and from which sources.
#
# What is built (target openswiftui builds all of it):
#   swift-log                                 -> usr/lib/libLogging.dylib
#   OpenObservation                           -> usr/lib/libOpenObservation.dylib
#   OpenAttributeGraph, staged                -> System/Library/PrivateFrameworks/AttributeGraph.framework
#   OpenAttributeGraphShims                   -> in SwiftUICore.framework
#   OpenRenderBox (+ Shims)                   -> usr/lib/libOpenRenderBox.dylib
#   OpenCoreGraphicsShims, OpenQuartzCoreShims -> modules only
#   OpenSwiftUICore + OpenSwiftUI_SPI         -> System/Library/Frameworks/SwiftUICore.framework
#   OpenSwiftUI + COpenSwiftUI                -> System/Library/Frameworks/SwiftUI.framework (re-exports SwiftUICore)
# The two are compiled as the one module SwiftUI and only linked apart: a name of the module does not say which of the
# two binaries has it, and compiling two modules would rename or drop the names of conformances and extensions that cross
# them.
# SwiftUI links these libraries directly so dyld loads them automatically without DYLD_INSERT_LIBRARIES.

set(OPENSWIFTUI_DIR "${CMAKE_CURRENT_SOURCE_DIR}/overlays/OpenSwiftUI")
# The 64-bit slices of this build. The Swift modules are compiled for each of them by darling_swift.cmake, the C-family sources
# by osui_native_objects below, and the objects of the slices are joined with lipo, so the libraries are fat like the
# overlays.
set(osui_archs ${DARLING_ARCHS_64BIT})

# With DARLING_BUILD_OPENSWIFTUI=AUTO a build host that cannot stage the sources gets a warning and no SwiftUI, as
# one that has no Swift toolchain does; with ON it is an error. The warning says that this build has no SwiftUI, because
# under AUTO the same commit builds with it on one host and without it on another.
macro(osui_unavailable reason)
	if (DARLING_BUILD_OPENSWIFTUI STREQUAL "AUTO")
		message(WARNING "THIS BUILD HAS NO SwiftUI.framework: ${reason}\n"
			"DARLING_BUILD_OPENSWIFTUI is AUTO, so the build goes on without it; the same commit builds it where this works. "
			"-DDARLING_BUILD_OPENSWIFTUI=OFF says that SwiftUI is not wanted, ON makes this an error.")
		return()
	endif()
	message(FATAL_ERROR "${reason}")
endmacro()

# file(CONFIGURE), the CMP0116 depfiles and LAST_EXT. Darling itself needs less, so this is checked here and not by the
# top level.
if (CMAKE_VERSION VERSION_LESS 3.20)
	osui_unavailable("it needs CMake 3.20 or newer (this is ${CMAKE_VERSION})")
endif()
# python3 stages the sources.
find_program(OPENSWIFTUI_PYTHON NAMES python3 python)
if (NOT OPENSWIFTUI_PYTHON)
	osui_unavailable("staging OpenSwiftUI needs python3")
endif()

# The submodules of Darling must have what SwiftUI needs from them (prerequisites.cmake).
include("${OPENSWIFTUI_DIR}/prerequisites.cmake")
osui_missing_prerequisites("${DARLING_TOP_DIRECTORY}" osui_missing osui_prerequisite_files)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${osui_prerequisite_files})
if (osui_missing)
	osui_unavailable("Darling's submodule pointers are older than SwiftUI needs:${osui_missing}")
endif()

# --- The sources -------------------------------------------------------------------------------------------------------

# Every source is a git submodule of Darling under src/external (README.md lists them), with Darling's changes as commits on
# its master branch, so nothing is fetched or patched here. A checkout that lacks one leaves SwiftUI out of an AUTO build
# and stops an ON build.
set(osui_external "${DARLING_TOP_DIRECTORY}/src/external")
set(OSUI_SRC "${osui_external}/OpenSwiftUI")
set(OAG_SRC "${osui_external}/OpenAttributeGraph")
set(ORB_SRC "${osui_external}/OpenRenderBox")
set(OO_SRC "${osui_external}/OpenObservation")
set(OCG_SRC "${osui_external}/OpenCoreGraphics")
set(LOG_SRC "${osui_external}/swift-log")
set(SWIFT_SRC "${osui_external}/swift-runtime-headers")
set(osui_missing_sources "")
foreach(osui_source OSUI_SRC|Sources/OpenSwiftUI OAG_SRC|Sources/OpenAttributeGraph ORB_SRC|Sources/OpenRenderBox
		OO_SRC|Sources/OpenObservation OCG_SRC|Sources/OpenCoreGraphicsShims LOG_SRC|Sources/Logging
		SWIFT_SRC|include/swift/Runtime/CMakeConfig.h.in)
	string(REPLACE "|" ";" osui_fields "${osui_source}")
	list(GET osui_fields 0 osui_var)
	list(GET osui_fields 1 osui_marker)
	if (NOT EXISTS "${${osui_var}}/${osui_marker}")
		string(APPEND osui_missing_sources " ${${osui_var}}")
	endif()
endforeach()
if (osui_missing_sources)
	if (DARLING_BUILD_OPENSWIFTUI STREQUAL "AUTO")
		message(STATUS "SwiftUI.framework is not built: these submodules are not checked out:${osui_missing_sources} "
			"(git submodule update --init --jobs 8; DARLING_BUILD_OPENSWIFTUI=AUTO)")
		return()
	endif()
	message(FATAL_ERROR "DARLING_BUILD_OPENSWIFTUI=ON needs the submodules that are not checked out:${osui_missing_sources}\n"
		"Run git submodule update --init --jobs 8")
endif()

# OpenSwiftUICore and OpenSwiftUI become one tree (module SwiftUI), and OpenAttributeGraph takes the names of Apple's
# AttributeGraph (stage/).
include("${OPENSWIFTUI_DIR}/stage/stage.cmake")
set(OSUI_STAGE "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-stage")
set(OAG_STAGE "${CMAKE_CURRENT_BINARY_DIR}/attributegraph-stage")
osui_stage(osui_stage_error "${OPENSWIFTUI_DIR}/stage/stage-as-swiftui.py" "${OSUI_SRC}/Sources" "${OSUI_STAGE}")
if (osui_stage_error)
	osui_unavailable("${osui_stage_error}")
endif()
osui_stage(osui_stage_error "${OPENSWIFTUI_DIR}/stage/stage-as-attributegraph.py" "${OAG_SRC}/Sources" "${OAG_STAGE}")
if (osui_stage_error)
	osui_unavailable("${osui_stage_error}")
endif()
file(GLOB_RECURSE openswiftuicore_swift_sources "${OSUI_STAGE}/Sources/OpenSwiftUICore/*.swift")
list(SORT openswiftuicore_swift_sources)
list(LENGTH openswiftuicore_swift_sources openswiftuicore_swift_count)
file(GLOB_RECURSE openswiftui_swift_sources "${OSUI_STAGE}/Sources/OpenSwiftUI/*.swift")
# Darling builds the runtime framework without OpenSwiftUIMacros, its compiler plugin.
# Finding DeveloperToolsSupport is insufficient to provide the Preview macro.
list(REMOVE_ITEM openswiftui_swift_sources "${OSUI_STAGE}/Sources/OpenSwiftUI/Macro/PreviewMacro.swift")
list(SORT openswiftui_swift_sources)
list(LENGTH openswiftui_swift_sources openswiftui_swift_count)
message(STATUS "OpenSwiftUI: ${openswiftuicore_swift_count} SwiftUICore and ${openswiftui_swift_count} SwiftUI Swift files staged as the module SwiftUI")

# --- Flags shared by the C-family compiles ------------------------------------------------------------------------------

# Module maps the build writes: the SwiftPM ones are generated, so they are generated here too. COpenSwiftUI is a plain
# umbrella over its directory; OpenObservationCxx has no public headers (its include directory is empty upstream).
set(OSUI_MODMAPS "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-modulemaps")
# file(CONFIGURE) writes only when the text changes: a newer module map would recompile what includes it.
# The UIKit shims are for OpenSwiftUI's iOS targets (their sources are excluded below);
# listing them in this umbrella would type-check them on macOS, where they need the full
# UIKit-for-Mac surface. Exclude the whole Shims/UIKit directory from the module.
file(GLOB _osui_uikit_shim_headers "${OSUI_SRC}/Sources/COpenSwiftUI/Shims/UIKit/*.h")
set(_osui_uikit_excludes "")
foreach(_osui_header IN LISTS _osui_uikit_shim_headers)
	string(APPEND _osui_uikit_excludes " exclude header \"${_osui_header}\"\n")
endforeach()
file(CONFIGURE OUTPUT "${OSUI_MODMAPS}/COpenSwiftUI.modulemap" CONTENT "module COpenSwiftUI {\n umbrella \"${OSUI_SRC}/Sources/COpenSwiftUI\"\n${_osui_uikit_excludes} export *\n}\n" @ONLY)
file(CONFIGURE OUTPUT "${OSUI_MODMAPS}/OpenObservationCxx.modulemap" CONTENT "module OpenObservationCxx {\n export *\n}\n" @ONLY)

set(osui_clang "${SWIFT_TOOLCHAIN_USR}/bin/clang")
set(osui_sysroot -isysroot "${DARLING_SWIFT_SDK}")
set(osui_bridged "-DCF_BRIDGED_TYPE(...)=" "-DCG_BRIDGED_TYPE(...)=")
set(osui_subframeworks -F "${DARLING_SWIFT_SDK}/System/Library/Frameworks/CoreServices.framework/Frameworks")
set(osui_oag_includes "${OAG_STAGE}/Sources/OpenAttributeGraphCxx/include" "${OAG_STAGE}/Sources/Utilities/include"
	"${OAG_STAGE}/Sources/Platform/include")
set(osui_orb_cxx_include "${ORB_SRC}/Sources/OpenRenderBoxCxx/include")
# swift/Runtime/Config.h includes CMakeConfig.h, which the Swift build generates from a template with the version.
set(SWIFT_VERSION_MAJOR 6)
set(SWIFT_VERSION_MINOR 3)
configure_file("${SWIFT_SRC}/include/swift/Runtime/CMakeConfig.h.in"
	"${CMAKE_CURRENT_BINARY_DIR}/openswiftui-generated/swift/Runtime/CMakeConfig.h" @ONLY)
set(osui_swift_runtime_includes "${SWIFT_SRC}/include" "${SWIFT_SRC}/stdlib/include" "${SWIFT_SRC}/stdlib/public/SwiftShims"
	"${CMAKE_CURRENT_BINARY_DIR}/openswiftui-generated")
set(osui_libcxx "${DARLING_TOP_DIRECTORY}/src/external/libcxx/include")
set(osui_clang_modules "${DARLING_SWIFT_MODULE_CACHE}/openswiftui-clang")

# osui_native_objects(<out var> <group> [SWIFT_MODULES] FLAGS <flags...> SOURCES <files...>): one object per source, compiled
# by the toolchain's clang against Darling's SDK, which is what the Swift modules are compiled against too. The extension
# picks the language: .c, .cpp (C++20 against Darling's libc++), .m and .mm (Objective-C with ARC). Each source is compiled
# for every slice and the slices are joined with lipo (_darling_swift_fat_objects), in the order of the sources. With
# SWIFT_MODULES the slice's directory of Swift modules is searched too (the shims that import the modules of this build).
# <group> names the objects' directory and has to be unique.
function(osui_native_objects out group)
	# The depfile is written where the object is, relative to the build directory (CMake 3.20 and newer).
	cmake_policy(SET CMP0116 NEW)
	cmake_parse_arguments(N "SWIFT_MODULES" "" "FLAGS;SOURCES" ${ARGN})
	foreach(arch IN LISTS osui_archs)
		set(arch_flags -target ${arch}-apple-macosx${DARLING_SWIFT_DEPLOYMENT_TARGET})
		# The arm64 baseline of Darling's own code (src/CMakeLists.txt)
		if (arch STREQUAL "arm64" AND DARLING_ARM64_CPU)
			list(APPEND arch_flags -mcpu=${DARLING_ARM64_CPU})
		endif()
		if (N_SWIFT_MODULES)
			list(APPEND arch_flags "-I${DARLING_SWIFT_MODULE_DIR}/${arch}")
		endif()
		osui_native_slice(objects_${arch} "${group}/${arch}" ${arch_flags} ${N_FLAGS} SOURCES ${N_SOURCES})
	endforeach()
	_darling_swift_fat_objects("openswiftui-${group}" objects objects ${osui_archs})
	set_source_files_properties(${objects} PROPERTIES EXTERNAL_OBJECT TRUE GENERATED TRUE)
	set(${out} ${objects} PARENT_SCOPE)
endfunction()

# osui_native_slice(<out var> <directory> <flags...> SOURCES <files...>): the objects of one slice, for osui_native_objects.
function(osui_native_slice out dir)
	cmake_policy(SET CMP0116 NEW)
	cmake_parse_arguments(N "" "" "SOURCES" ${ARGN})
	set(N_FLAGS ${N_UNPARSED_ARGUMENTS})
	set(objects)
	foreach(src IN LISTS N_SOURCES)
		get_filename_component(ext "${src}" LAST_EXT)
		if (ext STREQUAL ".c")
			set(lang -x c)
		elseif (ext STREQUAL ".cpp")
			set(lang -x c++ -std=c++20 -nostdinc++ -isystem "${osui_libcxx}")
		elseif (ext STREQUAL ".m")
			set(lang -x objective-c -fobjc-arc)
		elseif (ext STREQUAL ".mm")
			set(lang -x objective-c++ -std=c++20 -nostdinc++ -isystem "${osui_libcxx}" -fobjc-arc -fno-objc-arc-exceptions)
		else()
			message(FATAL_ERROR "osui_native_objects: no rule for ${src}")
		endif()
		string(SHA1 name "${src}")
		string(SUBSTRING "${name}" 0 12 name)
		get_filename_component(base "${src}" NAME)
		set(object "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-objects/${dir}/${base}.${name}.o")
		add_custom_command(
			OUTPUT "${object}"
			COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-objects/${dir}"
			COMMAND "${osui_clang}" -O2 ${osui_sysroot} ${N_FLAGS} ${lang} -MD -MF "${object}.d" -c "${src}" -o "${object}"
			DEPENDS "${src}"
			DEPFILE "${object}.d"
			COMMENT "Compiling ${base} for ${dir}"
			VERBATIM)
		list(APPEND objects "${object}")
	endforeach()
	set_source_files_properties(${objects} PROPERTIES EXTERNAL_OBJECT TRUE GENERATED TRUE)
	set(${out} ${objects} PARENT_SCOPE)
endfunction()

set(osui_link_flags
	"-mmacosx-version-min=${DARLING_SWIFT_DEPLOYMENT_TARGET} -Wl,-ignore_auto_link -Wl,-L,${DARLING_SWIFT_RUNTIME_DIR} -Wl,-L,${CMAKE_CURRENT_BINARY_DIR}")
set(osui_runtime_libraries system objc cxx cxxabi
	"${DARLING_SWIFT_RUNTIME_DIR}/libswiftCore.dylib" "${DARLING_SWIFT_RUNTIME_DIR}/libswift_Concurrency.dylib"
	"${DARLING_SWIFT_RUNTIME_DIR}/libswiftSynchronization.dylib"
	swiftDarwin swiftDispatch swiftObjectiveC swiftCoreFoundation swiftCoreGraphics swiftFoundation swiftXPC swiftCoreText
	swiftCombine swiftQuartzCore CoreFoundation CoreGraphics Foundation QuartzCore z)
# The Metal overlay, when built from source, is autolinked by what imports Metal.
if (Metal IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	list(APPEND osui_runtime_libraries swiftMetal)
endif()

# osui_dylib(<target> <install name> <objects...>): a library over the Swift runtime and the overlays, installed under
# usr/lib. Undefined symbols are an error: every symbol the library needs resolves in the overlays or the frameworks.
# The objects of the Swift modules autolink the overlay of each module they import, directly or through a Clang module
# (OpenRenderBox imports QuartzCore through its Objective-C headers), so the overlays they can reach are linked here
# whether or not the Clang modules of the day still pull them in as dependencies of each other.
function(osui_dylib name install_name)
	set(DYLIB_INSTALL_NAME "${install_name}")
	set(DARLING_LIB_ARCHS ${osui_archs})
	add_darling_library(${name} SHARED ${ARGN})
	set_target_properties(${name} PROPERTIES LINKER_LANGUAGE C OUTPUT_NAME "${name}")
	set_property(TARGET ${name} APPEND_STRING PROPERTY LINK_FLAGS " ${osui_link_flags}")
	target_link_libraries(${name} PRIVATE ${osui_runtime_libraries})
	install(TARGETS ${name} DESTINATION libexec/darling/usr/lib)
endfunction()

# The overlays and frameworks every module of this build imports.
set(osui_overlay_modules Foundation CoreGraphics os Dispatch XPC CoreFoundation ObjectiveC Darwin)

# --- swift-log: libLogging.dylib ----------------------------------------------------------------------------------------

file(GLOB_RECURSE osui_logging_sources "${LOG_SRC}/Sources/Logging/*.swift")
list(SORT osui_logging_sources)
# Applications bundle swift-log too. The ABI name keeps this copy's symbols and Objective-C class names apart from theirs;
# it is still imported as Logging.
add_darling_swift_object(Logging
	SOURCES ${osui_logging_sources}
	MODULES ${osui_overlay_modules}
	FLAGS ${overlay_shims} -module-abi-name DarlingSwiftLog -swift-version 6 -package-name swift_log -DSWIFT_PACKAGE
		-enable-upcoming-feature ExistentialAny -enable-upcoming-feature MemberImportVisibility)
osui_dylib(OpenSwiftUILogging "/usr/lib/libLogging.dylib" ${Logging_OBJECT})
set_target_properties(OpenSwiftUILogging PROPERTIES OUTPUT_NAME Logging)

# --- OpenObservation: libOpenObservation.dylib --------------------------------------------------------------------------

file(GLOB_RECURSE osui_oo_swift "${OO_SRC}/Sources/OpenObservation/*.swift")
list(SORT osui_oo_swift)
add_darling_swift_object(OpenObservation
	SOURCES ${osui_oo_swift}
	MODULES ${osui_overlay_modules}
	FLAGS ${overlay_shims} -enable-library-evolution -DSWIFT_PACKAGE)
set(osui_common_native_flags ${osui_bridged} -fblocks -DOPENATTRIBUTEGRAPH -DOPENATTRIBUTEGRAPH_DARLING
	-DOPENRENDERBOX_CF_CGTYPES=1 -include "${DARLING_SWIFT_SDK}/System/Library/Frameworks/CoreGraphics.framework/Headers/CoreGraphicsExport.h"
	${osui_subframeworks})
foreach(include IN LISTS osui_oag_includes osui_orb_cxx_include osui_swift_runtime_includes)
	list(APPEND osui_common_native_flags -I "${include}")
endforeach()
list(APPEND osui_common_native_flags -I "${ORB_SRC}/Sources/OpenRenderBoxShims/include")
file(GLOB_RECURSE osui_oo_native "${OO_SRC}/Sources/OpenObservationCxx/*.cpp")
list(SORT osui_oo_native)
osui_native_objects(osui_oo_objects OpenObservation FLAGS ${osui_common_native_flags} SOURCES ${osui_oo_native})
osui_dylib(OpenSwiftUIObservation "/usr/lib/libOpenObservation.dylib" ${OpenObservation_OBJECT} ${osui_oo_objects})
set_target_properties(OpenSwiftUIObservation PROPERTIES OUTPUT_NAME OpenObservation)

# --- AttributeGraph.framework, from OpenAttributeGraph -----------------------------------------------------------------------

set(osui_oag_swift_flags ${overlay_shims} -enable-library-evolution -DSWIFT_PACKAGE -package-name openattributegraph
	-DOPENATTRIBUTEGRAPH -DOPENATTRIBUTEGRAPH_DARLING -DOPENATTRIBUTEGRAPH_RELEASE_2024 -DOPENATTRIBUTEGRAPH_SUPPORT_2021_API
	-DOPENATTRIBUTEGRAPH_SUPPORT_2022_API -DOPENATTRIBUTEGRAPH_SUPPORT_2023_API -DOPENATTRIBUTEGRAPH_SUPPORT_2024_API
	-enable-upcoming-feature InternalImportsByDefault -enable-experimental-feature Extern -Xcc -DOPENATTRIBUTEGRAPH)
foreach(include IN LISTS osui_oag_includes)
	list(APPEND osui_oag_swift_flags -Xcc -fmodule-map-file=${include}/module.modulemap -Xcc -I${include})
endforeach()
foreach(include IN LISTS osui_swift_runtime_includes)
	list(APPEND osui_oag_swift_flags -Xcc -isystem${include})
endforeach()
file(GLOB_RECURSE osui_oag_swift "${OAG_STAGE}/Sources/AttributeGraph/*.swift")
# The shims SwiftUI imports the graph through are not staged: upstream's adapter for a module named AttributeGraph.
file(GLOB_RECURSE osui_oag_shims_swift "${OAG_SRC}/Sources/OpenAttributeGraphShims/*.swift")
list(SORT osui_oag_swift)
list(SORT osui_oag_shims_swift)
add_darling_swift_object(AttributeGraph SOURCES ${osui_oag_swift} MODULES ${osui_overlay_modules} FLAGS ${osui_oag_swift_flags})
add_darling_swift_object(OpenAttributeGraphShims SOURCES ${osui_oag_shims_swift} MODULES AttributeGraph ${osui_overlay_modules}
	FLAGS ${osui_oag_swift_flags} -DOPENATTRIBUTEGRAPH_ATTRIBUTEGRAPH)
file(GLOB_RECURSE osui_oag_native "${OAG_STAGE}/Sources/OpenAttributeGraphCxx/*.c" "${OAG_STAGE}/Sources/OpenAttributeGraphCxx/*.cpp"
	"${OAG_STAGE}/Sources/OpenAttributeGraphCxx/*.mm")
list(SORT osui_oag_native)
osui_native_objects(osui_oag_objects AttributeGraph FLAGS ${osui_common_native_flags} SOURCES ${osui_oag_native})
include(darling_framework)
# The private framework under Apple's install name and current version (compatibility stays at the default, 1.0.0, as
# Apple's). Not add_darling_swift_library: it adds autolink symbols that Apple's library does not export.
function(osui_attributegraph_framework)
	set(DARLING_LIB_ARCHS ${osui_archs})
	set(DYLIB_CURRENT_VERSION 7.0.80)
	add_framework(AttributeGraph PRIVATE CURRENT_VERSION VERSION A
		LINK_FLAGS "${osui_link_flags}"
		DEPENDENCIES ${osui_runtime_libraries}
		OBJECTS ${ARGN})
	set_target_properties(AttributeGraph PROPERTIES LINKER_LANGUAGE C)
endfunction()
osui_attributegraph_framework(${AttributeGraph_OBJECT} ${osui_oag_objects})

# --- OpenRenderBox: libOpenRenderBox.dylib ------------------------------------------------------------------------------

set(osui_orb_swift_flags ${overlay_shims} -enable-library-evolution -DSWIFT_PACKAGE -package-name openrenderbox
	-DOPENRENDERBOX_CF_CGTYPES -Xcc -DOPENRENDERBOX_CF_CGTYPES=1
	-Xcc -fmodule-map-file=${osui_orb_cxx_include}/module.modulemap -Xcc -I${osui_orb_cxx_include})
file(GLOB_RECURSE osui_orb_swift "${ORB_SRC}/Sources/OpenRenderBox/*.swift")
file(GLOB_RECURSE osui_orb_shims_swift "${ORB_SRC}/Sources/OpenRenderBoxShims/*.swift")
list(SORT osui_orb_swift)
list(SORT osui_orb_shims_swift)
add_darling_swift_object(OpenRenderBox SOURCES ${osui_orb_swift} MODULES ${osui_overlay_modules} QuartzCore FLAGS ${osui_orb_swift_flags})
add_darling_swift_object(OpenRenderBoxShims SOURCES ${osui_orb_shims_swift} MODULES OpenRenderBox ${osui_overlay_modules} QuartzCore
	FLAGS ${osui_orb_swift_flags})
file(GLOB_RECURSE osui_orb_native "${ORB_SRC}/Sources/OpenRenderBoxCxx/*.c" "${ORB_SRC}/Sources/OpenRenderBoxCxx/*.cpp"
	"${ORB_SRC}/Sources/OpenRenderBoxCxx/*.m" "${ORB_SRC}/Sources/OpenRenderBoxCxx/*.mm")
list(SORT osui_orb_native)
osui_native_objects(osui_orb_objects OpenRenderBox FLAGS ${osui_common_native_flags} SOURCES ${osui_orb_native})
osui_dylib(OpenSwiftUIRenderBox "/usr/lib/libOpenRenderBox.dylib"
	${OpenRenderBox_OBJECT} ${OpenRenderBoxShims_OBJECT} ${osui_orb_objects})
set_target_properties(OpenSwiftUIRenderBox PROPERTIES OUTPUT_NAME OpenRenderBox)

# --- OpenCoreGraphicsShims, OpenQuartzCoreShims: the modules SwiftUI re-exports CoreGraphics and QuartzCore through -----------

# Importing one of the SDK's frameworks loads its overlay if that is built by then, and takes the framework without it if it
# is not. A compile therefore names the overlay modules of the frameworks it imports, here and below: nothing else makes
# a build from a clean tree wait for them.
foreach(shim OpenCoreGraphicsShims OpenQuartzCoreShims)
	file(GLOB_RECURSE osui_shim_swift "${OCG_SRC}/Sources/${shim}/*.swift")
	add_darling_swift_object(${shim} SOURCES ${osui_shim_swift} MODULES ${osui_overlay_modules} QuartzCore
		FLAGS ${overlay_shims} -enable-library-evolution -DSWIFT_PACKAGE -DOPENCOREGRAPHICS_COREGRAPHICS)
endforeach()

# --- SwiftUICore.framework and SwiftUI.framework ----------------------------------------------------------------------------------------------------

# The C and Objective-C shims of OpenSwiftUI: Sources/COpenSwiftUI as it is, Sources/OpenSwiftUI_SPI, both patched.
file(GLOB_RECURSE osui_shim_sources
	"${OSUI_SRC}/Sources/COpenSwiftUI/*.c" "${OSUI_SRC}/Sources/COpenSwiftUI/*.m"
	"${OSUI_SRC}/Sources/OpenSwiftUI_SPI/*.c" "${OSUI_SRC}/Sources/OpenSwiftUI_SPI/*.m")
# UIKit is for the iOS targets of OpenSwiftUI.
list(FILTER osui_shim_sources EXCLUDE REGEX "/UIKit/")
list(SORT osui_shim_sources)
set(osui_combine_helpers "${OPENCOMBINE_HELPERS_INCLUDE}")
set(osui_shim_modulemaps
	"${OSUI_MODMAPS}/COpenSwiftUI.modulemap" "${OSUI_SRC}/Sources/OpenSwiftUI_SPI/module.modulemap"
	"${osui_combine_helpers}/module.modulemap" "${OSUI_MODMAPS}/OpenObservationCxx.modulemap")
foreach(include IN LISTS osui_oag_includes)
	list(APPEND osui_shim_modulemaps "${include}/module.modulemap")
endforeach()
set(osui_shim_flags ${osui_subframeworks}
	-DOPENSWIFTUI_SWIFTUI_ABI=1 -DOPENSWIFTUI_CF_CGTYPES=1 -DOPENRENDERBOX_CF_CGTYPES=1 -DOPENSWIFTUI_LINK_COREUI=0
	-DOPENSWIFTUI_LINK_CORESVG=0 -DOPENSWIFTUI_NO_ADAPTIVE_IMAGE_GLYPH -DOPENSWIFTUI_DARLING=1 -Wno-undef-prefix
	${osui_bridged} -fblocks)
foreach(map IN LISTS osui_shim_modulemaps)
	list(APPEND osui_shim_flags -fmodule-map-file=${map})
endforeach()
foreach(include IN LISTS osui_oag_includes osui_orb_cxx_include)
	list(APPEND osui_shim_flags -I "${include}")
endforeach()
list(APPEND osui_shim_flags -I "${OO_SRC}/Sources/OpenObservationCxx/include" -I "${osui_combine_helpers}"
	-I "${OSUI_SRC}/Sources/OpenSwiftUI_SPI" -I "${OSUI_SRC}/Sources/COpenSwiftUI")
# The shims that import frameworks with @import need clang modules; the others are built without, as SwiftPM does.
# OpenSwiftUI_SPI is linked into SwiftUICore, COpenSwiftUI into SwiftUI, except for the files whose names macOS has in
# SwiftUICore.
set(osui_core_shims "/Sources/OpenSwiftUI_SPI/|/COpenSwiftUI/(Overlay/CoreVideo/DisplayLink\\.c|Overlay/AppKit/OpenSwiftUI\\+NSColor\\.m|Overlay/Foundation/OpenSwiftUI\\+NSThread\\.m|Util/ProtocolDescriptor\\.c)$")
set(osui_modular_shims ${osui_shim_sources})
list(FILTER osui_modular_shims INCLUDE REGEX "/Overlay/CoreGraphics/[^/]*\\.m$|/CUIDefaultDisplayGamut\\.m$")
set(osui_plain_shims ${osui_shim_sources})
list(REMOVE_ITEM osui_plain_shims ${osui_modular_shims})
foreach(part IN ITEMS core ui)
	set(part_plain ${osui_plain_shims})
	set(part_modular ${osui_modular_shims})
	if (part STREQUAL "core")
		list(FILTER part_plain INCLUDE REGEX "${osui_core_shims}")
		list(FILTER part_modular INCLUDE REGEX "${osui_core_shims}")
		set(part_module SwiftUICore)
	else()
		list(FILTER part_plain EXCLUDE REGEX "${osui_core_shims}")
		list(FILTER part_modular EXCLUDE REGEX "${osui_core_shims}")
		set(part_module SwiftUI)
	endif()
	set(plain_objects)
	set(modular_objects)
	if (part_plain)
		osui_native_objects(plain_objects ${part_module} SWIFT_MODULES FLAGS ${osui_shim_flags} SOURCES ${part_plain})
	endif()
	if (part_modular)
		osui_native_objects(modular_objects ${part_module}Modular SWIFT_MODULES FLAGS ${osui_shim_flags} -fmodules
			-fmodules-cache-path=${osui_clang_modules} SOURCES ${part_modular})
	endif()
	set(osui_${part}_shim_objects ${plain_objects} ${modular_objects})
endforeach()
list(LENGTH osui_shim_sources osui_shim_count)
message(STATUS "OpenSwiftUI: ${osui_shim_count} C and Objective-C shim sources")

# What a program that imports the module SwiftUI built here has to pass the compiler (the Clang modules the module refers to).
set(osui_swiftui_test_flags -Xcc -DOPENSWIFTUI_SWIFTUI_ABI=1 -Xcc -DOPENSWIFTUI_CF_CGTYPES=1 -Xcc -DOPENRENDERBOX_CF_CGTYPES=1
	-Xcc -DOPENSWIFTUI_NO_ADAPTIVE_IMAGE_GLYPH -Xcc -Wno-undef-prefix)
foreach(map IN LISTS osui_shim_modulemaps)
	list(APPEND osui_swiftui_test_flags -Xcc -fmodule-map-file=${map})
endforeach()
foreach(include IN LISTS osui_oag_includes osui_orb_cxx_include ITEMS "${OSUI_SRC}/Sources/OpenSwiftUI_SPI" "${OSUI_SRC}/Sources/COpenSwiftUI")
	list(APPEND osui_swiftui_test_flags -Xcc -I${include})
endforeach()

# The availability macros of OpenSwiftUI's Package.swift (all of them are 13.0-era except the one that stands for the
# future), the language features it turns on, and the private-import switches its internal modules rely on.
set(osui_availability_names OpenSwiftUI_v1_0 OpenSwiftUI_v1_4 OpenSwiftUI_v2_0 OpenSwiftUI_macOS_v2_0 OpenSwiftUI_v2_1
	OpenSwiftUI_v2_3 OpenSwiftUI_v3_0 OpenSwiftUI_v3_2 OpenSwiftUI_v3_4 OpenSwiftUI_v4_0 OpenSwiftUI_v4_1 OpenSwiftUI_v4_4
	OpenSwiftUI_v5_0 OpenSwiftUI_v5_1 OpenSwiftUI_v5_2 OpenSwiftUI_v5_4 OpenSwiftUI_v5_5 OpenSwiftUI_v6_0 OpenSwiftUI_v7_0
	OpenSwiftUI_v8_0)
set(osui_swiftui_flags ${overlay_shims} -module-abi-name SwiftUI -package-name darling_private_swiftui
	-DOPENSWIFTUI_DARLING -DOPENSWIFTUI_NO_MORPHOLOGY -DOPENSWIFTUI_NO_ADAPTIVE_IMAGE_GLYPH -DOPENSWIFTUI -DOPENSWIFTUI_SWIFTUI_ABI
	-DOPENATTRIBUTEGRAPH_DARLING -DOPENSWIFTUI_RELEASE_2024 -DOPENSWIFTUI_SUPPORT_2021_API -DOPENSWIFTUI_SUPPORT_2022_API
	-DOPENSWIFTUI_SUPPORT_2023_API -DOPENSWIFTUI_SUPPORT_2024_API -DOPENSWIFTUI_CF_CGTYPES -DOPENRENDERBOX_CF_CGTYPES
	-DOPENSWIFTUI_SWIFT_LOG -DOPENSWIFTUI_ENABLE_PRIVATE_IMPORTS -DSWIFT_PACKAGE -DSWIFT_MODULE_RESOURCE_BUNDLE_UNAVAILABLE
	-Xfrontend -enable-private-imports -Xfrontend -experimental-spi-only-imports
	-enable-upcoming-feature BareSlashRegexLiterals -enable-upcoming-feature InternalImportsByDefault
	-enable-upcoming-feature InferSendableFromCaptures -enable-experimental-feature Extern
	-Xcc -DOPENSWIFTUI_SWIFTUI_ABI=1 -Xcc -DOPENSWIFTUI_CF_CGTYPES=1 -Xcc -DOPENRENDERBOX_CF_CGTYPES=1
	-Xcc -DOPENSWIFTUI_LINK_COREUI=0 -Xcc -DOPENSWIFTUI_LINK_CORESVG=0 -Xcc -DOPENSWIFTUI_NO_ADAPTIVE_IMAGE_GLYPH
	-Xcc -DOPENSWIFTUI_DARLING=1 -Xcc -Wno-undef-prefix)
foreach(name IN LISTS osui_availability_names)
	list(APPEND osui_swiftui_flags -enable-experimental-feature
		"AvailabilityMacro=${name}:iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, visionOS 1.0")
endforeach()
list(APPEND osui_swiftui_flags -enable-experimental-feature
	"AvailabilityMacro=_distantFuture:iOS 99.0, macOS 99.0, tvOS 99.0, watchOS 99.0, visionOS 99.0")
foreach(map IN LISTS osui_shim_modulemaps)
	list(APPEND osui_swiftui_flags -Xcc -fmodule-map-file=${map})
endforeach()
foreach(include IN LISTS osui_oag_includes osui_orb_cxx_include osui_combine_helpers ITEMS
		"${OO_SRC}/Sources/OpenObservationCxx/include" "${OSUI_SRC}/Sources/OpenSwiftUI_SPI" "${OSUI_SRC}/Sources/COpenSwiftUI")
	list(APPEND osui_swiftui_flags -I "${include}" -Xcc -I${include})
endforeach()

# The framework is linked flat with the Open* / Logging libraries linked directly so dyld loads them automatically
# without DYLD_INSERT_LIBRARIES. -ignore_auto_link because the modules' autolink entries name libraries by their macOS install names.
#
# ld64 reads every library that a flat link names, and every library those re-export, by install name, and the build tree is
# not a sysroot: Darling's AppKit, QuartzCore and CoreText re-export frameworks (Security, CoreAudio, ffmpeg's libraries, ...)
# that no target of this build has to produce. So the frameworks are linked as stubs that have the install name and nothing
# else, and the overlay libraries by path (a target would bring the frameworks back as its link dependencies). At run time
# dyld loads the real ones through the stubs' install names.
# file(CONFIGURE) writes only when the text changes (a newer source would relink the stubs at every configure).
file(CONFIGURE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-stub.c" CONTENT "int openswiftui_link_stub;\n" @ONLY)
# osui_stub(<framework> <version>): a library that is only the install name of /System/Library/Frameworks/<framework>. A
# function, so that the variables add_darling_library reads do not leak into the rest of the directory.
function(osui_stub framework version)
	set(DYLIB_INSTALL_NAME "/System/Library/Frameworks/${framework}.framework/Versions/${version}/${framework}")
	set(DARLING_LIB_ARCHS ${osui_archs})
	add_darling_library(OpenSwiftUIStub${framework} SHARED "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-stub.c")
	set_target_properties(OpenSwiftUIStub${framework} PROPERTIES LINKER_LANGUAGE C OUTPUT_NAME "openswiftui-stub-${framework}")
endfunction()
set(osui_stub_targets)
# AppKit is Versions/C, as on macOS; the others are Versions/A.
foreach(framework IN ITEMS CoreGraphics CoreText QuartzCore UniformTypeIdentifiers Security DeveloperToolsSupport Metal)
	osui_stub(${framework} A)
	list(APPEND osui_stub_targets OpenSwiftUIStub${framework})
endforeach()
osui_stub(AppKit C)
list(APPEND osui_stub_targets OpenSwiftUIStubAppKit)
# SwiftUI re-exports CoreTransferable, as on macOS: Never.body moved there and applications still bind it to SwiftUI. Not in
# osui_stub_targets, which would load it a second time without re-exporting it.
osui_stub(CoreTransferable A)
set(osui_linked_overlays AppKit CoreFoundation CoreGraphics CoreText Darwin Dispatch Foundation ObjectiveC UniformTypeIdentifiers os)
if (TARGET swiftMetal)
	list(APPEND osui_linked_overlays Metal)
endif()
set(osui_link_libraries ${osui_stub_targets} clang_rt_osx)
set(osui_link_dependencies swiftSymbols swiftCombine ${osui_stub_targets})
# Accessibility is built after this directory, so only the targets depend on it: a changed module does not recompile
# SwiftUI. The define turns on the code that stage/stage-as-swiftui.py guards with it.
if (COMPONENT_gui_stubs AND NOT "fw-Accessibility" IN_LIST DARLING_SKIP_UNITS
		AND EXISTS "${DARLING_TOP_DIRECTORY}/src/frameworks/Accessibility/src/AccessibilityCharts.swift")
	osui_stub(Accessibility A)
	list(APPEND osui_link_libraries OpenSwiftUIStubAccessibility)
	list(APPEND osui_link_dependencies OpenSwiftUIStubAccessibility Accessibility_lipo)
	list(APPEND osui_swiftui_flags -DOPENSWIFTUI_DARLING_ACCESSIBILITY)
endif()
foreach(overlay IN LISTS osui_linked_overlays)
	list(APPEND osui_link_libraries "${CMAKE_CURRENT_BINARY_DIR}/libswift${overlay}.dylib")
	list(APPEND osui_link_dependencies swift${overlay})
endforeach()
list(APPEND osui_link_libraries "${CMAKE_CURRENT_BINARY_DIR}/Symbols.framework/Versions/A/Symbols")
list(APPEND osui_link_libraries
	"$<TARGET_FILE:OpenSwiftUILogging>"
	"$<TARGET_FILE:OpenSwiftUIObservation>"
	"$<TARGET_FILE:AttributeGraph>"
	"$<TARGET_FILE:OpenSwiftUIRenderBox>")
# Combine is loaded when it is there (an application that binds Combine loads it anyway), as the overlays that import it do.
set(osui_combine "${CMAKE_CURRENT_BINARY_DIR}/Combine.framework/Versions/A/Combine")

# The two modules that only re-export an SDK framework have no library: a target stands for them, so that SwiftUI is
# compiled after them.
set(osui_reexport_modules)
foreach(arch IN LISTS osui_archs)
	list(APPEND osui_reexport_modules "${DARLING_SWIFT_MODULE_DIR}/${arch}/OpenCoreGraphicsShims.swiftmodule"
		"${DARLING_SWIFT_MODULE_DIR}/${arch}/OpenQuartzCoreShims.swiftmodule")
endforeach()
add_custom_target(OpenSwiftUIModules DEPENDS ${osui_reexport_modules})
# The Makefile generator copies the rules of the overlay modules that these two import into this target. Without this order,
# make compiles an overlay twice at the same time, and one of the two loses its dependency files.
foreach(overlay IN LISTS osui_overlay_modules ITEMS QuartzCore)
	add_dependencies(OpenSwiftUIModules swift${overlay})
endforeach()
# MODULES names the modules of this build that SwiftUI imports and that have no target named swift<module>: the compile
# of SwiftUI depends on their .swiftmodule files, so a change to OpenAttributeGraph (a patch, a pin) compiles SwiftUI again
# against it. (add_dependencies below only orders the targets: SwiftUI used to be left compiled against a module that the
# library built in the same run no longer matched.) The overlay modules are not named: they are linked by path below and a
# MODULES entry would add their targets to the link.
set(osui_native_observation_module)
if (TARGET swiftObservation)
	set(osui_native_observation_module Observation)
	list(APPEND osui_swiftui_flags -DOPENSWIFTUI_DARLING_OBSERVATION)
endif()
list(APPEND openswiftui_swift_sources "${OPENSWIFTUI_DIR}/darling/SharedStyles.swift")

# The module is compiled once, SwiftUICore's sources first, so its objects come in that order, one for each source.
set(osui_modules Logging OpenObservation AttributeGraph OpenAttributeGraphShims OpenRenderBox OpenRenderBoxShims
	OpenCoreGraphicsShims OpenQuartzCoreShims ${osui_native_observation_module})
add_darling_swift_object(SwiftUI
	OBJECT_PER_SOURCE
	SOURCES ${openswiftuicore_swift_sources} ${openswiftui_swift_sources}
	MODULES ${osui_modules} AppKit CoreTransferable Symbols
	FLAGS ${osui_swiftui_flags} -enable-library-evolution -module-link-name swiftSwiftUI
		-define-availability "SwiftStdlib 5.7:macOS 13.0")
list(SUBLIST SwiftUI_OBJECT 0 ${openswiftuicore_swift_count} osui_core_objects)
list(SUBLIST SwiftUI_OBJECT ${openswiftuicore_swift_count} -1 osui_ui_objects)
# And those of the files of core-link-sources.txt, in every slice.
file(STRINGS "${OPENSWIFTUI_DIR}/core-link-sources.txt" osui_core_link_sources REGEX "^[^#]")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${OPENSWIFTUI_DIR}/core-link-sources.txt")
list(LENGTH openswiftui_swift_sources osui_ui_source_count)
set(osui_moved_objects)
foreach(path IN LISTS osui_core_link_sources)
	list(FIND openswiftui_swift_sources "${OSUI_STAGE}/Sources/OpenSwiftUI/${path}" index)
	if (index EQUAL -1)
		message(FATAL_ERROR "OpenSwiftUI: core-link-sources.txt names ${path}, which is not a source of OpenSwiftUI")
	endif()
	set(object_index ${index})
	list(LENGTH osui_ui_objects object_count)
	while (object_index LESS object_count)
		list(GET osui_ui_objects ${object_index} object)
		list(APPEND osui_moved_objects "${object}")
		math(EXPR object_index "${object_index} + ${osui_ui_source_count}")
	endwhile()
endforeach()
list(REMOVE_ITEM osui_ui_objects ${osui_moved_objects})
list(APPEND osui_core_objects ${osui_moved_objects})
# One module in two libraries: the names it hides that SwiftUI's objects use are made global in copies of SwiftUICore's.
set(osui_exported_dir "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-objects/SwiftUICoreExported")
set(osui_exported_objects)
set(index 0)
foreach(object IN LISTS osui_core_objects)
	list(APPEND osui_exported_objects "${osui_exported_dir}/${index}.o")
	math(EXPR index "${index} + 1")
endforeach()
set(osui_core_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-core-objects.txt")
set(osui_ui_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-ui-objects.txt")
list(JOIN osui_core_objects "\n" lines)
_darling_swift_write_if_different("${osui_core_list}" "${lines}\n")
list(JOIN osui_ui_objects "\n" lines)
_darling_swift_write_if_different("${osui_ui_list}" "${lines}\n")
file(MAKE_DIRECTORY "${osui_exported_dir}")
add_custom_command(
	OUTPUT ${osui_exported_objects}
	COMMAND "${OPENSWIFTUI_PYTHON}" "${OPENSWIFTUI_DIR}/export-for-swiftui.py" "${osui_exported_dir}" "${osui_core_list}" "${osui_ui_list}"
	DEPENDS ${osui_core_objects} ${osui_ui_objects} "${osui_core_list}" "${osui_ui_list}" "${OPENSWIFTUI_DIR}/export-for-swiftui.py"
	COMMENT "Exporting from SwiftUICore the names that SwiftUI uses"
	VERBATIM)
set(osui_core_alias_objects ${osui_exported_objects} ${osui_core_shim_objects} ${OpenAttributeGraphShims_OBJECT})
set(osui_ui_alias_objects ${osui_ui_objects} ${osui_ui_shim_objects})
set(osui_core_alias_objects_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-core-alias-objects.txt")
set(osui_ui_alias_objects_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-ui-alias-objects.txt")
list(JOIN osui_core_alias_objects "\n" lines)
_darling_swift_write_if_different("${osui_core_alias_objects_list}" "${lines}\n")
list(JOIN osui_ui_alias_objects "\n" lines)
_darling_swift_write_if_different("${osui_ui_alias_objects_list}" "${lines}\n")
set(osui_core_alias_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-core-aliases.txt")
set(osui_ui_alias_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-ui-aliases.txt")
add_custom_command(
	OUTPUT "${osui_core_alias_list}" "${osui_ui_alias_list}"
	COMMAND "${OPENSWIFTUI_PYTHON}" "${OPENSWIFTUI_DIR}/filter-alias-list.py"
		"${OPENSWIFTUI_DIR}/aae-aliases.txt"
		"${osui_core_alias_objects_list}" "${osui_ui_alias_objects_list}"
		"${osui_core_alias_list}" "${osui_ui_alias_list}"
	DEPENDS ${osui_core_alias_objects} ${osui_ui_alias_objects}
		"${osui_core_alias_objects_list}" "${osui_ui_alias_objects_list}"
		"${OPENSWIFTUI_DIR}/aae-aliases.txt" "${OPENSWIFTUI_DIR}/filter-alias-list.py"
	COMMENT "Filtering SwiftUI AAE symbol alias lists"
	VERBATIM)
add_custom_target(OpenSwiftUIAliasLists DEPENDS "${osui_core_alias_list}" "${osui_ui_alias_list}")
set(osui_link_flags -Wl,-flat_namespace -Wl,-undefined,suppress -Wl,-ignore_auto_link -Wl,-weak_library,${osui_combine})

add_darling_swift_library(SwiftUICore
	FRAMEWORK
	MODULES ${osui_modules}
	OBJECTS ${osui_exported_objects} ${osui_core_shim_objects} ${OpenAttributeGraphShims_OBJECT}
	LINK_FLAGS ${osui_link_flags} "-Wl,-alias_list,\"${osui_core_alias_list}\""
	LIBRARIES ${osui_link_libraries})
add_darling_swift_library(SwiftUI
	FRAMEWORK
	MODULES ${osui_modules}
	OBJECTS ${osui_ui_objects} ${osui_ui_shim_objects}
	LINK_FLAGS ${osui_link_flags} "-Wl,-alias_list,\"${osui_ui_alias_list}\""
	LIBRARIES ${osui_link_libraries})
set_property(TARGET swiftSwiftUICore APPEND PROPERTY LINK_DEPENDS "${osui_core_alias_list}")
set_property(TARGET swiftSwiftUI APPEND PROPERTY LINK_DEPENDS "${osui_ui_alias_list}")
# swiftCoreTransferable: OpenSwiftUI asks canImport(CoreTransferable), so without the order the exports of SwiftUI depend on
# which of the two is built first.
set(osui_library_dependencies ${osui_link_dependencies} OpenSwiftUIModules OpenSwiftUILogging OpenSwiftUIObservation
	AttributeGraph OpenSwiftUIRenderBox swiftCoreTransferable)
if (TARGET swiftObservation)
	list(APPEND osui_library_dependencies swiftObservation)
endif()
# The objects the lists read are compiled against modules that these targets build. Without this order, make can run one
# compile rule in two targets at the same time, and one of the two loses its dependency files.
add_dependencies(OpenSwiftUIAliasLists ${osui_library_dependencies})
add_dependencies(swiftSwiftUICore OpenSwiftUIAliasLists ${osui_library_dependencies})
add_dependencies(swiftSwiftUI swiftSwiftUICore OpenSwiftUIAliasLists ${osui_library_dependencies})
foreach(library IN ITEMS swiftSwiftUICore swiftSwiftUI)
	reexport(${library} OpenSwiftUIStubCoreTransferable
		"${CMAKE_CURRENT_BINARY_DIR}/libopenswiftui-stub-CoreTransferable.dylib")
endforeach()
reexport(swiftSwiftUI swiftSwiftUICore "${CMAKE_CURRENT_BINARY_DIR}/SwiftUICore.framework/Versions/A/SwiftUICore")
# ld64 looks for a re-exported library by install name when something links SwiftUI (TipKit, _QuickLook_SwiftUI).
target_link_options(swiftSwiftUI INTERFACE
	"LINKER:-dylib_file,/System/Library/Frameworks/SwiftUICore.framework/Versions/A/SwiftUICore:${CMAKE_CURRENT_BINARY_DIR}/SwiftUICore.framework/Versions/A/SwiftUICore"
	"LINKER:-dylib_file,/System/Library/Frameworks/CoreTransferable.framework/Versions/A/CoreTransferable:${CMAKE_CURRENT_BINARY_DIR}/libopenswiftui-stub-CoreTransferable.dylib")

# -undefined suppress lets the link succeed whatever is missing, so the build says what is: every name the framework imports
# has to be defined by some library of this build tree or the Swift runtime, except the names of undefined-allowlist.txt
# (what Darling does not have yet). A new name, or a library that is not built, fails the build here and not in a guest.
# Every slice is checked on its own: a name has to be defined for the slice that imports it.
# check-exports.py: the two frameworks together export what one framework linked from the same objects would, SwiftUICore
# imports nothing from SwiftUI, and the names of required-exports.txt are there.
set(osui_check_commands)
foreach(arch IN LISTS osui_archs)
	foreach(library IN ITEMS swiftSwiftUICore swiftSwiftUI)
		list(APPEND osui_check_commands COMMAND "${OPENSWIFTUI_PYTHON}" "${OPENSWIFTUI_DIR}/check-undefined.py" --arch=${arch}
			"${SWIFT_TOOLCHAIN_USR}/bin/llvm-nm" "${OPENSWIFTUI_DIR}/undefined-allowlist.txt" "$<TARGET_FILE:${library}>"
			"${CMAKE_BINARY_DIR}" "${DARLING_SWIFT_RUNTIME_DIR}")
	endforeach()
endforeach()
set(osui_export_objects ${SwiftUI_OBJECT} ${osui_core_shim_objects} ${osui_ui_shim_objects} ${OpenAttributeGraphShims_OBJECT})
file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-export-objects.txt" CONTENT "$<JOIN:${osui_export_objects},\n>\n")
list(APPEND osui_check_commands COMMAND "${OPENSWIFTUI_PYTHON}" "${OPENSWIFTUI_DIR}/check-exports.py"
	"${SWIFT_TOOLCHAIN_USR}/bin/llvm-nm" "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-export-objects.txt"
	"$<TARGET_FILE:swiftSwiftUICore>" "$<TARGET_FILE:swiftSwiftUI>" "${OPENSWIFTUI_DIR}/required-exports.txt")
add_custom_command(TARGET swiftSwiftUI POST_BUILD
	${osui_check_commands}
	COMMENT "Checking the names SwiftUICore.framework and SwiftUI.framework import and export"
	VERBATIM)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${OPENSWIFTUI_DIR}/check-undefined.py" "${OPENSWIFTUI_DIR}/undefined-allowlist.txt")

# One target for everything a program that binds SwiftUI needs: the framework and the libraries it loads.
add_custom_target(openswiftui DEPENDS swiftSwiftUICore swiftSwiftUI OpenSwiftUILogging OpenSwiftUIObservation AttributeGraph OpenSwiftUIRenderBox)

# The tests (tests.cmake): the flags a program that imports the module needs are written to openswiftui-test-flags.rsp.
include("${OPENSWIFTUI_DIR}/tests.cmake")

# The SwiftUI of /System/iOSSupport: the same framework, plus the parts of SwiftUI's interface on UIKit
# (overlays/SwiftUIUIKit), as part of the module SwiftUI. It is a second binary, not a link to the macOS one: a Mac
# Catalyst process looks up every system path in /System/iOSSupport first, so it could not re-export the other.
if (COMPONENT_gui)
	set(swiftui_uikit_dir "${OPENSWIFTUI_DIR}/../SwiftUIUIKit")
	set(DARLING_SWIFT_STDLIB_MODULES "${DARLING_SWIFT_SOURCE_DIR}/stdlib-modules")
	# A type that the OpenSwiftUI being built declares is not declared again: its symbols would be defined twice.
	set(swiftui_uikit_flags "")
	foreach(source IN LISTS openswiftuicore_swift_sources openswiftui_swift_sources)
		file(STRINGS "${source}" declaration REGEX "^public struct SearchFieldPlacement[^A-Za-z0-9_]")
		if (declaration)
			list(APPEND swiftui_uikit_flags -DOPENSWIFTUI_HAS_SEARCH_FIELD_PLACEMENT)
		endif()
		file(STRINGS "${source}" declaration REGEX "^struct ListRowInsetsTraitKey[^A-Za-z0-9_]")
		if (declaration)
			list(APPEND swiftui_uikit_flags -DOPENSWIFTUI_HAS_LIST_ROW_MODIFIERS)
		endif()
	endforeach()
	add_darling_swift_object(SwiftUIUIKit
		SOURCES "${swiftui_uikit_dir}/UIViewRepresentable.swift"
			"${swiftui_uikit_dir}/UIViewControllerRepresentable.swift"
			"${swiftui_uikit_dir}/Compatibility.swift"
		MODULES SwiftUI Foundation
		MODULE_SUBDIR iOSSupport
		FLAGS -module-abi-name SwiftUI -enable-library-evolution ${osui_swiftui_test_flags} ${swiftui_uikit_flags}
			-F "${DARLING_SWIFT_SDK}/System/iOSSupport/System/Library/Frameworks"
			-define-availability "SwiftStdlib 5.7:macOS 13.0")

	osui_stub(UIKit A)
	set(osui_ui_ios_alias_objects ${osui_ui_alias_objects} ${SwiftUIUIKit_OBJECT})
	set(osui_ui_ios_alias_objects_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-ui-ios-alias-objects.txt")
	list(JOIN osui_ui_ios_alias_objects "\n" lines)
	_darling_swift_write_if_different("${osui_ui_ios_alias_objects_list}" "${lines}\n")
	set(osui_core_ios_alias_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-core-ios-aliases.txt")
	set(osui_ui_ios_alias_list "${CMAKE_CURRENT_BINARY_DIR}/openswiftui-ui-ios-aliases.txt")
	add_custom_command(
		OUTPUT "${osui_core_ios_alias_list}" "${osui_ui_ios_alias_list}"
		COMMAND "${OPENSWIFTUI_PYTHON}" "${OPENSWIFTUI_DIR}/filter-alias-list.py"
			"${OPENSWIFTUI_DIR}/aae-aliases.txt"
			"${osui_core_alias_objects_list}" "${osui_ui_ios_alias_objects_list}"
			"${osui_core_ios_alias_list}" "${osui_ui_ios_alias_list}"
		DEPENDS ${osui_core_alias_objects} ${osui_ui_ios_alias_objects}
			"${osui_core_alias_objects_list}" "${osui_ui_ios_alias_objects_list}"
			"${OPENSWIFTUI_DIR}/aae-aliases.txt" "${OPENSWIFTUI_DIR}/filter-alias-list.py"
		COMMENT "Filtering SwiftUI iOSSupport AAE symbol alias lists"
		VERBATIM)
	add_custom_target(OpenSwiftUIiOSAliasLists DEPENDS "${osui_ui_ios_alias_list}")
	add_dependencies(OpenSwiftUIiOSAliasLists swiftSwiftUI)
	get_target_property(swiftui_objects swiftSwiftUI SOURCES)
	get_target_property(swiftui_link_flags swiftSwiftUI LINK_FLAGS)
	get_target_property(swiftui_libraries swiftSwiftUI LINK_LIBRARIES)
	set_source_files_properties(${swiftui_objects} ${SwiftUIUIKit_OBJECT} PROPERTIES EXTERNAL_OBJECT TRUE GENERATED TRUE)
	set(swiftui_ios_root "/System/iOSSupport/System/Library/Frameworks/SwiftUI.framework")
	set(DYLIB_INSTALL_NAME "${swiftui_ios_root}/Versions/A/SwiftUI")
	set(DARLING_LIB_ARCHS ${osui_archs})
	add_darling_library(swiftSwiftUI_iOSSupport SHARED ${swiftui_objects} ${SwiftUIUIKit_OBJECT})
	# The macOS framework's link flags, which name its install name: this binary has its own. They already
	# re-export SwiftUICore and CoreTransferable.
	string(REPLACE "-dylib_install_name,/System/Library/" "-dylib_install_name,/System/iOSSupport/System/Library/"
		swiftui_link_flags "${swiftui_link_flags}")
	string(REPLACE "${osui_ui_alias_list}" "${osui_ui_ios_alias_list}"
		swiftui_link_flags "${swiftui_link_flags}")
	set_target_properties(swiftSwiftUI_iOSSupport PROPERTIES
		LINKER_LANGUAGE C OUTPUT_NAME "SwiftUI" PREFIX "" SUFFIX ""
		LINK_FLAGS "${swiftui_link_flags}"
		LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/iOSSupport")
	target_link_libraries(swiftSwiftUI_iOSSupport ${swiftui_libraries} OpenSwiftUIStubUIKit)
	set_property(TARGET swiftSwiftUI_iOSSupport APPEND PROPERTY LINK_DEPENDS "${osui_ui_ios_alias_list}")
	add_dependencies(swiftSwiftUI_iOSSupport swiftSwiftUI swiftSwiftUICore OpenSwiftUIiOSAliasLists ${osui_link_dependencies} OpenSwiftUIStubUIKit)
	add_dependencies(openswiftui swiftSwiftUI_iOSSupport)
	# As for swiftSwiftUI: what links this framework has to find the libraries that it re-exports.
	get_target_property(swiftui_interface_options swiftSwiftUI INTERFACE_LINK_OPTIONS)
	target_link_options(swiftSwiftUI_iOSSupport INTERFACE ${swiftui_interface_options})
	# An earlier install may have put a link to the macOS framework here.
	install(CODE "
		set(_ios_framework \"\$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}/libexec/darling${swiftui_ios_root}\")
		if (IS_SYMLINK \"\${_ios_framework}\")
			file(REMOVE \"\${_ios_framework}\")
		endif()
	")
	install(TARGETS swiftSwiftUI_iOSSupport DESTINATION "libexec/darling${swiftui_ios_root}/Versions/A")
	InstallSymlink(A "${CMAKE_INSTALL_PREFIX}/libexec/darling${swiftui_ios_root}/Versions/Current")
	InstallSymlink("Versions/Current/SwiftUI" "${CMAKE_INSTALL_PREFIX}/libexec/darling${swiftui_ios_root}/SwiftUI")
endif()

# The macOS SDK exposes Quick Look's SwiftUI modifiers through this separate framework.
set(quicklook_ui_include "${DARLING_TOP_DIRECTORY}/src/frameworks/Quartz/QuickLookUI/include")
set(quicklook_ui_header "${quicklook_ui_include}/QuickLookUI/QuickLookUI.h")
set(quicklook_ui_modulemap "${CMAKE_CURRENT_BINARY_DIR}/QuickLookUI.modulemap")
configure_file("${CMAKE_CURRENT_SOURCE_DIR}/overlays/QuickLookSwiftUI/QuickLookUI.modulemap.in"
    "${quicklook_ui_modulemap}" @ONLY)
# With libswiftQuickLookUI, "import QuickLookUI" finds its module and links it, so it has to be built first.
set(quicklook_ui_overlay)
if (TARGET swiftQuickLookUI)
    set(quicklook_ui_overlay QuickLookUI)
endif()
add_darling_swift_library(_QuickLook_SwiftUI
    FRAMEWORK
    SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/overlays/QuickLookSwiftUI/Preview.swift"
    MODULES ${quicklook_ui_overlay} SwiftUI AppKit Foundation Combine
    FLAGS ${osui_swiftui_test_flags} -Xcc "-fmodule-map-file=${quicklook_ui_modulemap}" -Xcc "-I${quicklook_ui_include}"
    LIBRARIES QuickLookUI AppKit Foundation)
add_dependencies(openswiftui swift_QuickLook_SwiftUI)

# The translationTask modifier of _Translation_SwiftUI. The Translation module is built by darling
# (src/frameworks/Translation), after this directory, so it is a dependency of the target and not of MODULES.
if (COMPONENT_gui)
    add_darling_swift_library(_Translation_SwiftUI
        FRAMEWORK
        SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/overlays/TranslationSwiftUI/TranslationTask.swift"
        MODULES SwiftUI Foundation
        FLAGS ${osui_swiftui_test_flags}
        LINK_FLAGS "\"-Wl,-L,${CMAKE_BINARY_DIR}/src/external/swift\""
        LIBRARIES swiftTranslation)
    add_dependencies(swift_Translation_SwiftUI swiftTranslation)
    add_dependencies(openswiftui swift_Translation_SwiftUI)
    set(translation_ui "System/Library/Frameworks/_Translation_SwiftUI.framework")
    InstallSymlink("../../../../../${translation_ui}"
        "${CMAKE_INSTALL_PREFIX}/libexec/darling/System/iOSSupport/System/Library/Frameworks/_Translation_SwiftUI.framework")
endif()

set(TIPKIT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/overlays/TipKit")
set(TIPKIT_SHARED_SOURCES Tips.swift Store.swift Events.swift EventPredicate.swift DonationTimeRange.swift Options.swift
    Parameters.swift TipGroup.swift TipTracking.swift TipContent.swift TipShape.swift TipModifiers.swift TipView.swift
    TipViewStyle.swift PopoverTip.swift)
set(tipkit_sources)
foreach(source IN LISTS TIPKIT_SHARED_SOURCES ITEMS TipNSView.swift TipNSPopover.swift)
    list(APPEND tipkit_sources "${TIPKIT_DIR}/${source}")
endforeach()
add_darling_swift_library(TipKit
    FRAMEWORK
    SOURCES ${tipkit_sources}
    MODULES SwiftUI AppKit Foundation Combine
    FLAGS ${osui_swiftui_test_flags}
    LIBRARIES AppKit Foundation)
add_dependencies(openswiftui swiftTipKit)
if (COMPONENT_gui)
    add_subdirectory("${TIPKIT_DIR}/iOSSupport" TipKit-iOSSupport)
endif()

include("${OPENSWIFTUI_DIR}/../Charts/charts.cmake")
