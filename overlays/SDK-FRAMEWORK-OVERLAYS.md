# Overlays for SDK frameworks

Built by `sdk-frameworks.cmake` (included from the parent CMakeLists.txt): IOKit, CoreAudio, Compression, CoreText, UniformTypeIdentifiers and CoreData (see README.md).

Sources: `apple/swift` tag `swift-5.2.2-RELEASE` (d66af16429153d81a8f5791a6da9d9b3d4b61bc7),
`stdlib/public/Darwin/<Framework>`, unmodified. Swift 5.3 and later removed these directories from apple/swift, so
5.2.2 is the last open-source version; `Dispatch`, `Foundation` and the other base overlays come from 5.4 as
described in README.md. Compression needs the SDK's `Compression` Clang module. AppKit needs the AppKit headers, module map and `AppKit.apinotes` of the main repository's cocotron (the Swift names of the nested types, typed enums and refined functions the overlay uses); its sources are the six files of `stdlib/public/Darwin/AppKit`, plus the additions of newer SDKs written for Darling from the public API documentation (`DiffableSnapshot.swift`, `ViewInvalidating.swift`, `Suggestions.swift`, `Application+HDR.swift`, `PopUpButton.swift`, `MenuItem+AppKit.swift`, `DiffableDataSources.swift`, `AppKitAttributes.swift`); `tests/appkit_*.swift` cover them.

The other Swift 5.2.2 overlays are still shipped as prebuilt binaries; their sources do not compile against
Darling's framework headers yet.

`CoreText` is not from apple/swift either: `CoreText/CoreText.swift` is written for Darling from the public API. It declares `AttributedString.AdaptiveImageGlyph` (image content, equality, hashing, Codable) and the package-access conversions to and from `CTAdaptiveImageGlyph` under the mangled names macOS exports from CoreText (checked with the SDK's CoreText.tbd: 18 of the 24 AdaptiveImageGlyph names are defined). `contentIdentifier` and `contentDescription` are always empty and `contentType` is `public.heic` (observed on macOS 26.1 with non-glyph data; the content format they read for a real glyph is not documented). Codable is a keyed container with the keys imageContent, contentIdentifier, contentDescription. The AppKit key `AdaptiveImageGlyphAttribute` is not provided (it needs `NSAdaptiveImageGlyph`). The class `CTAdaptiveImageGlyph` itself is CoreText's (darling-cocotron) and is declared for Swift by `CoreText/shims`. `tests/coretext_adaptive_image_glyph.swift` covers it. macOS exports these symbols from CoreText itself, so a CoreText that does not re-export or contain this library does not make them reachable through its install name.

`UniformTypeIdentifiers` is not from apple/swift: `UniformTypeIdentifiers/UniformTypeIdentifiers.swift` is written for Darling from the framework's documented Swift API (UTType, UTTagClass). UTType wraps Darling's Objective-C UTType, which the framework's Clang module and `UniformTypeIdentifiers.apinotes` in the SDK import as `UTTypeReference`. `UTHardwareColor` is opaque (one case, `unknown`; Apple's cases are not public) and exists because CoreDevice binds its metadata, `hashValue` and conformances; `URL.appendingPathComponent(_:conformingTo:)` is included. The other URL extensions, String and NSItemProvider extensions, `referenceAccessoryURL`, `setDefaultHandler(to:completionHandler:)` and the static types whose Objective-C constants Darling does not export yet are not included. `tests/uniform_type_identifiers.swift` and `tests/uti_hardware_color.swift` cover it. The underscore members CoreDevice also binds (`UTType._deviceModelCode(enclosureColor:)`, `_mac`, `_iPad`, `_iPhone`, `_iPodTouch`, `_appleTV`, `_appleWatch`, `_appleVisionPro`, `_homePod`) are not public API and are not implemented.

Network (`overlays/Network`, 12 files) is the same tag's `stdlib/public/Darwin/Network`, unmodified. It also imports
the shim module `_SwiftNetworkOverlayShims` (`overlays/shims/NetworkOverlayShims.h`, see DARLING-CHANGES.md), and it needs
libnetwork's prototypes for the `nw_*` functions and the Network and Security Clang module maps in the SDK. The C side
is still largely stubs in libnetwork, so the Swift types construct and compile but most operations do nothing yet.

## CoreMedia

