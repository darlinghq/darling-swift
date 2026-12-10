# Copyright (C) 2026 Lubos Dolezel

if (NOT BUILD_TARGET_64BIT)
	return()
endif()

set(SWIFT_SYSTEM_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-system" CACHE PATH
	"Checkout of apple/swift-system 1.4.0 (src/external/swift-system)")
set(system_source_dir "${SWIFT_SYSTEM_SOURCE_DIR}/Sources/System")
set(mach_port_source "${system_source_dir}/MachPort.swift")
if (NOT EXISTS "${mach_port_source}")
	message(FATAL_ERROR "${SWIFT_SYSTEM_SOURCE_DIR} is not a swift-system checkout. "
		"Initialize src/external/swift-system or set SWIFT_SYSTEM_SOURCE_DIR.")
endif()

find_program(PATCH_PROGRAM patch)
if (NOT PATCH_PROGRAM)
	message(FATAL_ERROR "patch is needed to build the Swift System overlay")
endif()

file(GLOB_RECURSE system_sources CONFIGURE_DEPENDS "${system_source_dir}/*.swift")
list(REMOVE_ITEM system_sources "${mach_port_source}")

# Darling's Darwin umbrella includes the Mach headers directly.
set(mach_port_patch "${CMAKE_CURRENT_LIST_DIR}/darwin-mach-import.patch")
set(mach_port_adapted "${CMAKE_CURRENT_BINARY_DIR}/System-MachPort.swift")
add_custom_command(
	OUTPUT "${mach_port_adapted}"
	COMMAND "${PATCH_PROGRAM}" -s -o "${mach_port_adapted}" -i "${mach_port_patch}" "${mach_port_source}"
	DEPENDS "${mach_port_source}" "${mach_port_patch}"
	COMMENT "Adapting the Mach import for Swift System"
	VERBATIM
)

add_darling_swift_library(System
	SOURCES ${system_sources} "${mach_port_adapted}"
	MODULES Darwin
	FLAGS ${overlay_shims} -D SYSTEM_PACKAGE_DARWIN)

install(FILES "${SWIFT_SYSTEM_SOURCE_DIR}/LICENSE.txt" DESTINATION share/licenses/darling-swift-system)
