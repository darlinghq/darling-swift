# SPDX-License-Identifier: Apache-2.0

# libswiftSpatial: the Spatial module (Angle2D, Point3D, Rotation3D, transforms, poses...). The types are C structs of
# the Spatial framework headers, which the SDK does not ship, so shims/ declares them in a clang module of the same name
# that the Swift module re-exports. unexported.txt lists the members the SDK's headers provide as C inline functions
# (swift_name'd), which the Swift overlay needs as Swift declarations but which the real dylib does not export.
file(GLOB spatial_sources CONFIGURE_DEPENDS "${CMAKE_CURRENT_LIST_DIR}/*.swift")
add_darling_swift_library(Spatial
	SOURCES ${spatial_sources}
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin simd
	FLAGS ${overlay_shims}
		-Xcc -fmodule-map-file=${CMAKE_CURRENT_LIST_DIR}/shims/module.modulemap
	LINK_FLAGS -Wl,-unexported_symbols_list,${CMAKE_CURRENT_LIST_DIR}/unexported.txt
		-Wl,-needed-lswiftsimd
	LIBRARIES Foundation simd)
set_property(TARGET swiftSpatial APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_LIST_DIR}/unexported.txt")
