# SPDX-License-Identifier: Apache-2.0

# CoreTransferable.framework: Transferable and its representations (overlays/CoreTransferable/README.md). Included from
# the parent CMakeLists.txt, so ${OVERLAYS} and ${overlay_shims} are set. Combine and UniformTypeIdentifiers are the
# overlays built from this tree.
file(GLOB coretransferable_sources CONFIGURE_DEPENDS "${CMAKE_CURRENT_LIST_DIR}/*.swift")
add_darling_swift_library(CoreTransferable
	FRAMEWORK
	SOURCES ${coretransferable_sources}
	NATIVE_SOURCES "${CMAKE_CURRENT_LIST_DIR}/version.c"
	MODULES Combine UniformTypeIdentifiers Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Foundation UniformTypeIdentifiers)
