# Copyright (C) 2026 Lubos Dolezel
#
# CollectionsInternal.framework (private): apple/swift-collections (Apache-2.0 with Runtime Library Exception) at the
# release of the src/external/swift-collections submodule, compiled as one module (COLLECTIONS_SINGLE_MODULE, the
# package's own switch for that) under the module name CollectionsInternal. Included from the parent CMakeLists.txt
# when the Swift toolchain was found; PROVENANCE.md says what is compiled.
#
# The sources are compiled from the checkout, unchanged. libswiftFoundation.dylib links its own copies of the
# swift-collections modules RopeModule and InternalCollectionsUtilities (overlays/Collections) with their symbols
# hidden. In this framework those modules are part of CollectionsInternal, so their names are mangled with that module
# name and do not meet the hidden ones.

set(SWIFT_COLLECTIONS_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-collections" CACHE PATH
	"Checkout of apple/swift-collections (provisional pin 1.3.0, see overlays/CollectionsInternal/PROVENANCE.md)")
if (NOT EXISTS "${SWIFT_COLLECTIONS_SOURCE_DIR}/Package.swift")
	message(FATAL_ERROR "SWIFT_COLLECTIONS_SOURCE_DIR (${SWIFT_COLLECTIONS_SOURCE_DIR}) is not a checkout: "
		"fetch the submodules (git submodule update --init) or point it at one")
endif()

# The module directories of the package that make up the single module: every module of Package.swift but the
# Collections umbrella (which re-exports the others) and SortedCollections (not part of the original library).
set(SWIFT_COLLECTIONS_MODULES
	InternalCollectionsUtilities BasicContainers BitCollections ContainersPreview DequeModule HashTreeCollections
	HeapModule OrderedCollections RopeModule TrailingElementsModule)
set(COLLECTIONS_INTERNAL_SOURCES)
foreach(module IN LISTS SWIFT_COLLECTIONS_MODULES)
	set(module_dir "${SWIFT_COLLECTIONS_SOURCE_DIR}/Sources/${module}")
	if (NOT IS_DIRECTORY "${module_dir}")
		message(FATAL_ERROR "${module_dir} is not in SWIFT_COLLECTIONS_SOURCE_DIR (${SWIFT_COLLECTIONS_SOURCE_DIR}): "
			"it is not the release that overlays/CollectionsInternal/collectionsinternal.cmake was made for (1.3.0)")
	endif()
	file(GLOB_RECURSE module_sources CONFIGURE_DEPENDS "${module_dir}/*.swift")
	if (NOT module_sources)
		message(FATAL_ERROR "${module_dir} has no Swift sources")
	endif()
	list(APPEND COLLECTIONS_INTERNAL_SOURCES ${module_sources})
endforeach()

# The availability macros of Package.swift (the `SwiftStdlib x.y` names its sources use), by the macOS release.
set(collections_availability)
foreach(entry IN ITEMS "5.0:10.14.4" "5.1:10.15" "5.6:12.3" "5.8:13.3" "5.9:14.0" "5.10:14.4" "6.0:15.0" "6.1:15.4" "6.2:26.0")
	string(REPLACE ":" ";" parts "${entry}")
	list(GET parts 0 swift_release)
	list(GET parts 1 macos_release)
	list(APPEND collections_availability -define-availability "SwiftStdlib ${swift_release}:macOS ${macos_release}")
endforeach()

# The settings of Package.swift: the package name (the library declares `package` API), the single-module switch and its
# experimental and upcoming features. Its traits are all off by default and stay off.
# Without library evolution, as for AtomicsInternal: the original library exports no dispatch thunks.
add_darling_swift_library(CollectionsInternal
	PRIVATE_FRAMEWORK
	NO_LIBRARY_EVOLUTION
	SOURCES ${COLLECTIONS_INTERNAL_SOURCES}
	FLAGS ${overlay_shims}
		-package-name swift-collections -DCOLLECTIONS_SINGLE_MODULE
		-enable-upcoming-feature MemberImportVisibility
		-enable-experimental-feature BuiltinModule -enable-experimental-feature Lifetimes
		-enable-experimental-feature InoutLifetimeDependence -enable-experimental-feature SuppressedAssociatedTypes
		${collections_availability})

install(FILES "${SWIFT_COLLECTIONS_SOURCE_DIR}/LICENSE.txt" DESTINATION share/licenses/darling-swift-collections)
