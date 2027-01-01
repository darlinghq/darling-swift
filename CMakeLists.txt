project(swift)

include(darling_lib)

set(DARLING_LIB_64BIT_ONLY TRUE)

# The Swift overlays that are built from source need the Swift toolchain (see cmake/swift_toolchain.cmake in the
# main repository); without one they are skipped.
set(DARLING_SWIFT_STDLIB_MODULES "${CMAKE_CURRENT_SOURCE_DIR}/stdlib-modules")
set(DARLING_SWIFT_RUNTIME_DIR "${CMAKE_CURRENT_SOURCE_DIR}")

# SwiftUI.framework, built from OpenSwiftUI as the module SwiftUI, with the libraries it binds at run time (included below,
# with the other overlays; overlays/OpenSwiftUI/README.md). AUTO, the default, builds it when the Swift toolchain was found,
# there is a 64-bit slice (arm64, x86_64 or both) and the OpenSwiftUI submodules of src/external are checked out
# (nothing is ever downloaded), and otherwise says why it does not; ON stops the configuration when it cannot be built; OFF
# leaves the configuration as it is without it. Same convention as DARLING_CRYPTOKIT.
set(DARLING_BUILD_OPENSWIFTUI AUTO CACHE STRING "Build SwiftUI.framework from OpenSwiftUI: AUTO, ON or OFF (the sources are the submodules in src/external)")
set_property(CACHE DARLING_BUILD_OPENSWIFTUI PROPERTY STRINGS AUTO ON OFF)
if (NOT DARLING_BUILD_OPENSWIFTUI MATCHES "^(AUTO|ON|OFF)$")
	message(FATAL_ERROR "DARLING_BUILD_OPENSWIFTUI must be AUTO, ON or OFF, not '${DARLING_BUILD_OPENSWIFTUI}'")
endif()
set(DARLING_OPENSWIFTUI_ENABLED FALSE)
if (DARLING_BUILD_OPENSWIFTUI STREQUAL "AUTO")
	if (NOT SWIFT_TOOLCHAIN_FOUND)
		message(STATUS "SwiftUI.framework is not built: no Swift toolchain (DARLING_BUILD_OPENSWIFTUI=AUTO)")
	elseif (NOT DARLING_ARCHS_64BIT)
		message(STATUS "SwiftUI.framework is not built: it needs a 64-bit slice (DARLING_BUILD_OPENSWIFTUI=AUTO)")
	else()
		set(DARLING_OPENSWIFTUI_ENABLED TRUE)
	endif()
elseif (DARLING_BUILD_OPENSWIFTUI STREQUAL "ON")
	if (NOT SWIFT_TOOLCHAIN_FOUND)
		message(FATAL_ERROR "DARLING_BUILD_OPENSWIFTUI=ON needs the Swift toolchain that builds the overlays (SWIFT_TOOLCHAIN)")
	elseif (NOT DARLING_ARCHS_64BIT)
		message(FATAL_ERROR "DARLING_BUILD_OPENSWIFTUI=ON needs a 64-bit slice (DARLING_ARCHS_64BIT is empty)")
	endif()
	set(DARLING_OPENSWIFTUI_ENABLED TRUE)
endif()

