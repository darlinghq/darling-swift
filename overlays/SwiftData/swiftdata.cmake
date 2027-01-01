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
	"${swiftdata_dir}/ModelContextState.swift"
	"${swiftdata_dir}/ModelContextRules.swift"
	"${swiftdata_dir}/ModelContextSave.swift"
	"${swiftdata_dir}/ModelContainer.swift"
	"${swiftdata_dir}/DataStore.swift"
	"${swiftdata_dir}/DataStoreTypes.swift"
	"${swiftdata_dir}/StoredSchema.swift"
	"${swiftdata_dir}/StoredValue.swift"
	"${swiftdata_dir}/ModelBackingData.swift"
	"${swiftdata_dir}/ApplyingKeyPath.swift"
	"${swiftdata_dir}/DefaultSnapshot.swift"
	"${swiftdata_dir}/SnapshotTable.swift"
	"${swiftdata_dir}/StoreFile.swift"
	"${swiftdata_dir}/DefaultStore.swift"
	"${swiftdata_dir}/DefaultStoreFetch.swift")
if (TARGET swiftObservation)
	add_darling_swift_library(SwiftData
		FRAMEWORK
		SOURCES ${swiftdata_sources}
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin Observation
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)
endif()

# Tests that need internals (overlays/tests/swiftdata_store.swift) use build-testing.sh: a -enable-testing build of the same
# sources into its own module directory, never installed. add_darling_swift_library cannot make it: it would put a second
# SwiftData module in the shipping module directory.
