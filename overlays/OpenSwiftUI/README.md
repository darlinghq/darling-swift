# SwiftUI from OpenSwiftUI

Darling has no SwiftUI. [OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) (MIT) is an open source reimplementation. Compiled as one Swift module named `SwiftUI`, it exports the mangled names that applications bind, because a Swift symbol name is the declared API plus the module name. This directory holds what is needed to build it here. It is opt-in: nothing in it is part of a default build.

## Sources

`pins.cmake` names, by commit, everything the framework is built from. All commits are on the default branches of the upstream projects; no personal fork is needed.

| Project | Commit | Licence | Used as |
|---|---|---|---|
| [OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) | `0f791a97` | MIT | patched, `patches/OpenSwiftUI` |
| [OpenAttributeGraph](https://github.com/OpenSwiftUIProject/OpenAttributeGraph) | `1d8e7623` | MIT | patched, `patches/OpenAttributeGraph` |
| [OpenRenderBox](https://github.com/OpenSwiftUIProject/OpenRenderBox) | `ab24fe2b` | MIT | patched, `patches/OpenRenderBox` |
| [OpenObservation](https://github.com/OpenSwiftUIProject/OpenObservation) | `51c52f31` | MIT | as it is |
| [OpenCoreGraphics](https://github.com/OpenSwiftUIProject/OpenCoreGraphics) | `df5ab4c4` | MIT | as it is (two shim modules) |
| [swift-log](https://github.com/apple/swift-log) | `9c6fb142` (1.15.1) | Apache-2.0 | as it is |
| [swift](https://github.com/swiftlang/swift) | `064859e4` (swift-6.3.3-RELEASE) | Apache-2.0 | the runtime's C++ headers only (sparse checkout) |

`cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake` checks each one out at its commit, refuses a checkout that is not that commit, and applies `patches/<project>/*.patch` in file name order. A patch that does not apply stops the fetch. Each source ends up in `<directory>/<project>-<commit>-<patch hash>`, so changing a pin or a patch gives a new directory and overwrites nothing.

To move a pin, change the commit in `pins.cmake`, run the fetch and `tests/openswiftui_sources.sh`, and drop the patches that the new commit contains.

## Patches

Upstream did not take the Darling adaptations (its maintainer asked for the SDK, not the library, to change), so they are carried here. Each patch file starts with its reason.

- `OpenSwiftUI/0001` to `0003`, `0008`, `0010`: build against Darling's SDK and overlays, and fix AppKit rendering found by running an application.
- `OpenSwiftUI/0002`: spell hand-written mangled names with the ABI module `SwiftUI`.
- `OpenSwiftUI/0004` to `0007`: SwiftUI API that applications bind and this OpenSwiftUI revision lacks (`allowsHitTesting`, `contentShape`, mask and blend effects, button styles, `Toggle` titles, an AppKit `TextField`, gradient layouts, hover, `accessibilityHidden`, the symbol-effect content transition). Upstream has since added some of it; a later pin would drop those patches.
- `OpenSwiftUI/0009`: `DragGesture`, the files of upstream `4a8e9bd7`, which is newer than the pin.
- `OpenAttributeGraph/0001`, `0002`: compile out what needs API Darling's overlays lack (`archiveJSON`, the Network debug client).
- `OpenRenderBox/0001`: the public CoreGraphics path API instead of three private functions that Darling's CoreGraphics gets with darling-cocotron#1125; it can go once Darling's pin of cocotron has that.

Two earlier patches (`std::countr_zero` and `std::optional` for an older libc++) are gone: Darling's libc++ has both now.

The patched `Sources/` are what the framework was first built and run from.

## Test

`overlays/tests/openswiftui_sources.sh` fetches into a scratch directory and checks the commits, that every patch is applied and changes something the pin does not have (`openswiftui_patch_check.py`), that a second run fetches nothing, that a pin that is not a commit is refused, and that a complete directory is used without network access. It needs network access to GitHub (about 100 MB).

## Staging

OpenSwiftUI is two Swift targets, `OpenSwiftUICore` and `OpenSwiftUI`, but a name an application binds mentions one module, `SwiftUI`. `stage/` turns the patched checkout into the tree that is compiled as that one module:

1. `stage-as-swiftui.py` copies both targets into one tree, drops `import OpenSwiftUICore`, requalifies `OpenSwiftUI.X` and `OpenSwiftUICore.X` as `SwiftUI.X`, drops the aliases that would name themselves, and renames the five files whose names occur in both targets. Two files that would end up under one name are an error.
2. `stage-spi.sh` copies `Sources/OpenSwiftUI_SPI` and applies `stage/spi-patches` (header clashes between the SPI shims and Darling's AppKit and QuartzCore). A patch applies without fuzz, and a failure removes the staged copy.

The source edits Darling's SDK needs (and the function that exports `Log.runtimeIssues` under the `OSLog` getter name applications bind) are `patches/OpenSwiftUI/0010`, like the other changes to the sources.

`tests/openswiftui_stage.sh` runs both steps on freshly fetched sources and checks the result, and that a header that does not match a patch and two files staged under one name are refused.

## Building

```
cmake ... -DDARLING_BUILD_OPENSWIFTUI=ON -DTARGET_x86_64=OFF
ninja openswiftui
```

The option is OFF by default and, when it is OFF, changes nothing: the generated `build.ninja` and the target list are the same. When it is ON, configuring fetches the sources into the build directory (or uses `-DOPENSWIFTUI_SOURCES_DIR=<directory>`, a directory made by `fetch-sources.cmake`, for a host without network access), stages them, and adds:

| Target | Output | Installed in |
|---|---|---|
| `swiftSwiftUI` | `SwiftUI.framework`, module `SwiftUI`, install name `/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI` | `libexec/darling/System/Library/Frameworks` |
| `OpenSwiftUILogging`, `OpenSwiftUIObservation`, `OpenSwiftUIAttributeGraph`, `OpenSwiftUIRenderBox` | `libLogging.dylib`, `libOpenObservation.dylib`, `libOpenAttributeGraph.dylib`, `libOpenRenderBox.dylib` | `libexec/darling/usr/lib` |
| `openswiftui` | all of the above | |

It uses the Swift toolchain and the overlay modules that the other overlays use (`swift-overlay-modules/arm64`), so `SWIFT_TOOLCHAIN` has to be set as for them, and the AppKit, CoreText, UniformTypeIdentifiers, Symbols and Combine overlays are built first. The Swift compile of the 894 staged files, with `-Onone`, is the longest step of this option. Only the arm64 slice is supported: the option refuses to configure with another.

The framework is linked flat. An application that binds it needs the four libraries inserted, `DYLD_INSERT_LIBRARIES=/usr/lib/libLogging.dylib:/usr/lib/libOpenObservation.dylib:/usr/lib/libOpenRenderBox.dylib:/usr/lib/libOpenAttributeGraph.dylib`, as it would for any library that provides names the application imports. ld64 reads every library a flat link names, and everything those re-export, by install name, and a build tree is not a sysroot, so the frameworks that the overlays depend on (CoreGraphics, CoreText, QuartzCore, AppKit, UniformTypeIdentifiers, Security) are linked as empty stubs with the right install name; dyld loads the real ones through them.

Eight names that the framework imports do not exist in Darling yet: `_CALayerGetSuperlayer`, the class `CATransactionCompletionItem`, `__CFCalendarGetUnitsFromDateFormat`, `__CFDateFormatterCreateSkeletonFromTemplate` and four CoreText constants (`kCTFontWidthCompressed`, `kCTUIFontTextStyleCaption3`, `kCTUIFontTextStyleExtraLargeTitle`, `kCTUIFontTextStyleExtraLargeTitle2`). They are not stubbed here: dyld refuses to load the framework unless it is run with `DARLING_DYLD_COLLECT_MISSING=<file>`, which binds missing names to traps and lists them. Using one of the functions traps.

`tests/swiftui_smoke.swift` makes a `View` and a `DragGesture` and reads them back, in a guest.
