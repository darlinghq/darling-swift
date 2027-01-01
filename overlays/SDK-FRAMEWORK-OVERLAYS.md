# Overlays for SDK frameworks

Built by `sdk-frameworks.cmake` (included from the parent CMakeLists.txt): IOKit, CoreAudio, Compression, CoreText, UniformTypeIdentifiers and CoreData (see README.md).

Sources: `apple/swift` tag `swift-5.2.2-RELEASE` (d66af16429153d81a8f5791a6da9d9b3d4b61bc7),
`stdlib/public/Darwin/<Framework>`, unmodified. Swift 5.3 and later removed these directories from apple/swift, so
5.2.2 is the last open-source version; `Dispatch`, `Foundation` and the other base overlays come from 5.4 as
described in README.md. Compression needs the SDK's `Compression` Clang module. AppKit needs the AppKit headers, module map and `AppKit.apinotes` of the main repository's cocotron (the Swift names of the nested types, typed enums and refined functions the overlay uses); its sources are the six files of `stdlib/public/Darwin/AppKit`, plus the additions of newer SDKs written for Darling from the public API documentation (`DiffableSnapshot.swift`, `ViewInvalidating.swift`, `Suggestions.swift`, `Application+HDR.swift`, `PopUpButton.swift`, `MenuItem+AppKit.swift`, `DiffableDataSources.swift`, `AppKitAttributes.swift`); `tests/appkit_*.swift` cover them.

