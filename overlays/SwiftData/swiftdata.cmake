# SPDX-License-Identifier: Apache-2.0

# SwiftData.framework (README.md), written for Darling from the SDK's module interface and .tbd. Included from the parent
# CMakeLists.txt, so ${OVERLAYS} and ${overlay_shims} are set.
set(swiftdata_dir "${CMAKE_CURRENT_LIST_DIR}")
add_darling_swift_library(SwiftData
	FRAMEWORK
	SOURCES "${swiftdata_dir}/SwiftDataError.swift" "${swiftdata_dir}/PersistentIdentifier.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Foundation)