The source overlay uses the Apache-2.0 Swift Runtime Library Exception sources from
[Swift 5.0 CoreMedia](https://github.com/swiftlang/swift/tree/swift-5.0-RELEASE/stdlib/public/SDK/CoreMedia).
The imported call labels and Boolean conversions match Darling's CoreMedia headers.
`CMTimebase.swift` is written for Darling from the public API and the SDK module interface: the `_CMInitTrampoline` and
`_CMTimebaseInitTrampoline` protocols and the `CMTimebase` initializers (`sourceClock:`, `sourceTimebase:` and the
deprecated `master` spellings) over `CMTimebaseCreateWithSourceClock` and `CMTimebaseCreateWithSourceTimebase`.
The prebuilt library remains the fallback for installations built without Swift.

## VideoToolbox

`overlays/VideoToolbox` (`videotoolbox.cmake`) is written for Darling from the macOS 26 SDK's
`VideoToolbox.swiftinterface`, `libswiftVideoToolbox.tbd` and VideoToolbox headers; it exports the 261 arm64 names
of the SDK's .tbd. Swift 6.3.3 does not emit the initializing entry points (`fc`) of the
`VTFrameRateConversionParameters` and `VTLowLatencyFrameInterpolationParameters` convenience initializers (a
convenience initializer in an extension of an Objective-C class), so `FrameProcessor.swift` defines them with
`@_silgen_name`: each sends the initializer's message to the allocated `self` it consumes. Its Clang module (`shims/`) includes Darling's C headers and declares the frame processor classes and
protocols with the SDK's Swift names (`NS_REFINED_FOR_SWIFT` members, `VTFrameRateConversionParameters.SubmissionMode`)
plus `VTRAWProcessingSessionRef` and `VTExtensionPropertiesKey`; it replaces Darling's Objective-C frame processor
headers, which import the refined members unrefined.

- The frame processor refinements (`supportedPixelFormats`, `interpolationPhase`, the parameter initializers,
  `nextFrameCount` and the other optional requirements as optionals, `supportedScaleFactors`) forward to the
  Objective-C members. `VTFrameProcessor.process(parameters:)` wraps `processWithParameters:frameOutputHandler:`;
  without that method, or without CoreVideo's Swift `CVReadOnlyPixelBuffer`, the sequence throws
  `VTFrameProcessorProcessingError`, and an output that matches no destination frame throws
  `VTFrameProcessorInvalidParameterError`. Which destination frame macOS yields for each output, and in what order, is
  not known: the X130 probe on macOS 26.1 threw -19740 before any element. There, `process(parameters:)` on a
  processor whose session was never started aborts the process (SIGABRT from an unrecognized selector on the
  framework's queue); the overlay does not reproduce that crash.
- `VTMotionEstimationSession`, `VTHDRPerFrameMetadataGenerationSession`, `VTRAWProcessingSession`'s initializer,
  `process(frame:)` and `updateParameter(values:)` (`kVTInvalidSessionErr`), and `VTVideoDecoderExtensionProperties`/
  `VTRAWProcessorExtensionProperties` look their C functions and keys up with `dlsym`: Darling does not export them, so
  they throw `kVTCouldNotCreateInstanceErr` or `kVTCouldNotFindExtensionErr` (an `NSError` in `NSOSStatusErrorDomain`,
  the type macOS 26.1 throws; X130). As on macOS 26.1, a motion estimation session with a zero width or height (X130
  probed 0x0) and an HDR session at 0 or fewer frames per second (or NaN) throw `kVTParameterErr`, and a RAW session for a format no processor handles throws
  `kVTCouldNotCreateInstanceErr`.
  `processingParameters` throws `kVTPropertyNotSupportedErr` and `parameters()` finishes at once: turning the C
  parameter dictionaries into `Parameter` values is not implemented.
- `VTDecompressionSessionCreate(allocator:...)` passes no output callback; `VTDecompressionSessionDecodeFrame(_:...)`
  decodes through `VTDecompressionSessionDecodeFrameWithOutputHandler` and always reports nil tagged buffers.
  `VTCompressionSessionEncodeMultiImageFrame` returns `noErr` and its handler then reports -12782 with no sample buffer,
  as a session without multi-image support does on macOS 26.1 (X130). The handler runs on a global queue and
  `infoFlagsOut` gets `.asynchronous`; unlike macOS, `VTCompressionSessionCompleteFrames` does not wait for the handler. Darling's CoreMedia overlay has
  no `CMTaggedBuffer`, so these two declare the tagged buffer arrays as `[Never]` (the same calling convention) under
  the SDK's mangled names (`@_silgen_name`).
- `CVReadOnlyPixelBuffer` is part of CoreVideo.framework's Swift module on macOS, which Darling lacks.
  `CoreVideo.swiftinterface` declares the members the overlay uses and is compiled into the Swift module directory
  (so a module that imports CoreVideo after it is built sees these declarations too); the overlay weak-links the five
  names it binds (`-U` through a clang response file), and `VTMotionEstimationSession.Motion` and
  `VTFrameProcessorFrame.ReadOnlyFrame` values cannot be made until CoreVideo provides them.
- The raw values of `BlockSize` (16, 4) and `HDRFormat` (`dolbyVision` is 1) come from a macOS 26.1 probe (X130).

`tests/videotoolbox_overlay.swift` covers the value types, the frame processor refinements (through test classes,
since Darling's frame processor configurations report unsupported), the multi-image encode status and the failing
session paths. `VTDecompressionSessionDecodeFrame(_:sampleBuffer:...)` is not exercised: it needs encoded sample data.
