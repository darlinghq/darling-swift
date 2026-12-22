# SPDX-License-Identifier: Apache-2.0

# SwiftData.framework (README.md), written for Darling from the SDK's module interface and .tbd. Included from the parent
# CMakeLists.txt, so ${OVERLAYS} and ${overlay_shims} are set.
set(swiftdata_dir "${CMAKE_CURRENT_LIST_DIR}")
set(swiftdata_sources "${swiftdata_dir}/SwiftDataError.swift"
	"${swiftdata_dir}/PersistentIdentifier.swift"
	"${swiftdata_dir}/Model.swift"
	"${swiftdata_dir}/Schema.swift"
	"${swiftdata_dir}/SchemaEntity.swift"
	"${swiftdata_dir}/SchemaProperty.swift"
	"${swiftdata_dir}/SchemaRelationship.swift"
	"${swiftdata_dir}/SchemaConstraints.swift"
	"${swiftdata_dir}/ModelConfiguration.swift"
	"${swiftdata_dir}/FetchDescriptor.swift"
	"${swiftdata_dir}/FetchResultsCollection.swift"
	"${swiftdata_dir}/Migration.swift"
	"${swiftdata_dir}/ModelContext.swift"
	"${swiftdata_dir}/ModelContainer.swift"
	"${swiftdata_dir}/DataStore.swift"
	"${swiftdata_dir}/DataStoreTypes.swift"
	"${swiftdata_dir}/StoredSchema.swift")
if (TARGET swiftObservation)
	add_darling_swift_library(SwiftData
		FRAMEWORK
		SOURCES ${swiftdata_sources}
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin Observation
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)
endif()

# A test-only build of the same sources with -enable-testing, so the tests can `@testable import SwiftData` (internals stay
# internal in the shipping build under library evolution). Not installed, off by default; the tests that need it are
# overlays/tests/swiftdata_store.swift and later. It must keep the module name SwiftData.
option(SWIFTDATA_TESTING_BUILD "Also build SwiftData with -enable-testing for the @testable tests" OFF)
if (SWIFTDATA_TESTING_BUILD AND TARGET swiftObservation)
	add_darling_swift_library(SwiftDataTesting
		FRAMEWORK
		SOURCES ${swiftdata_sources}
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin Observation
		FLAGS ${overlay_shims} -module-name SwiftData -enable-testing
		LIBRARIES Foundation)
endif()
