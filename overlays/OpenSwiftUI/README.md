# SwiftUI from OpenSwiftUI (design, not built by CMake yet)

Darling ships no SwiftUI. [OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) is an open source reimplementation of it. Compiled as one Swift module named `SwiftUI` and installed as `/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI`, it exports the mangled symbols apps bind (a Swift symbol name is the declared API plus the module name, so the module name is the whole trick). This file records a build that works by hand, and what a CMake option would have to do. **Nothing here is wired into the build, and no option exists yet.**

## What was measured

GoPro Player (a macOS 26 arm64 app, 148 `SwiftUI` symbols imported; all 148 are exported by the new framework) in a private Darling prefix, before and after replacing the hand-assembled SwiftUI and the Swift overlays from this repository's master:

| | before | after |
|---|---|---|
| distinct unresolved imports (dyld missing-symbol log), whole process | 465 | 60 |
| of which imported by `SwiftUI` itself | 310 (275 `FormatStyle`) | 8 |
| of which imported by the app's own `SwiftUI` binds | 7 (`DragGesture`, `Log.runtimeIssues`) | 0 |

`DragGesture` is newer than the OpenSwiftUI tree the first build used; `Log.runtimeIssues` has to be the `OSLog` getter, not swift-log's `Logger` one. The remaining 8 `SwiftUI` imports are private names Darling lacks (`_CALayerGetSuperlayer`, `CATransactionCompletionItem`, `_CFCalendarGetUnitsFromDateFormat`, `_CFDateFormatterCreateSkeletonFromTemplate`, four CoreText font constants); the hand-built flat shim used to supply placeholders for them and is gone. The rest of the 60 are other frameworks (AVFoundation, CoreImage, StoreKit, CoreMedia constants). The app ran a 10 minute soak without a crash.

## Sources, pinned

All by commit. Forks are named where the commit is not on the upstream default branch.

| Project | Commit | Where |
|---|---|---|
| OpenSwiftUI | `da4c85c862f2da58bd9ad807d1f964e24764ddc9` | `cristim/OpenSwiftUI`, branch `darling-swiftui-gopro-20261201` (upstream base `0f791a97`, plus the AppZapper/GoPro ABI work, plus `DragGesture` taken from upstream `4a8e9bd7`) |
| OpenAttributeGraph | `d9d17c7` | `cristim/OpenAttributeGraph`, branch `darling-network-guard-20261201` (upstream `1d8e7623` plus the Darling commits) |
| OpenRenderBox | `385781d395b25acd4a99921aa60e7aec35a2fd48` | `cristim/OpenRenderBox`, branch `darling-orb-shimscxx` |
| OpenObservation | `51c52f318eb3278b1eaa8b724f50d1af9f9f8bae` | `OpenSwiftUIProject/OpenObservation` |
| OpenCoreGraphics | `df5ab4c4dcd0afc8fde978f6a0ad5228bb8aee17` | `OpenSwiftUIProject/OpenCoreGraphics` |
| swift-log | `9c6fb14227f55d8f711ce3847dc2f419fb0ecacb` (1.15.1) | `apple/swift-log` |

The forks carry Darling adaptations the upstream maintainer declined (older libc++, SDK gaps). They should not go upstream; this is the reason the build wants its own pins.

## How the build works

1. **Overlays first.** Build this repository's overlays (`DARLING_SWIFT` toolchain) and use the module directory CMake writes (`swift-overlay-modules/<arch>`) as the import path. `Foundation` (FormatStyle), `Combine` (CombineLatest), `CoreGraphics`, `AppKit`, `CoreText`, `UniformTypeIdentifiers` and `Symbols` all come from here. `AppKit`, `CoreText` and `UniformTypeIdentifiers` must be rebuilt with Foundation: an older build of them imports Foundation symbols from the Foundation framework instead of `libswiftFoundation`, so the new `FormatStyle` symbols never reach them.
2. **Dependencies as modules and dylibs.** OpenAttributeGraph, OpenRenderBox (with its `OpenRenderBoxShims` Swift module), OpenObservation, OpenCoreGraphics' shims and swift-log are compiled with the same toolchain, the Darling SDK and the overlay modules, then linked as `libOpenAttributeGraph.dylib`, `libOpenRenderBox.dylib`, `libOpenObservation.dylib` and `libLogging.dylib` with `-undefined error` (every symbol resolves; nothing is placeholder). The runtime loads them with `DYLD_INSERT_LIBRARIES` because SwiftUI is linked flat.
3. **Stage as one module.** `Darling/stage-as-swiftui.py` copies `OpenSwiftUICore` and `OpenSwiftUI` into one tree (dropping `import OpenSwiftUICore`, requalifying `OpenSwiftUI.X` as `SwiftUI.X`, renaming five duplicate file names). `Darling/stage-spi.sh` applies header patches to the SPI shims, and `Darling/adapt-stage.py` makes the source edits Darling's SDK needs (each asserts its anchor, so drift fails loudly).
4. **Compile** the 890-odd Swift files as `-module-name SwiftUI -module-abi-name SwiftUI -enable-library-evolution`, whole module, with the SPI C and Objective-C shims (51 files) compiled by clang against the same SDK.
5. **Link** with Darling's ld64: `-dylib -flat_namespace -undefined suppress -ignore_auto_link`, install name as above, the seventeen system dylibs listed explicitly. Roughly 37 MB.

Memory: the Swift compile is the heavy step (two frontends in batch mode, about 4 GB virtual each). Wall time on an 8-core arm64 host was a few minutes per full compile.

## What a CMake option would need

- A default-**OFF** option (for example `DARLING_OPENSWIFTUI`) that fails configure unless the six pinned checkouts are given (`*_SOURCE_DIR`, as `SWIFT_FOUNDATION_SOURCE_DIR` already works), the same way the CryptoKit overlay does.
- A custom target per step above on top of `add_darling_swift_library`/`add_darling_swift_object`; the stage and adapt scripts live in the OpenSwiftUI fork and would be invoked from CMake, not copied.
- No LFS objects are involved: nothing here adds a binary to this repository.
- Darling-side prerequisites that this build found and that are being sent separately: `NS_NOESCAPE` on the AppKit animation block, AppKit nullability fixes (`windowNibName`, `NSViewController.view`, `NSImage` CGImage ownership, `NSFontDescriptor` attribute names), Swift names for four Foundation formatters, `CGPathGetNumberOfElements` and friends, and the `Symbols` protocol.

## Questions for the maintainers

1. Is an in-tree opt-in target for SwiftUI acceptable at all, or should this live in a separate repository that consumes the overlays?
2. If in tree: are forks pinned by commit acceptable for the Open* projects, given that upstream will not take the Darling adaptations?
3. `Log.runtimeIssues` is exported by a `@_silgen_name` function so that the `OSLog` getter name exists next to swift-log's. Would you rather the build use the `os` overlay's `Logger` and drop swift-log? That needs `Logger.log(level:_:)` and `Logger.info(_:privacy:)` in the `os` overlay.

Not verified here: x86_64, any app other than GoPro Player, rendering of text-heavy views.
