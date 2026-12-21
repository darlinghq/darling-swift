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

## CloudKit

`CloudKit` is the 13 `.swift` files of `stdlib/public/Darwin/CloudKit` at the tag above (Apache License 2.0 with Runtime
Library Exception; the file headers are kept). It is built only when the main repository lists `CloudKit` in
`DARLING_SWIFT_SDK_OVERLAYS` and the CoreLocation overlay is a target; without the latter the configuration warns and
keeps the prebuilt. It compiles against Darling's CloudKit headers, which declare the C types under the names 5.2.2
uses (`CKShare_Participant_Role` and the others, by `NS_SWIFT_NAME`), so none needs renaming. The edits, each marked
`Darling:` in the source, are all inside bodies and leave the exported names as the declarations give them:

| File | Edit | Reason |
|---|---|---|
| `CKRecordValue.swift`, `fromObjcRecordValue` of `Int`, `UInt`, `Int8`, `UInt8`, `Int16`, `UInt16`, `Int32`, `UInt32`, `Int64`, `UInt64` | `intValue`, `uintValue`, `int8Value`, ... `uint64Value` become `integerValue`, `unsignedIntegerValue`, `charValue`, `unsignedCharValue`, `shortValue`, `unsignedShortValue`, `intValue`, `unsignedIntValue`, `longLongValue`, `unsignedLongLongValue` | Darling's Foundation does not give `NSNumber` the sized Swift accessors, and its `intValue` is `Int32` |
| `CKRecordValue.swift`, `NSNumber.swiftNativeValue()` | `int64Value` becomes `longLongValue` | the same |
| `CKRecordValue.swift`, `Array.objcRecordValue()` | `NSMutableArray()` is force unwrapped | Darling's `init` imports as optional |
| `TypealiasStrings.swift`, the getters of `modifySubscriptionsCompletionBlock` and `fetchSubscriptionCompletionBlock` | the stored block is wrapped in one that converts the error to `NSError?` | Darling's headers declare these blocks with a parameter that imports as `NSError?`, not `Error?` |

A getter of one of the two completion blocks therefore returns a new closure each time.
`tests/cloudkit.swift` covers record values of every number type, the `CKError` accessors, identifiers and the two
blocks, without a server or an account. `tests/cloudkit.exports` lists the exports for `tests/exact_exports.py`.