Of the other Swift 5.2.2 overlays many are still shipped as prebuilt binaries; `sdk-frameworks.cmake` builds only
Darling's additions for Accelerate and simd (`overlays/Accelerate`, `overlays/simd`), not the 5.2.2 overlays. Many of
those sources do not compile against Darling's framework headers (Darling has no Metal, AVFoundation, Vision, ... headers),
so `overlays/sdk-arm64/build.sh` builds them from the same 5.2.2 sources against the headers, Clang modules and
`.swiftinterface` files of a macOS SDK (Xcode's; it reads only headers, module maps, `.swiftinterface` and `.tbd` files), links them with lld against
the SDK's `.tbd` files, and writes universal (arm64 and x86_64, see `ARCHS`) dylibs to `$OUT/dylibs`; it does not
change the repository. It does not build Accelerate or simd; modules that import simd are compiled against the SDK's
`simd.swiftinterface`. One change to the 5.2.2 sources: CloudKit's
`CKShare_Participant_Role`-style C type names, renamed by the SDK, are replaced by the nested names. XCTest is not
built: Xcode ships `XCTest.framework` without a `.tbd`, so linking it would read an Apple binary. The script builds
25 overlays for both architectures. Seven of them
are also built by `sdk-frameworks.cmake`; do not install the script's copies of those over the source-built ones, which
would lose: CoreAudio, `AudioChannelLayout` and the `AudioHardware` classes; CoreMedia, the `CMTimebase` initializers and the `Boolean` handling in
`CMTimeRange`; Network, the connection and data transfer reports and the `NWPath` and `NWParameters` changes;
NaturalLanguage, `NLContextualEmbedding`, `StringRanges`, the `NLTagger` and `NLTokenizer` range fixes and the install names; CoreData, Darling's
`NSManagedObjectContext.swift`. For Compression and IOKit nothing is lost. `overlays/sdk-arm64/PROVENANCE.md` has the licence notice.

`CoreText` is not from apple/swift either: `CoreText/CoreText.swift` is written for Darling from the public API. It declares `AttributedString.AdaptiveImageGlyph` (image content, equality, hashing, Codable) and the package-access conversions to and from `CTAdaptiveImageGlyph` under the mangled names macOS exports from CoreText (checked with the SDK's CoreText.tbd: 18 of the 24 AdaptiveImageGlyph names are defined). `contentIdentifier` and `contentDescription` are always empty and `contentType` is `public.heic` (observed on macOS 26.1 with non-glyph data; the content format they read for a real glyph is not documented). Codable is a keyed container with the keys imageContent, contentIdentifier, contentDescription. The AppKit key `AdaptiveImageGlyphAttribute` is not provided (it needs `NSAdaptiveImageGlyph`). The class `CTAdaptiveImageGlyph` itself is CoreText's (darling-cocotron) and is declared for Swift by `CoreText/shims`. `tests/coretext_adaptive_image_glyph.swift` covers it. macOS exports these symbols from CoreText itself, so a CoreText that does not re-export or contain this library does not make them reachable through its install name.

`UniformTypeIdentifiers` is not from apple/swift: `UniformTypeIdentifiers/UniformTypeIdentifiers.swift` is written for Darling from the framework's documented Swift API (UTType, UTTagClass). UTType wraps Darling's Objective-C UTType, which the framework's Clang module and `UniformTypeIdentifiers.apinotes` in the SDK import as `UTTypeReference`. `UTHardwareColor` is opaque (one case, `unknown`; Apple's cases are not public) and exists because CoreDevice binds its metadata, `hashValue` and conformances; `URL` and `NSString` have the methods that append a path component or extension for a type. The other URL extensions, the String and NSItemProvider extensions, `referenceAccessoryURL` and `setDefaultHandler(to:completionHandler:)` are not included. `tests/uniform_type_identifiers.swift` and `tests/uti_hardware_color.swift` cover it. The underscore members CoreDevice also binds (`UTType._deviceModelCode(enclosureColor:)`, `_mac`, `_iPad`, `_iPhone`, `_iPodTouch`, `_appleTV`, `_appleWatch`, `_appleVisionPro`, `_homePod`) are not public API and are not implemented.

Network (`overlays/Network`, 12 files) is the same tag's `stdlib/public/Darwin/Network`, unmodified. It also imports
the shim module `_SwiftNetworkOverlayShims` (`overlays/shims/NetworkOverlayShims.h`, see DARLING-CHANGES.md), and it needs
libnetwork's prototypes for the `nw_*` functions and the Network and Security Clang module maps in the SDK. The C side
is still largely stubs in libnetwork, so the Swift types construct and compile but most operations do nothing yet.
`NWProtocolFramer.swift` is not from apple/swift: it is written for Darling from Apple's public documentation, on top of
the `nw_framer` functions of libnetwork. `tests/network_protocol_framer.swift` covers it.

## CoreMedia

The source overlay uses the Apache-2.0 Swift Runtime Library Exception sources from
[Swift 5.0 CoreMedia](https://github.com/swiftlang/swift/tree/swift-5.0-RELEASE/stdlib/public/SDK/CoreMedia).
The imported call labels and Boolean conversions match Darling's CoreMedia headers.
`CMTimebase.swift` is written for Darling from the public API and the SDK module interface: the `_CMInitTrampoline` and
`_CMTimebaseInitTrampoline` protocols and the `CMTimebase` initializers (`sourceClock:`, `sourceTimebase:` and the
deprecated `master` spellings) over `CMTimebaseCreateWithSourceClock` and `CMTimebaseCreateWithSourceTimebase`.
`CMSampleBuffer.swift`, written for Darling from the public documentation, has the initializers of
`_CMSampleBufferInitTrampoline`, `DataReadiness`, the sample attachments, `numSamples`, `copyPCMData(fromRange:into:)`,
`withAudioBufferList(blockBufferMemoryAllocator:flags:body:)` and `setDataBuffer(fromAudioBufferList:)`. `tests/coremedia_sample_buffer.swift` covers it.
`CMBlockBuffer.swift` is written for Darling from the public documentation: `CMBlockBufferProtocol`, `Slice`, `Flags` and
the initializers of `_CMBlockBufferInitTrampoline`. Unlike macOS, `replaceDataBytes(with:)` does not read past the end of
a source that is shorter than the data. `tests/coremedia_block_buffer.swift` covers it.
`CMFormatDescription.swift`, also written for Darling, has `MediaType`, the stream description, channel layout and magic
cookie of audio, and the initializer from an image buffer. `tests/coremedia_format_description.swift` covers it.
The prebuilt library remains the fallback for installations built without Swift.

## MLCompute

`overlays/MLCompute` (`mlcompute.cmake`) is written for Darling from the macOS 26 SDK's `MLCompute.swiftinterface`,
`libswiftMLCompute.tbd` and MLCompute headers; it exports the arm64 names of the SDK's .tbd. Darling has no MLCompute
framework, so its Clang module (`shims/MLComputeOverlay.h`) is a minimal declaration of only what the Swift API refers
to: the enums it names (`MLCPaddingPolicy` and `MLCPoolingType` refined for Swift), `MLCGraphCompletionHandler`, the two
debug description functions, and the classes with just the `NS_REFINED_FOR_SWIFT` members and completion handler
methods the overlay wraps. It is not a usable MLCompute API and has no `link framework`.

- Every class and function there is `weak_import`, and the link leaves them to dynamic lookup (`-U`), so the library
  loads without MLCompute; its refinements and `debugDescription` need an MLCompute framework loaded in the process.
- `InitializingEntryPoints.swift` exports the initializing entry points (`fc`) of the 26 convenience initializers,
  which the SDK's .tbd lists and the Swift 6.3 compiler does not emit for extensions of Objective-C classes. Each sends
  the Objective-C class factory message to the allocated `self`'s own class, so an allocated subclass instance yields
  that subclass (as observed on macOS, probe X129), releases `self` and returns the factory's object; they name no
  MLCompute class.
- The async `MLCInferenceGraph.execute` and `MLCTrainingGraph.executeForward`/`executeGradient`/
  `executeOptimizerUpdate` resume when the completion handler runs, throwing its error if it has one, and ignore the
  Objective-C method's `BOOL`. Observed on macOS 26.1 (probe X126): every call observed to return `NO` (a graph not
  compiled yet, an unknown input name) also calls the handler exactly once with an `NSError` (domain
  `com.apple.coreml.foundation`, code 1), which the async wrappers throw; none hang, and `executeGradient`/
  `executeOptimizerUpdate` with no prior step return 0.0. `executeForward` with no input data on a compiled
  graph raises `NSRangeException` from the Objective-C call (the handler is not called), which ends the process.

`tests/mlcompute_overlay.swift` covers the exports and the Swift enums, and the descriptor and layer round trips when
an MLCompute framework is loaded.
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

The `AudioHardware` classes of CoreAudio (`CoreAudio/AudioHardware.swift`) are written for Darling from the public API
documentation, on top of the C HAL. Not there yet: `AudioHardwareControl`, `AudioHardwareTap`, `AudioHardwareProcess`,
`AudioHardwareBox` and `AudioHardwarePlugin` with the members that use them, the sub-devices, active sub-devices,
sub-taps, composition and clock source of an aggregate device, `clock` and `setClock` of a device (Darling's devices
do not have the property), `powerHint` and `workgroup`. `makeAggregateDevice` throws the HAL's error, as Darling's HAL
has no aggregate devices.