if (SWIFT_TOOLCHAIN_FOUND)
	include(swift-demangle.cmake)

	set(OVERLAYS "${CMAKE_CURRENT_SOURCE_DIR}/overlays")
	set(overlay_shims -Xcc -fmodule-map-file=${OVERLAYS}/shims/overlay-shims.modulemap)

	# As on macOS, the Darwin overlay is spread over libswiftDarwin.dylib and libswift_DarwinFoundation1/2/3.dylib:
	# the split libraries define their symbols and libswiftDarwin re-exports them, so an image bound to either one
	# resolves whichever mix of this tree's and the dyld shared cache's copies is loaded. The module stays one
	# (Darwin), compiled one object per file; the objects of the split files go to the split libraries.
	set(DARWIN_SPLIT_1 Errno POSIXError tgmath)
	set(DARWIN_SPLIT_2 Stdio Time)
	set(DARWIN_SPLIT_3 Signal)
	set(DARWIN_KEEP Darwin MachError Platform TiocConstants)
	set(DARWIN_SOURCES)
	foreach(name IN LISTS DARWIN_KEEP DARWIN_SPLIT_1 DARWIN_SPLIT_2 DARWIN_SPLIT_3)
		list(APPEND DARWIN_SOURCES "${OVERLAYS}/Darwin/${name}.swift")
	endforeach()
	file(GLOB darwin_on_disk "${OVERLAYS}/Darwin/*.swift")
	set(darwin_listed ${DARWIN_SOURCES})
	list(SORT darwin_on_disk)
	list(SORT darwin_listed)
	if (NOT darwin_on_disk STREQUAL darwin_listed)
		message(FATAL_ERROR "overlays/Darwin/*.swift differs from DARWIN_KEEP and DARWIN_SPLIT_n: place every file in a library")
	endif()
	# One object per source needs the batch (non-whole-module) compile, whatever the global setting.
	set(DARLING_SWIFT_WMO OFF)
	set(DARLING_SWIFT_PARALLEL_MIN_SOURCES 1)
	if (DARLING_SWIFT_JOBS LESS 2)
		set(DARLING_SWIFT_JOBS 2)
	endif()
	add_darling_swift_library(Darwin
		SOURCES ${DARWIN_SOURCES}
		FLAGS ${overlay_shims})
	unset(DARLING_SWIFT_WMO)
	unset(DARLING_SWIFT_PARALLEL_MIN_SOURCES)
	unset(DARLING_SWIFT_JOBS)

	include(overlays/System/system.cmake)
	include(overlays/Observation/observation.cmake)

	add_darling_swift_library(ObjectiveC
		SOURCES "${OVERLAYS}/ObjectiveC/ObjectiveC.swift"
		MODULES Darwin
		FLAGS ${overlay_shims} -disable-objc-attr-requires-foundation-module)

	# Combine.framework, built from OpenCombine. The Dispatch and Foundation overlays import it (DispatchQueue's and the
	# Foundation schedulers and publishers), as on macOS, and link it weakly.
	include(overlays/Combine/combine.cmake)

	# OS_OBJECT_SWIFT3 makes the dispatch headers declare the OS_dispatch_source_* protocols, as when Swift imports them.
	file(GLOB DISPATCH_SOURCES "${OVERLAYS}/Dispatch/*.swift")
	# libdispatch 1542's headers give the queue subclasses their Swift names and hide the workloop setters from Swift;
	# the overlay supplies both under older headers (Darling+NewerSDK.swift).
	set(dispatch_workloop_h "${DARLING_SWIFT_SDK}/usr/include/dispatch/workloop.h")
	set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${dispatch_workloop_h}")
	file(STRINGS "${dispatch_workloop_h}" dispatch_swift_names REGEX "DispatchWorkloop")
	set(dispatch_flags ${overlay_shims})
	if (dispatch_swift_names)
		list(APPEND dispatch_flags -DDARLING_DISPATCH_SWIFT_NAMES)
	endif()
	add_darling_swift_library(Dispatch
		SOURCES ${DISPATCH_SOURCES}
		MODULES ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${dispatch_flags}
		NATIVE_SOURCES "${OVERLAYS}/Dispatch/Dispatch.mm"
		NATIVE_FLAGS -std=c++17 -fobjc-arc -DOS_OBJECT_SWIFT3=1 -I${OVERLAYS}/Dispatch/include)

	# The CoreFoundation clang module imports Dispatch's, so the compiler loads the Dispatch overlay wherever its
	# module is built by then and the object autolinks libswiftDispatch: declared, so a parallel clean build compiles
	# and links it after Dispatch every time (as Apple's libswiftCoreFoundation links libswiftDispatch).
	file(GLOB COREFOUNDATION_SOURCES "${OVERLAYS}/CoreFoundation/*.swift")
	add_darling_swift_library(CoreFoundation
		SOURCES ${COREFOUNDATION_SOURCES}
		MODULES Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES CoreFoundation)

	add_darling_swift_library(XPC
		SOURCES "${OVERLAYS}/XPC/XPC.swift"
		MODULES Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims} -Xcc -fmodule-map-file=${OVERLAYS}/XPC/shims/module.modulemap)

	# Its objects autolink libswiftXPC (the os clang module imports XPC): declared, so a parallel clean
	# build links it after XPC.
	add_darling_swift_library(os
		SOURCES "${OVERLAYS}/os/os.swift" "${OVERLAYS}/os/OSLogIntegerFormatting.swift"
		MODULES XPC Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims} -Xcc -fmodule-map-file=${OVERLAYS}/os/shims/module.modulemap)

	# CGFloat and the CoreGraphics Swift API. The module re-exports libswiftCoreFoundation, which defines CGFloat
	# as the SDK's CoreGraphics does, so binaries that look it up through libswiftCoreGraphics still find it.
	file(GLOB COREGRAPHICS_SOURCES "${OVERLAYS}/CoreGraphics/*.swift")
	# Its objects autolink libswiftXPC (the CoreGraphics clang module imports XPC): declared, so a parallel clean
	# build links it after XPC.
	add_darling_swift_library(CoreGraphics
		SOURCES ${COREGRAPHICS_SOURCES}
		MODULES XPC CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES CoreGraphics)
	reexport(swiftCoreGraphics swiftCoreFoundation "${CMAKE_CURRENT_BINARY_DIR}/libswiftCoreFoundation.dylib")

	# Foundation. AttributedString keeps its text in swift-collections' BigString, so two of that project's modules
	# (overlays/Collections) are compiled without library evolution and linked into libswiftFoundation.dylib, which
	# keeps their symbols out of its export table.
	file(GLOB_RECURSE ROPE_SOURCES "${OVERLAYS}/Collections/RopeModule/*.swift")
	file(GLOB_RECURSE COLLECTIONS_UTILITIES_SOURCES "${OVERLAYS}/Collections/InternalCollectionsUtilities/*.swift")
	add_darling_swift_object(InternalCollectionsUtilities SOURCES ${COLLECTIONS_UTILITIES_SOURCES})
	add_darling_swift_object(_RopeModule SOURCES ${ROPE_SOURCES} MODULES InternalCollectionsUtilities)
	_darling_swift_write_if_different("${CMAKE_CURRENT_BINARY_DIR}/foundation-unexported.txt"
		"_$s*11_RopeModule*\n_$s*28InternalCollectionsUtilities*\n")
	# The rest of Foundation's Swift API (AttributedString, the format styles and parse strategies) is
	# apple/swift-foundation at the tag in swift-foundation-sources.cmake. Its files are compiled from a checkout of
	# that repository, next to the overlay's own sources in overlays/Foundation, which carry the files that had to
	# change and the Darling-specific ones (DARLING-CHANGES.md). The Markdown parser is swift-cmark, compiled into the
	# overlay with hidden visibility so that none of its symbols is exported.
	set(SWIFT_FOUNDATION_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-foundation" CACHE PATH
		"Checkout of apple/swift-foundation at the tag swift-6.3.3-RELEASE")
	set(SWIFT_CMARK_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-cmark" CACHE PATH
		"Checkout of swiftlang/swift-cmark at the tag swift-6.3.3-RELEASE")
	foreach(checkout SWIFT_FOUNDATION_SOURCE_DIR SWIFT_CMARK_SOURCE_DIR)
		if (NOT EXISTS "${${checkout}}/Package.swift")
			message(FATAL_ERROR "${checkout} (${${checkout}}) is not a checkout: fetch the submodules "
				"(git submodule update --init) or point ${checkout} at one")
		endif()
	endforeach()
	include(overlays/swift-foundation-sources.cmake)
	set(FOUNDATION_UPSTREAM_SOURCES)
	foreach(file IN LISTS SWIFT_FOUNDATION_ESSENTIALS_FILES SWIFT_FOUNDATION_INTERNATIONALIZATION_FILES)
		list(APPEND FOUNDATION_UPSTREAM_SOURCES "${SWIFT_FOUNDATION_SOURCE_DIR}/Sources/${file}")
	endforeach()
	# The files that need FOUNDATION_FRAMEWORK: the copies differ from upstream in that condition and in the edits below.
	foreach(file IN LISTS SWIFT_FOUNDATION_FRAMEWORK_FILES)
		set(upstream "${SWIFT_FOUNDATION_SOURCE_DIR}/Sources/${file}")
		set(copy "${CMAKE_CURRENT_BINARY_DIR}/foundation-framework/${file}")
		set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${upstream}")
		file(READ "${upstream}" text)
		string(REPLACE "#if FOUNDATION_FRAMEWORK" "#if true" text "${text}")
		string(REPLACE "#if !FOUNDATION_FRAMEWORK" "#if false" text "${text}")
		if (file MATCHES "/NotificationCenter/")
			# The Apple-internal modules these import carry no API the overlay uses (NSNotificationCenter is Darling's).
			string(REGEX REPLACE "internal import (_ForSwiftFoundation|Foundation_Private[A-Za-z.]*)\n" "" text "${text}")
		endif()
		if (file MATCHES "/AttributedStringCodable\\.swift$")
			# The rope comes from the overlay's own module, not from the one inside Apple's framework.
			string(REPLACE "@_spi(Unstable) internal import CollectionsInternal" "internal import _RopeModule" text "${text}")
		endif()
		if (file MATCHES "/NSPredicateConversion\\.swift$")
			# The file imports Apple-private modules; a shim header declares the Darling methods it calls (DARLING-CHANGES.md).
			string(REPLACE "#if canImport(Foundation_Private.NSExpression)" "#if true" text "${text}")
			string(REPLACE "internal import Foundation_Private.NSExpression" "internal import _SwiftFoundationOverlayShims" text "${text}")
			string(REPLACE "internal import Foundation_Private.NSPredicate\n" "" text "${text}")
		endif()
		_darling_swift_write_if_different("${copy}" "${text}")
		list(APPEND FOUNDATION_UPSTREAM_SOURCES "${copy}")
	endforeach()
	file(GLOB CMARK_SOURCES "${SWIFT_CMARK_SOURCE_DIR}/src/*.c" "${SWIFT_CMARK_SOURCE_DIR}/extensions/*.c")
	set(cmark_includes_0 "${SWIFT_CMARK_SOURCE_DIR}/src/include")
	set(cmark_includes_1 "${SWIFT_CMARK_SOURCE_DIR}/extensions/include")

	file(GLOB FOUNDATION_SOURCES CONFIGURE_DEPENDS "${OVERLAYS}/Foundation/*.swift")
	add_darling_swift_library(Foundation
		SOURCES ${FOUNDATION_SOURCES} ${FOUNDATION_UPSTREAM_SOURCES}
		MODULES _RopeModule InternalCollectionsUtilities CoreGraphics os XPC CoreFoundation Dispatch ObjectiveC Darwin
		# Combine is linked weakly, as on macOS: a program that never uses its publishers does not need it.
		WEAK_MODULES Combine
		FLAGS ${overlay_shims} -package-name swift-foundation -DDARLING_LOCALIZED_SORTING
			# Data.bytes, .span, .mutableBytes and .mutableSpan (overlays/Foundation/Data.swift) use @_lifetime, the Builtin
			# module and an addressable Data. swift-foundation's Package.swift enables LifetimeDependence for them; with
			# swiftc 6.3.3 that spelling leaves @_lifetime rejected and @lifetime inert (a warning), so Lifetimes is used.
			-enable-experimental-feature Lifetimes -enable-experimental-feature BuiltinModule
			-enable-experimental-feature AddressableTypes
			-Xcc -DCMARK_GFM_STATIC_DEFINE
			-Xcc -fmodule-map-file=${cmark_includes_0}/module.modulemap
			-Xcc -fmodule-map-file=${cmark_includes_1}/module.modulemap
			-Xcc -I${cmark_includes_0} -Xcc -I${cmark_includes_1}
		OBJECTS "${_RopeModule_OBJECT}" "${InternalCollectionsUtilities_OBJECT}"
		NATIVE_SOURCES ${CMARK_SOURCES}
		NATIVE_FLAGS -fvisibility=hidden -DCMARK_GFM_STATIC_DEFINE -DNDEBUG -I${cmark_includes_0} -I${cmark_includes_1}
		LINK_FLAGS -Wl,-unexported_symbols_list,${CMAKE_CURRENT_BINARY_DIR}/foundation-unexported.txt
		LIBRARIES Foundation CoreFoundation icucore)
	set_property(TARGET swiftFoundation APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_BINARY_DIR}/foundation-unexported.txt")

	include(overlays/SystemFoundation/system-foundation.cmake)
	include(overlays/AssetKit/assetkit.cmake)

	add_darling_swift_library(DeveloperToolsSupport
		FRAMEWORK
		SOURCES "${OVERLAYS}/DeveloperToolsSupport/Resources.swift" "${OVERLAYS}/DeveloperToolsSupport/Previews.swift"
		MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)

	# FeedbackService.framework (private): what Photos, Reminders and Feedback's signatures name. Before Feedback,
	# which links it.
	add_darling_swift_library(FeedbackService
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/FeedbackService/FeedbackService.swift")

	include(overlays/sdk-frameworks.cmake)
	include(overlays/CoreMediaIO/coremediaio.cmake)
	include(overlays/RelevanceKit/relevancekit.cmake)
	# links the VideoToolbox, CoreVideo and Metal frameworks
	if (COMPONENT_dev_gui_common AND COMPONENT_dev_gui_stubs_common)
		include(overlays/VideoToolbox/videotoolbox.cmake)
	endif()
	include(overlays/CoreTransferable/coretransferable.cmake)
	include(overlays/GeoToolbox/geotoolbox.cmake)
	if (COMPONENT_dev_gui_common)
		include(overlays/OSLog/oslog.cmake)
	endif()
	include(overlays/MLCompute/mlcompute.cmake)
	include(overlays/XCTest/xctest.cmake)

	# AppState.framework (private): the store app state of App Store and Games (see overlays/AppState).
	add_darling_swift_library(AppState
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/AppState/AppState.swift")

	add_darling_swift_library(Feedback
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/Feedback/Feedback.swift" "${OVERLAYS}/Feedback/FeedbackEvaluation.swift"
		MODULES FeedbackService AppKit Foundation
		LIBRARIES AppKit Foundation
	)

	# UniversalHID.framework (private): the HID event types of the CoreDevice frameworks (see overlays/UniversalHID).
	add_darling_swift_library(UniversalHID
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/UniversalHID/UniversalHID.swift"
		MODULES os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
			-Xcc -fmodule-map-file=${OVERLAYS}/UniversalHID/shims/module.modulemap
		LIBRARIES Foundation IOKit)

	# TeaDB.framework (private): the names that Stocks and Weather bind from their SQLite layer (see overlays/TeaDB).
	add_darling_swift_library(TeaDB
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/TeaDB/TeaDB.swift")

	# ArgumentParserInternal.framework (private): apple/swift-argument-parser (Apache-2.0 with Runtime Library
	# Exception) at the release of the src/external/swift-argument-parser submodule, compiled under the module name
	# ArgumentParserInternal. The CoreDevice tools of Xcode bind the library's API from there. The module split of the
	# package stays: ArgumentParserToolInfo is an implementation-detail module linked into the dylib with hidden
	# symbols.
	set(SWIFT_ARGUMENT_PARSER_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../swift-argument-parser" CACHE PATH
		"Checkout of apple/swift-argument-parser (release 1.5.1)")
	if (NOT EXISTS "${SWIFT_ARGUMENT_PARSER_SOURCE_DIR}/Package.swift")
		message(FATAL_ERROR "SWIFT_ARGUMENT_PARSER_SOURCE_DIR (${SWIFT_ARGUMENT_PARSER_SOURCE_DIR}) is not a checkout: "
			"fetch the submodules (git submodule update --init) or point it at one")
	endif()
	file(GLOB_RECURSE ARGUMENT_PARSER_TOOLINFO_SOURCES CONFIGURE_DEPENDS
		"${SWIFT_ARGUMENT_PARSER_SOURCE_DIR}/Sources/ArgumentParserToolInfo/*.swift")
	file(GLOB_RECURSE ARGUMENT_PARSER_SOURCES CONFIGURE_DEPENDS
		"${SWIFT_ARGUMENT_PARSER_SOURCE_DIR}/Sources/ArgumentParser/*.swift")
	add_darling_swift_object(ArgumentParserToolInfo SOURCES ${ARGUMENT_PARSER_TOOLINFO_SOURCES}
		MODULES os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin)
	_darling_swift_write_if_different("${CMAKE_CURRENT_BINARY_DIR}/argumentparser-unexported.txt" "_$s*22ArgumentParserToolInfo*\n")
	add_darling_swift_library(ArgumentParserInternal
		PRIVATE_FRAMEWORK
		SOURCES ${ARGUMENT_PARSER_SOURCES}
		MODULES ArgumentParserToolInfo os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		OBJECTS "${ArgumentParserToolInfo_OBJECT}"
		LINK_FLAGS -Wl,-unexported_symbols_list,${CMAKE_CURRENT_BINARY_DIR}/argumentparser-unexported.txt
		LIBRARIES Foundation)
	set_property(TARGET swiftArgumentParserInternal APPEND PROPERTY
		LINK_DEPENDS "${CMAKE_CURRENT_BINARY_DIR}/argumentparser-unexported.txt")

	# AtomicsInternal.framework (private): apple/swift-atomics (overlays/AtomicsInternal/PROVENANCE.md).
	include(overlays/AtomicsInternal/atomics.cmake)

	# InternalSwiftProtobuf.framework (private): apple/swift-protobuf (overlays/InternalSwiftProtobuf/PROVENANCE.md).
	include(overlays/InternalSwiftProtobuf/internalswiftprotobuf.cmake)

	# CollectionsInternal.framework (private): apple/swift-collections (overlays/CollectionsInternal/PROVENANCE.md).
	include(overlays/CollectionsInternal/collectionsinternal.cmake)

	# AsyncAlgorithmsInternal.framework (private): apple/swift-async-algorithms. After CollectionsInternal, which it links.
	include(overlays/AsyncAlgorithmsInternal/async-algorithms.cmake)



	# DeviceSpecSupport.framework (private): the device specification schema of the CoreDevice frameworks.
	add_darling_swift_library(DeviceSpecSupport
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/DeviceSpecSupport/DeviceSpecSupport.swift"
		MODULES os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)

	# ModelCatalog.framework (private): no model, but real types for Xcode's IDELanguageModelKit.
	add_darling_swift_library(ModelCatalog
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/ModelCatalog/ModelCatalog.swift"
		MODULES CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LINK_FLAGS -Wl,-current_version,218.25)

	# PreviewsServicesUI.framework (private): the one enum that Xcode's PreviewsXcode uses.
	add_darling_swift_library(PreviewsServicesUI
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/PreviewsServicesUI/PreviewsServicesUI.swift"
		LINK_FLAGS -Wl,-current_version,23.20.6)

	# PreviewsServices.framework (private): the connection types Xcode's Previews libraries import. There is no
	# service behind them in Darling.
	add_darling_swift_library(PreviewsServices
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/PreviewsServices/PreviewsServices.swift"
		MODULES XPC Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims} -Xcc -fmodule-map-file=${OVERLAYS}/XPC/shims/module.modulemap
			-Xcc -fmodule-map-file=${OVERLAYS}/PreviewsServices/include/module.modulemap
		NATIVE_SOURCES "${OVERLAYS}/PreviewsServices/UVPropertyList.m"
		NATIVE_FLAGS -I${OVERLAYS}/PreviewsServices/include)

	# MLModelSpecification.framework (private): the Core ML model format as Swift values, for Xcode's MPSToolsUI.
	add_darling_swift_library(MLModelSpecification
		PRIVATE_FRAMEWORK
		SOURCES "${OVERLAYS}/MLModelSpecification/MLModelSpecification.swift"
			"${OVERLAYS}/MLModelSpecification/FeatureTypes.swift"
			"${OVERLAYS}/MLModelSpecification/MLProgram.swift"
		MODULES os Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES Foundation)

	# CoreDevice uses the XPC coding utilities from Mercury's private framework.
	set(mercury_remote_flags)
	set(mercury_remote_libraries)
	if (COMPONENT_dev_gui_common)
		set(mercury_remote_flags
			-DDARLING_MERCURY_REMOTEXPC
			-Xcc -fmodule-map-file=${OVERLAYS}/Mercury/shims/module.modulemap
			-Xcc -I${DARLING_TOP_DIRECTORY}/src/private-frameworks/RemoteXPC/include
			-Xcc -I${DARLING_TOP_DIRECTORY}/src/private-frameworks/RemoteServiceDiscovery/include)
		set(mercury_remote_libraries RemoteXPC)
	endif()
	add_darling_swift_library(Mercury
		FRAMEWORK
		INSTALL_NAME "/Library/Apple/System/Library/PrivateFrameworks/Mercury.framework/Versions/A/Mercury"
		SOURCES
			"${OVERLAYS}/Mercury/DecodingError.swift"
			"${OVERLAYS}/Mercury/DynamicCodable.swift"
			"${OVERLAYS}/Mercury/Interop.swift"
			"${OVERLAYS}/Mercury/NSErrorContainer.swift"
			"${OVERLAYS}/Mercury/POSIXError.swift"
			"${OVERLAYS}/Mercury/RemoteXPCConnection.swift"
			"${OVERLAYS}/Mercury/XPCDictionary.swift"
			"${OVERLAYS}/Mercury/XPCDictionary+Reply.swift"
			"${OVERLAYS}/Mercury/SystemXPCConnection.swift"
			"${OVERLAYS}/Mercury/XPCConnection.swift"
			"${OVERLAYS}/Mercury/XPCError.swift"
			"${OVERLAYS}/Mercury/XPCFileDescriptor.swift"
			"${OVERLAYS}/Mercury/XPCFileTransfer.swift"
			"${OVERLAYS}/Mercury/XPCObjectContainer.swift"
			"${OVERLAYS}/Mercury/XPCObjectDecoder.swift"
			"${OVERLAYS}/Mercury/XPCObjectEncoder.swift"
			"${OVERLAYS}/Mercury/XPCSideChannel.swift"
			"${OVERLAYS}/Mercury/DispatcherResponse.swift"
		MODULES Foundation XPC CoreFoundation Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims} -D DARLING_MERCURY ${mercury_remote_flags}
		LIBRARIES Foundation ${mercury_remote_libraries})

	# CryptoKit.framework, built from apple/swift-crypto as the module CryptoKit (DARLING_CRYPTOKIT, see
	# overlays/CryptoKit/cryptokit.cmake). It is skipped when SWIFT_CRYPTO_SOURCE_DIR is not a checkout.
	include(overlays/CryptoKit/cryptokit.cmake)
	include(overlays/AppleArchive/archive.cmake)

	# GroupActivities.framework: the public API shape of SharePlay's framework, answering as a device that is not
	# in a FaceTime call (see overlays/README.md).
	# The provider types take CloudKit classes, so when the CloudKit overlay is built the objects autolink it and the
	# CoreLocation overlay: declared, so that the result does not depend on the build order.
	set(groupactivities_cloudkit)
	if (TARGET swiftCloudKit)
		set(groupactivities_cloudkit CloudKit CoreLocation)
	endif()
	add_darling_swift_library(GroupActivities
		FRAMEWORK
		SOURCES "${OVERLAYS}/GroupActivities/Sources/GroupActivities.swift"
		MODULES Combine ${groupactivities_cloudkit} Foundation Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
			-Xcc -I${DARLING_TOP_DIRECTORY}/src/frameworks/CoreServices/include
		LIBRARIES Foundation CloudKit)

	include(overlays/TabularData/tabulardata.cmake)

	# Symbols.framework (macOS 14+): the public Swift interface (see overlays/README.md). Library evolution, which every
	# overlay is built with, is what makes swiftc emit Apple's names.
	add_darling_swift_library(Symbols
		FRAMEWORK
		SOURCES "${OVERLAYS}/Symbols/Symbols.swift"
		FLAGS ${overlay_shims}
		NATIVE_SOURCES "${OVERLAYS}/Symbols/NSSymbolContentTransition.m" "${OVERLAYS}/Symbols/NSSymbolEffect.m" "${OVERLAYS}/Symbols/NSSymbolEffectOptions.m"
		NATIVE_FLAGS -I${OVERLAYS}/Symbols/include
		LINK_FLAGS -Wl,-current_version,190.4.0
		LIBRARIES Foundation objc)

	if (DARLING_OPENSWIFTUI_ENABLED)
		include(overlays/OpenSwiftUI/openswiftui.cmake)
	endif()
endif()

# Newer SDKs split parts of the Darwin overlay out of libswiftDarwin.dylib into
# libswift_DarwinFoundation1/2/3.dylib, which libswiftDarwin re-exports, and binaries built against those SDKs bind
# the symbols to the split libraries by library ordinal. Same here: each DarwinFoundation library holds the objects of
# its share of the Darwin sources (DARWIN_SPLIT_n above), libswiftDarwin re-exports them, and the remaining split
# libraries (_math, _stdio, ...) re-export the DarwinFoundation library that holds their symbols, as on macOS.
function(add_swift_darwin_foundation name)
	set(DYLIB_INSTALL_NAME "/usr/lib/swift/lib${name}.dylib")
	add_darling_library(${name} SHARED ${ARGN} swift_force_load.c)
	target_compile_definitions(${name} PRIVATE SWIFT_FORCE_LOAD_LIB=${name})
	# The objects' autolink entries name libswiftDarwin, which re-exports this library (ignored by -ignore_auto_link).
	target_link_libraries(${name} system "${DARLING_SWIFT_RUNTIME_DIR}/libswiftCore.dylib")
	set_target_properties(${name} PROPERTIES
		LINKER_LANGUAGE C
		OUTPUT_NAME "${name}"
	)
	# Every object carries libswiftDarwin's force-load symbol, which only libswiftDarwin itself exports.
	set_property(TARGET ${name} APPEND_STRING PROPERTY LINK_FLAGS
		" -mmacosx-version-min=${DARLING_SWIFT_DEPLOYMENT_TARGET} -Wl,-ignore_auto_link -Wl,-unexported_symbol,__swift_FORCE_LOAD_\\$_swiftDarwin")
	install(TARGETS ${name} DESTINATION libexec/darling/usr/lib/swift)
endfunction()

function(add_swift_darwin_reexport name target)
	set(DYLIB_INSTALL_NAME "/usr/lib/swift/lib${name}.dylib")
	add_darling_library(${name} SHARED swift_force_load.c)
	target_compile_definitions(${name} PRIVATE SWIFT_FORCE_LOAD_LIB=${name})
	target_link_libraries(${name} system)
	set_target_properties(${name} PROPERTIES
		LINKER_LANGUAGE C
		OUTPUT_NAME "${name}"
	)
	reexport(${name} ${target} "${CMAKE_CURRENT_BINARY_DIR}/lib${target}.dylib")
	install(TARGETS ${name} DESTINATION libexec/darling/usr/lib/swift)
endfunction()

if (SWIFT_TOOLCHAIN_FOUND AND TARGET swiftDarwin)
	# add_darling_swift_library compiled the sources to one object each and linked them all into libswiftDarwin: take
	# the split sources' objects out of it (an error if they are not where the helper puts them).
	list(LENGTH DARLING_ARCHS_64BIT arch_count)
	get_target_property(darwin_objects swiftDarwin SOURCES)
	set(index 0)
	foreach(name IN LISTS DARWIN_KEEP DARWIN_SPLIT_1 DARWIN_SPLIT_2 DARWIN_SPLIT_3)
		if (arch_count EQUAL 1)
			set(object "${CMAKE_CURRENT_BINARY_DIR}/swift-objects/Darwin.${DARLING_ARCHS_64BIT}/${index}.o")
		else()
			set(object "${CMAKE_CURRENT_BINARY_DIR}/swift-objects/swiftDarwin.fat/${index}.o")
		endif()
		set(DARWIN_OBJECT_${name} "${object}")
		math(EXPR index "${index} + 1")
	endforeach()
	set(split_objects)
	foreach(n 1 2 3)
		set(objects_${n})
		foreach(name IN LISTS DARWIN_SPLIT_${n})
			list(APPEND objects_${n} "${DARWIN_OBJECT_${name}}")
		endforeach()
		list(APPEND split_objects ${objects_${n}})
	endforeach()
	foreach(object IN LISTS split_objects)
		if (NOT object IN_LIST darwin_objects)
			message(FATAL_ERROR "The Darwin overlay object ${object} is not a source of swiftDarwin")
		endif()
		list(REMOVE_ITEM darwin_objects "${object}")
	endforeach()
	set_property(TARGET swiftDarwin PROPERTY SOURCES ${darwin_objects})

	# One target for the compile, so the three libraries do not each run it.
	add_custom_target(swiftDarwin_objects DEPENDS ${split_objects})
	foreach(n 1 2 3)
		add_swift_darwin_foundation(swift_DarwinFoundation${n} ${objects_${n}})
		add_dependencies(swift_DarwinFoundation${n} swiftDarwin_objects)
		reexport(swiftDarwin swift_DarwinFoundation${n} "${CMAKE_CURRENT_BINARY_DIR}/libswift_DarwinFoundation${n}.dylib")
	endforeach()

	# As the macOS SDK declares, libswiftDarwin re-exports libswift_Builtin_float. That one is a prebuilt
	# (prebuilt_install.cmake), not a target, so reexport() cannot take it.
	set(builtin_float "${CMAKE_CURRENT_SOURCE_DIR}/libswift_Builtin_float.dylib")
	set_property(TARGET swiftDarwin APPEND_STRING PROPERTY LINK_FLAGS " -Wl,-reexport_library,${builtin_float} ")
	set_property(TARGET swiftDarwin APPEND PROPERTY LINK_DEPENDS "${builtin_float}")

	add_swift_darwin_reexport(swift_math swift_DarwinFoundation1)
	add_swift_darwin_reexport(swift_stdio swift_DarwinFoundation2)
	add_swift_darwin_reexport(swift_time swift_DarwinFoundation2)
	add_swift_darwin_reexport(swiftsys_time swift_DarwinFoundation2)
	add_swift_darwin_reexport(swift_signal swift_DarwinFoundation3)
	add_swift_darwin_reexport(swiftunistd swift_DarwinFoundation3)
endif()

# Unlike the split libraries above, libswift_errno is needed by the Swift runtime itself:
# newer runtimes import the errno accessor from it non-weakly. Define the accessors directly
# over libSystem so the dylib is installed even when the overlays are skipped (no toolchain).
set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswift_errno.dylib")
add_darling_library(swift_errno SHARED swift_errno.c)
target_link_libraries(swift_errno system)
set_target_properties(swift_errno PROPERTIES
	LINKER_LANGUAGE C
	OUTPUT_NAME "swift_errno"
)
# The accessors above are the getter and setter. libswift_DarwinFoundation1 also provides the modify accessor
# (used for in-place updates of errno), which C cannot express, so with overlays it is re-exported.
if (TARGET swift_DarwinFoundation1)
	reexport(swift_errno swift_DarwinFoundation1 "${CMAKE_CURRENT_BINARY_DIR}/libswift_DarwinFoundation1.dylib")
endif()
install(TARGETS swift_errno DESTINATION libexec/darling/usr/lib/swift)

# Code-free re-exporters; they need no Swift toolchain, so they are built without one.
# add_darling_swift_library drops a MODULES entry whose target does not exist yet: move this include above any overlay
# that imports ExtensionFoundation.
include(overlays/ExtensionFoundation/extensionfoundation.cmake)

set(DYLIB_INSTALL_NAME "/usr/lib/swift/libswiftWebKit.dylib")
add_darling_library(swiftWebKit SHARED
	libswiftWebKit.S
)
target_link_libraries(swiftWebKit system)
set_target_properties(swiftWebKit PROPERTIES
	LINKER_LANGUAGE C
	OUTPUT_NAME "swiftWebKit"
)
install(TARGETS swiftWebKit DESTINATION libexec/darling/usr/lib/swift)

# The Swift methods of WKWebView, in the same library. Emitted apart from the other modules, whose imports of
# WebKit mean the framework's Clang module.
if (SWIFT_TOOLCHAIN_FOUND AND BUILD_TARGET_64BIT AND TARGET swiftFoundation)
	add_darling_swift_object(WebKit
		SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/overlays/WebKit/WebKit.swift"
		MODULES Foundation
		MODULE_SUBDIR webkit
		FLAGS -Xcc -fmodule-map-file=${CMAKE_CURRENT_SOURCE_DIR}/overlays/WebKit/shims/module.modulemap
			-enable-library-evolution -module-link-name swiftWebKit)
	target_sources(swiftWebKit PRIVATE ${WebKit_OBJECT})
	set_property(TARGET swiftWebKit APPEND_STRING PROPERTY LINK_FLAGS
		" -mmacosx-version-min=${DARLING_SWIFT_DEPLOYMENT_TARGET} -Wl,-L,${CMAKE_CURRENT_SOURCE_DIR} -Wl,-L,${CMAKE_CURRENT_BINARY_DIR}")
	target_link_libraries(swiftWebKit "${CMAKE_CURRENT_SOURCE_DIR}/libswiftCore.dylib" swiftFoundation objc)
	add_dependencies(swiftWebKit swiftFoundation)
endif()

include(runtime/runtime.cmake)

include(swift_markers.cmake)

include(prebuilt_install.cmake)
