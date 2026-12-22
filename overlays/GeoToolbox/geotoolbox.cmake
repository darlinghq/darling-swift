# SPDX-License-Identifier: Apache-2.0

# GeoToolbox.framework: PlaceDescriptor (overlays/GeoToolbox/README.md). Included from the parent CMakeLists.txt,
# so ${OVERLAYS} and ${overlay_shims} are set.
# Off by default: exported names of the macOS library are still missing (README.md).
option(DARLING_BUILD_SWIFT_GEOTOOLBOX "Build GeoToolbox.framework (incomplete: exported names are missing)" OFF)
if (DARLING_BUILD_SWIFT_GEOTOOLBOX)
	add_darling_swift_library(GeoToolbox
		FRAMEWORK
		SOURCES "${CMAKE_CURRENT_LIST_DIR}/PlaceDescriptor.swift"
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES CoreLocation Foundation)
endif()
