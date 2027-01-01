# SPDX-License-Identifier: Apache-2.0

# TabularData.framework: DataFrame, Column, CSV and JSON reading and writing, grouping, joins and summaries, written for
# Darling from the public API (overlays/TabularData/README.md). Builds as the module TabularData with library evolution.
file(GLOB tabulardata_sources CONFIGURE_DEPENDS "${CMAKE_CURRENT_LIST_DIR}/*.swift")
add_darling_swift_library(TabularData
	FRAMEWORK
	SOURCES ${tabulardata_sources}
	MODULES Combine Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Foundation)
