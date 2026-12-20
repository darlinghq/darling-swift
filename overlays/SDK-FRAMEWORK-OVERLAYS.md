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
