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

- `OpenSwiftUI/0001` to `0003`, `0008`: build against Darling's SDK and fix AppKit rendering found by running an application.
- `OpenSwiftUI/0002`: spell hand-written mangled names with the ABI module `SwiftUI`.
- `OpenSwiftUI/0004` to `0007`: SwiftUI API that applications bind and this OpenSwiftUI revision lacks (`allowsHitTesting`, `contentShape`, mask and blend effects, button styles, `Toggle` titles, an AppKit `TextField`, gradient layouts, hover, `accessibilityHidden`, the symbol-effect content transition). Upstream has since added some of it; a later pin would drop those patches.
- `OpenSwiftUI/0009`: `DragGesture`, the files of upstream `4a8e9bd7`, which is newer than the pin.
- `OpenAttributeGraph/0001` to `0003`, `OpenRenderBox/0001` and `0002`: compile out what needs API Darling's overlays lack, and use older libc++ spellings.

The tree that results from the pins and patches is the one the framework was first built and run from.

## Test

`overlays/tests/openswiftui_sources.sh` fetches into a scratch directory and checks the commits, one marker per patch, that a second run fetches nothing, and that a pin that is not a commit is refused. It needs network access to GitHub (about 100 MB).

## Staging

OpenSwiftUI is two Swift targets, `OpenSwiftUICore` and `OpenSwiftUI`, but a name an application binds mentions one module, `SwiftUI`. `stage/` turns the patched checkout into the tree that is compiled as that one module:

1. `stage-as-swiftui.py` copies both targets into one tree, drops `import OpenSwiftUICore`, requalifies `OpenSwiftUI.X` and `OpenSwiftUICore.X` as `SwiftUI.X`, drops the aliases that would name themselves, and renames the five files whose names occur in both targets.
2. `stage-spi.sh` copies `Sources/OpenSwiftUI_SPI` and applies `stage/spi-patches` (header clashes between the SPI shims and Darling's AppKit and QuartzCore). A patch applies without fuzz, and a failure removes the staged copy.
3. `adapt-stage.py` makes the source edits Darling's SDK needs. Each edit asserts its anchor, so a drifted tree fails instead of compiling something else. It also adds the one function that exports `Log.runtimeIssues` under the name applications bind (the `OSLog` getter); the file it replaces is OpenSwiftUI's `swift-log` one.

`tests/openswiftui_stage.sh` runs the three steps on freshly fetched sources and checks the result, and that a drifted anchor and a header that does not match a patch are refused.
