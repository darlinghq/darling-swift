# Copyright (C) 2026 Lubos Dolezel
#
# Swift overlays for SDK frameworks (IOKit, CoreAudio, AppKit, ...), built from the sources of the Swift 5.2.2 release
# (apple/swift tag swift-5.2.2-RELEASE, stdlib/public/Darwin/<Framework>). Included from the parent CMakeLists.txt
# when the Swift toolchain was found, so ${OVERLAYS} and ${overlay_shims} are set.

add_darling_swift_library(IOKit
	SOURCES "${OVERLAYS}/IOKit/IOReturn.swift"
	MODULES Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES IOKit)

# its objects autolink libswiftCoreGraphics and libswiftFoundation: declared, so a parallel clean build links it
# after both
add_darling_swift_library(CoreAudio
	SOURCES "${OVERLAYS}/CoreAudio/CoreAudio.swift" "${OVERLAYS}/CoreAudio/AudioChannelLayout.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES CoreAudio)

# Swift.org 5.0's CoreMedia overlay, adapted to the labels and Boolean
# type imported from Darling's CoreMedia headers.
add_darling_swift_library(CoreMedia
	SOURCES "${OVERLAYS}/CoreMedia/CMTime.swift" "${OVERLAYS}/CoreMedia/CMTimeRange.swift"
	LIBRARIES CoreMedia)

add_darling_swift_library(Compression
	SOURCES "${OVERLAYS}/Compression/Compression.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES compression)

# UniformTypeIdentifiers: UTType and UTTagClass over the framework's Objective-C UTType
# (imported as UTTypeReference through the framework's Clang module and API notes in the SDK). Written for Darling.
add_darling_swift_library(UniformTypeIdentifiers
	SOURCES "${OVERLAYS}/UniformTypeIdentifiers/UniformTypeIdentifiers.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims}
	LIBRARIES UniformTypeIdentifiers Foundation)

# CoreText: AttributedString.AdaptiveImageGlyph and the CTAdaptiveImageGlyph conversions, written for Darling from the
# documented API. The CoreText Clang module comes from the SDK; the private CTAdaptiveImageGlyph class is declared by
# overlays/CoreText/shims. The conversion has package access (exported under its macOS mangled name), hence
# -package-name. AdaptiveImageGlyph.contentType is a UTType, so it imports the UniformTypeIdentifiers overlay (defined above it).
add_darling_swift_library(CoreText
	SOURCES "${OVERLAYS}/CoreText/CoreText.swift" "${OVERLAYS}/CoreText/CoreTextAttributes.swift"
	MODULES Foundation CoreGraphics UniformTypeIdentifiers Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims} -package-name swift-coretext
		-Xcc -fmodule-map-file=${OVERLAYS}/CoreText/shims/module.modulemap
	LIBRARIES CoreText Foundation)

# AppKit: the 5.2.2 overlay sources (AppKit.swift, AppKit_FoundationExtensions.swift, NSError.swift, NSEvent.swift,
# NSGraphics.swift, NSOpenGL.swift), unmodified. They compile against the declarations, API notes and module map of
# Darling's AppKit headers (nested type names, typed enums, the `__`-prefixed refined functions). AppKit's headers
# import CoreText, so its objects autolink libswiftCoreText: declared, and after the CoreText overlay, so that it is
# linked and a parallel clean build links it after CoreText.
file(GLOB APPKIT_OVERLAY_SOURCES "${OVERLAYS}/AppKit/*.swift")
add_darling_swift_library(AppKit
	SOURCES ${APPKIT_OVERLAY_SOURCES}
	MODULES DeveloperToolsSupport Foundation CoreGraphics CoreText Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES AppKit Foundation)

# Network: NWConnection, NWListener, NWPath and the other Swift types over the nw_* C API of libnetwork. It imports the
# shim module _SwiftNetworkOverlayShims (overlays/shims/NetworkOverlayShims.h, part of ${overlay_shims}) and needs the
# SDK's Network Clang module.
file(GLOB NETWORK_SOURCES "${OVERLAYS}/Network/*.swift")
add_darling_swift_library(Network
	SOURCES ${NETWORK_SOURCES}
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Network Security)

# CoreData: NSManagedObjectContext.fetch(_:) and count(for:) for NSFetchRequest<T> (typed results), the CocoaError
# codes of CoreData and the NSFetchRequestResult conformances of NSNumber, NSDictionary, NSManagedObject and
# NSManagedObjectID. CocoaError.swift and CoreData.mm are the 5.2.2 sources (stdlib/public/Darwin/CoreData),
# unmodified; NSManagedObjectContext.swift is described in overlays/README.md. The generic methods call
# -executeFetchRequest:error: and -countForFetchRequest:error: through overlays/shims/CoreDataOverlayShims.h.
add_darling_swift_library(CoreData
	SOURCES "${OVERLAYS}/CoreData/CocoaError.swift" "${OVERLAYS}/CoreData/NSManagedObjectContext.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	NATIVE_SOURCES "${OVERLAYS}/CoreData/CoreData.mm"
	LIBRARIES CoreData Foundation)

# The BNNS source overlay is isolated until it also covers the other Swift Accelerate APIs
# supplied by the existing SDK library.
option(DARLING_SWIFT_ACCELERATE_BNNS "Build the experimental source Swift Accelerate BNNS overlay" OFF)
if (DARLING_SWIFT_ACCELERATE_BNNS)
	add_darling_swift_library(Accelerate
		SOURCES
			"${OVERLAYS}/Accelerate/BNNS.swift"
			"${OVERLAYS}/Accelerate/VDSPClang.swift"
			"${OVERLAYS}/Accelerate/VForceClang.swift"
			"${OVERLAYS}/Accelerate/VImageClang.swift"
			"${OVERLAYS}/Accelerate/Swift522/Accelerate.swift"
			"${OVERLAYS}/Accelerate/Swift522/AccelerateBuffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/vDSP_Geometry.swift"
			"${OVERLAYS}/Accelerate/Swift522/vDSP_Interpolation.swift"
			"${OVERLAYS}/Accelerate/Swift522/vForce_Operations.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Buffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_CGImageFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Converter.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Error.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Options.swift"
		MODULES CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
		LIBRARIES vDSP vMisc vImage)
endif ()
