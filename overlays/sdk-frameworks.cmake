# Copyright (C) 2026 Lubos Dolezel
#
# Swift overlays for SDK frameworks (IOKit, CoreAudio, AppKit, ...), built from the sources of the Swift 5.2.2 release
# (apple/swift tag swift-5.2.2-RELEASE, stdlib/public/Darwin/<Framework>). Included from the parent CMakeLists.txt
# when the Swift toolchain was found, so ${OVERLAYS} and ${overlay_shims} are set.

# Darling names in DARLING_SWIFT_SDK_OVERLAYS the modules whose framework headers and implementation it carries.
if (NOT DEFINED DARLING_SWIFT_SDK_OVERLAYS)
	message(STATUS "DARLING_SWIFT_SDK_OVERLAYS is not set (older darling): the overlays it would list stay prebuilt")
endif()

add_darling_swift_library(IOKit
	SOURCES "${OVERLAYS}/IOKit/IOReturn.swift"
	MODULES Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES IOKit)

# its objects autolink libswiftCoreGraphics and libswiftFoundation: declared, so a parallel clean build links it
# after both
add_darling_swift_library(CoreAudio
	SOURCES "${OVERLAYS}/CoreAudio/CoreAudio.swift" "${OVERLAYS}/CoreAudio/AudioChannelLayout.swift"
		"${OVERLAYS}/CoreAudio/AudioHardware.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES CoreAudio)

# CoreMIDI: the packet and event-list Swift types over MIDIPacket, MIDIPacketList, MIDIEventPacket and MIDIEventList,
# written for Darling from the documented API. Darling's CoreMIDI headers declare those structures but no Clang
# module, so overlays/CoreMIDI/shims is the `CoreMIDI` module (Darling's umbrella header, which
# imports Foundation: declared, for the same reason as CoreMedia).
add_darling_swift_library(CoreMIDI
	SOURCES "${OVERLAYS}/CoreMIDI/CoreMIDI.swift" "${OVERLAYS}/CoreMIDI/CoreMIDIEvents.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims} -Xcc -fmodule-map-file=${OVERLAYS}/CoreMIDI/shims/module.modulemap
	LIBRARIES CoreMIDI Foundation)

# UniformTypeIdentifiers: UTType and UTTagClass over the framework's Objective-C UTType
# (imported as UTTypeReference through the framework's Clang module and API notes in the SDK). Written for Darling.
add_darling_swift_library(UniformTypeIdentifiers
	SOURCES "${OVERLAYS}/UniformTypeIdentifiers/UniformTypeIdentifiers.swift"
		"${OVERLAYS}/UniformTypeIdentifiers/UTTypeDevices.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims}
	LIBRARIES UniformTypeIdentifiers Foundation)

# SafariServices: SFSafariServicesAvailable. Darling has no Safari and defines neither of the two symbols the function
# reads, so they are left to flat lookup (-U; the header declares them weak imports) and it answers false.
if (SafariServices IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(SafariServices
		SOURCES "${OVERLAYS}/SafariServices/SafariServices.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LINK_FLAGS -Wl,-U,__SFSafariServicesAvailable -Wl,-U,__SFSafariServicesVersion
		LIBRARIES SafariServices Foundation)
endif()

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

# The CoreMedia Clang module (and the VideoToolbox overlay's imports) reaches CoreText and
# UniformTypeIdentifiers, so its objects autolink those overlays: declared, and defined after them, so that a parallel
# clean build links them first.
# Swift.org 5.0's CoreMedia overlay, adapted to the labels and Boolean
# type imported from Darling's CoreMedia headers. The CoreMedia Clang module imports Foundation and CoreAudio, so its
# objects autolink libswiftFoundation and libswiftCoreAudio: declared, so that they are linked and a parallel clean
# build links it after them.
add_darling_swift_library(CoreMedia
	SOURCES "${OVERLAYS}/CoreMedia/CMTime.swift" "${OVERLAYS}/CoreMedia/CMTimeRange.swift" "${OVERLAYS}/CoreMedia/CMTimebase.swift"
		"${OVERLAYS}/CoreMedia/CMSampleBuffer.swift"
		"${OVERLAYS}/CoreMedia/CMObjects.swift" "${OVERLAYS}/CoreMedia/CMBlockBuffer.swift"
		"${OVERLAYS}/CoreMedia/CMFormatDescription.swift"
		"${OVERLAYS}/CoreMedia/CMSync.swift"
	MODULES Foundation CoreAudio CoreText UniformTypeIdentifiers Dispatch CoreFoundation ObjectiveC Darwin
	LIBRARIES CoreMedia)

add_darling_swift_library(Compression
	SOURCES "${OVERLAYS}/Compression/Compression.swift"
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES compression)

# Public NaturalLanguage overlays adapted from Swift 5.2.2, plus contextual result enumeration.
# The Darling checkout opts in only with the matching framework headers and implementation.
if (DARLING_BUILD_SWIFT_NATURALLANGUAGE)
	add_darling_swift_library(NaturalLanguage
		SOURCES "${OVERLAYS}/NaturalLanguage/NLLanguageRecognizer.swift"
				"${OVERLAYS}/NaturalLanguage/NLTagger.swift"
				"${OVERLAYS}/NaturalLanguage/NLTokenizer.swift"
				"${OVERLAYS}/NaturalLanguage/NLContextualEmbedding.swift"
				"${OVERLAYS}/NaturalLanguage/NLEmbedding.swift"
				"${OVERLAYS}/NaturalLanguage/StringRanges.swift"
		MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		NATIVE_SOURCES "${OVERLAYS}/NaturalLanguage/InstallNames.S"
		LIBRARIES NaturalLanguage Foundation)
endif()

# Contacts: the CNError userInfo accessors.
if (Contacts IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(Contacts
		SOURCES "${OVERLAYS}/Contacts/CNError.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES Contacts Foundation)
endif()

# CoreLocation: CLLocationCoordinate2D bridging to NSValue. NSValue.swift is expanded from the gyb source. The other files are
# written for Darling (CoreLocation/README.md).
if (CoreLocation IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(CoreLocation
		SOURCES "${OVERLAYS}/CoreLocation/CLError.swift" "${OVERLAYS}/CoreLocation/NSValue.swift"
			"${OVERLAYS}/CoreLocation/LocationFeed.swift"
			"${OVERLAYS}/CoreLocation/CLLocationUpdate.swift"
			"${OVERLAYS}/CoreLocation/CLServiceSession.swift"
			"${OVERLAYS}/CoreLocation/CLHistoricalPlaceContext.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES CoreLocation Foundation)
endif()

# CryptoTokenKit: the TKSmartCard send and withSession wrappers.
if (CryptoTokenKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(CryptoTokenKit
		SOURCES "${OVERLAYS}/CryptoTokenKit/TKSmartCard.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES CryptoTokenKit Foundation)
endif()

# OpenCL: clSetKernelArgsListAPPLE, the variadic form over the va_list function.
if (OpenCL IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(OpenCL
		SOURCES "${OVERLAYS}/OpenCL/OpenCL.swift"
		MODULES Dispatch ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES OpenCL)
endif()

# Metal: the Swift 5.2.2 overlay (stdlib/public/Darwin/Metal), unmodified. Needs the refinements and protocol
# methods in darlinghq/darling-metal#220.
if (Metal IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(Metal
		SOURCES "${OVERLAYS}/Metal/Metal.swift"
			"${OVERLAYS}/Metal/MTLCounters.swift"
		MODULES Foundation CoreGraphics XPC CoreFoundation Dispatch ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES Metal Foundation)
endif()

# QuartzCore's Clang module reaches CoreText and UniformTypeIdentifiers, and CAMetalLayer.h imports Metal, so when the
# Metal overlay is built its objects autolink libswiftMetal: declared, and defined after Metal, so that a parallel
# clean build links it after Metal.
set(quartzcore_metal)
if (TARGET swiftMetal)
	set(quartzcore_metal Metal)
endif()
add_darling_swift_library(QuartzCore
	SOURCES "${OVERLAYS}/QuartzCore/QuartzCore.swift"
	MODULES Foundation CoreGraphics CoreText UniformTypeIdentifiers XPC ${quartzcore_metal} CoreFoundation Dispatch ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES QuartzCore)

# AppKit: the 5.2.2 overlay sources (AppKit.swift, AppKit_FoundationExtensions.swift, NSError.swift, NSEvent.swift,
# NSGraphics.swift, NSOpenGL.swift), unmodified. They compile against the declarations, API notes and module map of
# Darling's AppKit headers (nested type names, typed enums, the `__`-prefixed refined functions). AppKit's headers
# import CoreText and QuartzCore, so its objects autolink libswiftCoreText and libswiftQuartzCore: declared, and after
# those overlays, so that they are linked and a parallel clean build links it after them. QuartzCore's CAMetalLayer.h
# imports Metal, so when the Metal overlay is built the objects autolink it as well; without it in MODULES, whether
# they did depended on whether Metal.swiftmodule happened to exist when AppKit was compiled.
set(appkit_metal)
if (TARGET swiftMetal)
	set(appkit_metal Metal)
endif()
file(GLOB APPKIT_OVERLAY_SOURCES "${OVERLAYS}/AppKit/*.swift")
add_darling_swift_library(AppKit
	SOURCES ${APPKIT_OVERLAY_SOURCES}
	MODULES DeveloperToolsSupport Foundation CoreGraphics CoreText QuartzCore ${appkit_metal} Dispatch CoreFoundation
		ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES AppKit Foundation)

# AVFoundation: the Swift 5.2.2 sources (stdlib/public/Darwin/AVFoundation), with one edit in
# AVCaptureVideoDataOutput.swift and NSValue.swift.gyb expanded. Its objects autolink the overlays in MODULES, so it
# follows CoreText and QuartzCore. AVFoundation re-exports AVFAudio, which the linker finds only if it is linked too.
if (AVFoundation IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	set(AVFOUNDATION_VARIANT_SOURCES)
	set(AVFOUNDATION_VARIANT_HEADER "${CMAKE_CURRENT_SOURCE_DIR}/../../frameworks/AVFoundation/include/AVFoundation/AVAssetVariant.h")
	if (EXISTS "${AVFOUNDATION_VARIANT_HEADER}")
		file(READ "${AVFOUNDATION_VARIANT_HEADER}" avfoundation_variant_header)
		if (avfoundation_variant_header MATCHES "peakBitRate[^;]*NS_REFINED_FOR_SWIFT" AND
			avfoundation_variant_header MATCHES "averageBitRate[^;]*NS_REFINED_FOR_SWIFT")
			list(APPEND AVFOUNDATION_VARIANT_SOURCES "${OVERLAYS}/AVFoundation/AVAssetVariant.swift")
		endif()
	endif()
	add_darling_swift_library(AVFoundation
		SOURCES "${OVERLAYS}/AVFoundation/AVCaptureDevice.swift"
			"${OVERLAYS}/AVFoundation/AVCapturePhotoOutput.swift"
			"${OVERLAYS}/AVFoundation/AVCaptureValues.swift"
			"${OVERLAYS}/AVFoundation/AVCaptureSynchronizedDataCollection.swift"
			"${OVERLAYS}/AVFoundation/AVCaptureVideoDataOutput.swift"
			"${OVERLAYS}/AVFoundation/AVError.swift"
			"${OVERLAYS}/AVFoundation/AVMetadataObject.swift"
			"${OVERLAYS}/AVFoundation/AVAsyncProperty.swift"
			"${OVERLAYS}/AVFoundation/AVAssetExportSession.swift"
			${AVFOUNDATION_VARIANT_SOURCES}
			"${OVERLAYS}/AVFoundation/NSValue.swift"
		MODULES Foundation CoreGraphics CoreMedia CoreAudio CoreText QuartzCore UniformTypeIdentifiers XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES AVFoundation AVFAudio CoreMedia Foundation)
endif()

# Network: NWConnection, NWListener, NWPath and the other Swift types over the nw_* C API of libnetwork. It imports the
# shim module _SwiftNetworkOverlayShims (overlays/shims/NetworkOverlayShims.h, part of ${overlay_shims}) and needs the
# SDK's Network Clang module.
file(GLOB NETWORK_SOURCES CONFIGURE_DEPENDS "${OVERLAYS}/Network/*.swift")
add_darling_swift_library(Network
	SOURCES ${NETWORK_SOURCES}
	MODULES Foundation Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims}
	LIBRARIES Network Security)

# Photos: the typed PHProjectChangeRequest.removeAssets overloads.
if (Photos IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(Photos
		SOURCES "${OVERLAYS}/Photos/PHChange.swift" "${OVERLAYS}/Photos/PHProjectChangeRequest.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES Photos Foundation)
endif()

# Vision: the VNFaceLandmarkRegion2D point arrays. Vision.h imports CoreMedia (via VNImageRequestHandler.h), which
# reaches CoreAudio, CoreText and UniformTypeIdentifiers, so declare all four for parallel builds.
if (Vision IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(Vision
		SOURCES "${OVERLAYS}/Vision/Vision.swift"
		MODULES Foundation CoreGraphics CoreMedia CoreAudio CoreText UniformTypeIdentifiers XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES Vision Foundation)
	# The SDK's headers import simd, whose overlay the compile takes only if it is built by then.
	add_dependencies(swiftVision swiftsimd)
endif()

# GLKit: subscripts of the vector, matrix and quaternion unions. GLKMath.swift is expanded from the gyb source.
if (GLKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(GLKit
		SOURCES "${OVERLAYS}/GLKit/GLKMath.swift"
		MODULES Foundation CoreGraphics XPC Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES GLKit Foundation)
	add_dependencies(swiftGLKit swiftsimd)
endif()

# CoreData: NSManagedObjectContext.fetch(_:) and count(for:) for NSFetchRequest<T> (typed results), the CocoaError
# codes of CoreData and the NSFetchRequestResult conformances of NSNumber, NSDictionary, NSManagedObject and
# NSManagedObjectID. CocoaError.swift and CoreData.mm are the 5.2.2 sources (stdlib/public/Darwin/CoreData),
# unmodified; NSManagedObjectContext.swift is described in overlays/README.md. The generic methods call
# -executeFetchRequest:error: and -countForFetchRequest:error: through overlays/shims/CoreDataOverlayShims.h.
add_darling_swift_library(CoreData
	SOURCES "${OVERLAYS}/CoreData/CocoaError.swift" "${OVERLAYS}/CoreData/NSManagedObjectContext.swift" "${OVERLAYS}/CoreData/CoreDataAdditions.swift" "${OVERLAYS}/CoreData/NSManagedObjectObservable.swift"
	MODULES Foundation CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
	WEAK_MODULES Combine
	FLAGS ${overlay_shims}
	NATIVE_SOURCES "${OVERLAYS}/CoreData/CoreData.mm"
	LIBRARIES CoreData Foundation)

# simd: the Swift overlay of the Swift 5.2.2 release (overlays/DARLING-CHANGES.md), and the Hashable conformances
# of the quaternions, written from the public simd.swiftinterface.
# CloudKit: the 5.2.2 sources (stdlib/public/Darwin/CloudKit), with body edits in two files (see
# CloudKit/README.md). It imports the CoreLocation overlay (CLLocation is a record value) and its objects
# autolink it, so this block must follow the CoreLocation overlay: add_darling_swift_library orders a parallel clean
# build after the targets that already exist.
if (CloudKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	if (TARGET swiftCoreLocation)
		add_darling_swift_library(CloudKit
			SOURCES "${OVERLAYS}/CloudKit/NestedNames.swift"
				"${OVERLAYS}/CloudKit/TypealiasStrings.swift"
				"${OVERLAYS}/CloudKit/CKError.swift"
				"${OVERLAYS}/CloudKit/CKFetchRecordZoneChangesOperation.swift"
				"${OVERLAYS}/CloudKit/CKRecord.swift"
				"${OVERLAYS}/CloudKit/CKRecordZone_ID.swift"
				"${OVERLAYS}/CloudKit/CKRecord_ID.swift"
				"${OVERLAYS}/CloudKit/CKRecord_Reference.swift"
				"${OVERLAYS}/CloudKit/CKShare.swift"
				"${OVERLAYS}/CloudKit/CKShare_Participant.swift"
				"${OVERLAYS}/CloudKit/CKSubscription_NotificationInfo.swift"
				"${OVERLAYS}/CloudKit/CKRecordValue.swift"
				"${OVERLAYS}/CloudKit/DefaultParameters.swift"
				"${OVERLAYS}/CloudKit/CKResultBlocks.swift"
			MODULES CoreLocation Foundation CoreGraphics XPC CoreFoundation Dispatch ObjectiveC Darwin
			WEAK_MODULES Combine
			FLAGS ${overlay_shims}
			LIBRARIES CloudKit CoreLocation Foundation)
	else()
		message(WARNING "CloudKit is in DARLING_SWIFT_SDK_OVERLAYS but there is no swiftCoreLocation target: "
			"libswiftCloudKit is not built from source and the prebuilt is kept")
	endif()
endif()

# simd: the Equatable and Hashable conformances of simd_quatf and simd_quatd (the rest of the simd Swift API is inlined
# from the SDK's headers and needs no library). Written from the public simd.swiftinterface.
add_darling_swift_library(simd
	SOURCES "${OVERLAYS}/simd/simd.swift" "${OVERLAYS}/simd/Quaternion.swift" "${OVERLAYS}/simd/QuaternionHashable.swift"
	MODULES Dispatch CoreFoundation ObjectiveC Darwin
	FLAGS ${overlay_shims})

# SpriteKit: the SKWarpGeometryGrid calls and the playground quick looks. It imports the AppKit and simd overlays, so
# this block follows them.
if (SpriteKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(SpriteKit
		SOURCES "${OVERLAYS}/SpriteKit/SpriteKit.swift" "${OVERLAYS}/SpriteKit/SpriteKitQuickLooks.swift"
		MODULES AppKit simd QuartzCore DeveloperToolsSupport Foundation CoreGraphics CoreText UniformTypeIdentifiers XPC
			Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES SpriteKit AppKit Foundation)
endif()

# MapKit: MKCoordinateSpan bridging to NSValue. The MapKit module imports CoreLocation, whose overlay the objects
# autolink, so this block must follow the CoreLocation overlay.
if (MapKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	if (TARGET swiftCoreLocation)
		add_darling_swift_library(MapKit
			SOURCES "${OVERLAYS}/MapKit/NSValue.swift"
			MODULES CoreLocation AppKit QuartzCore DeveloperToolsSupport Foundation CoreGraphics CoreText
				UniformTypeIdentifiers XPC Dispatch CoreFoundation ObjectiveC Darwin
			WEAK_MODULES Combine
			FLAGS ${overlay_shims}
			LIBRARIES MapKit CoreLocation Foundation)
	else()
		message(WARNING "MapKit is in DARLING_SWIFT_SDK_OVERLAYS but there is no swiftCoreLocation target: "
			"libswiftMapKit is not built from source and the prebuilt is kept")
	endif()
endif()

# The opt-in Accelerate overlay adds the Swift 5.2.2 vDSP geometry, interpolation, vForce, vImage and Quadrature wrappers to BNNS and replaces
# the default BNNS-only overlay below; it does not yet cover the rest of the legacy export surface.
option(DARLING_SWIFT_ACCELERATE_BNNS "Build the opt-in source Swift Accelerate overlay with the vDSP, vForce, vImage and Quadrature wrappers" OFF)
if (DARLING_SWIFT_ACCELERATE_BNNS)
	add_darling_swift_library(Accelerate
		SOURCES
			"${OVERLAYS}/Accelerate/BNNS.swift"
			"${OVERLAYS}/Accelerate/VDSPClang.swift"
			"${OVERLAYS}/Accelerate/VForceClang.swift"
			"${OVERLAYS}/Accelerate/VImageClang.swift"
			"${OVERLAYS}/Accelerate/vImage_Members.swift"
			"${OVERLAYS}/Accelerate/vImage_Geometry.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Arithmetic.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Channels.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Conversions.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Convolution.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Curves.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Geometry.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Rotation.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Images.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Shear.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Separable.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_LookupTable.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Compositing.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Histogram.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Morphology.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Perspective.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Planes.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/Accelerate.swift"
			"${OVERLAYS}/Accelerate/Swift522/AccelerateBuffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/Quadrature.swift"
			"${OVERLAYS}/Accelerate/Swift522/vDSP_Geometry.swift"
			"${OVERLAYS}/Accelerate/Swift522/vDSP_Interpolation.swift"
			"${OVERLAYS}/Accelerate/Swift522/vForce_Operations.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Buffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_CGImageFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_CVImageFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Converter.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Error.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Options.swift"
		MODULES CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
		LIBRARIES vDSP vMisc vImage Quadrature CoreVideo)
else ()
	# Accelerate: BNNS.Shape, BNNSScalar and BNNSNDArrayDescriptor.init(data:shape:), written from the public
	# Accelerate.swiftinterface, and the Swift 5.2.2 vImage wrappers (vImage.Error, vImage.Options, the vImage_Buffer,
	# vImage_CGImageFormat and vImageCVImageFormat members and vImageConverter) over the vImage C API, and
	# its Quadrature wrapper.
	add_darling_swift_library(Accelerate
		SOURCES
			"${OVERLAYS}/Accelerate/BNNSShape.swift"
			"${OVERLAYS}/Accelerate/VImageClang.swift"
			"${OVERLAYS}/Accelerate/vImage_Members.swift"
			"${OVERLAYS}/Accelerate/vImage_Geometry.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Arithmetic.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Channels.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Conversions.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Convolution.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Curves.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Geometry.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Rotation.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Images.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Shear.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Separable.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_LookupTable.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Compositing.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Histogram.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Morphology.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Perspective.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelBuffer_Planes.swift"
			"${OVERLAYS}/Accelerate/vImage_PixelFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/Accelerate.swift"
			"${OVERLAYS}/Accelerate/Swift522/AccelerateBuffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/Quadrature.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Buffer.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_CGImageFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_CVImageFormat.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Converter.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Error.swift"
			"${OVERLAYS}/Accelerate/Swift522/vImage_Options.swift"
		MODULES CoreGraphics Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES Accelerate CoreVideo)
endif ()
# The frameworks under Accelerate import these, and a compile takes an overlay only if it is built by then.
if (TARGET swiftAccelerate)
	add_dependencies(swiftAccelerate swiftsimd swiftFoundation swiftCoreText swiftUniformTypeIdentifiers)
endif()

# SceneKit: the SCNVector3/SCNVector4/CATransform3D conversions and SCNBoundingVolume's bounds, adapted for Darling from
# Apple's SceneKit overlay (overlays/SceneKit). It re-exports the SceneKit Clang module and calls the refined
# SCNBoundingVolume methods, which only newer Darling SceneKit headers declare (darlinghq/darling#4615). It is built only
# when the headers of this checkout declare them; otherwise the prebuilt libswiftSceneKit.dylib is installed.
set(SCENEKIT_BOUNDING_VOLUME_HEADER "${CMAKE_CURRENT_SOURCE_DIR}/../../frameworks/SceneKit/include/SceneKit/SCNBoundingVolume.h")
set(DARLING_SCENEKIT_OVERLAY FALSE)
if (EXISTS "${SCENEKIT_BOUNDING_VOLUME_HEADER}")
	file(READ "${SCENEKIT_BOUNDING_VOLUME_HEADER}" scenekit_bounding_volume)
	if (scenekit_bounding_volume MATCHES "getBoundingBoxMin:[^;]*NS_REFINED_FOR_SWIFT" AND
		scenekit_bounding_volume MATCHES "getBoundingSphereCenter:[^;]*NS_REFINED_FOR_SWIFT" AND
		scenekit_bounding_volume MATCHES "setBoundingBoxMin:[^;]*NS_REFINED_FOR_SWIFT")
		set(DARLING_SCENEKIT_OVERLAY TRUE)
	endif()
endif()
if (DARLING_SCENEKIT_OVERLAY)
	add_darling_swift_library(SceneKit
		SOURCES "${OVERLAYS}/SceneKit/SceneKit.swift"
		MODULES Foundation CoreGraphics QuartzCore AppKit simd Dispatch CoreFoundation ObjectiveC Darwin
		FLAGS ${overlay_shims}
		LIBRARIES SceneKit Foundation)
else ()
	message(STATUS "SceneKit overlay is not built: SCNBoundingVolume.h lacks the NS_REFINED_FOR_SWIFT bounds methods (darlinghq/darling#4615); installing the prebuilt libswiftSceneKit.dylib")
endif ()

# MetalKit: newMeshes(asset:device:) and the throwing vertex descriptor conversions. Its objects autolink the AppKit
# overlay, so this block follows it.
if (MetalKit IN_LIST DARLING_SWIFT_SDK_OVERLAYS)
	add_darling_swift_library(MetalKit
		SOURCES "${OVERLAYS}/MetalKit/MetalKit.swift"
		MODULES AppKit simd QuartzCore DeveloperToolsSupport Foundation CoreGraphics CoreText UniformTypeIdentifiers XPC
			Dispatch CoreFoundation ObjectiveC Darwin
		WEAK_MODULES Combine
		FLAGS ${overlay_shims}
		LIBRARIES MetalKit ModelIO Metal Foundation)
endif()
