# SwiftUI from OpenSwiftUI

Darling has no SwiftUI. [OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) (MIT) is an open source reimplementation. Compiled as one Swift module named `SwiftUI`, it exports the mangled names that applications bind, because a Swift symbol name is the declared API plus the module name. This directory holds what is needed to build it here.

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

`cmake -DOPENSWIFTUI_DEST=<directory> -P fetch-sources.cmake` checks each one out at its commit, refuses a checkout that is not that commit, and applies `patches/<project>/*.patch` in file name order. A patch that does not apply stops the fetch. Each source ends up in `<directory>/<project>-<commit>-<patch hash>`, so changing a pin or a patch gives a new directory and overwrites nothing (old directories stay until someone removes them, about 100 MB per move of the pins; an interrupted fetch leaves a `<name>.partial.<random>` that nothing removes). A directory that is complete is checked to be the pinned commit and used without git or network access; its files are not hashed, so do not keep a cache in a directory that others can write. Two fetches into one directory at once are safe.

To move a pin, change the commit in `pins.cmake`, run the fetch and `tests/openswiftui_sources.sh`, and drop the patches that the new commit contains.

## Patches

Upstream did not take the Darling adaptations (its maintainer asked for the SDK, not the library, to change), so they are carried here. Each patch file starts with its reason.

- `OpenSwiftUI/0001` to `0003`, `0008`, `0010`: build against Darling's SDK and overlays, and fix AppKit rendering found by running an application.
- `OpenSwiftUI/0002`: spell hand-written mangled names with the ABI module `SwiftUI`.
- `OpenSwiftUI/0004` to `0007`: SwiftUI API that applications bind and this OpenSwiftUI revision lacks (`allowsHitTesting`, `contentShape`, mask and blend effects, button styles, `Toggle` titles, an AppKit `TextField`, gradient layouts, hover, `accessibilityHidden`, the symbol-effect content transition). Upstream has since added some of it; a later pin would drop those patches.
- `OpenSwiftUI/0011`, `0012`: the SPI headers take the definitions of Darling's AppKit and QuartzCore where it has them (an ODR clash otherwise).
- `OpenSwiftUI/0009`: `DragGesture`, the files of upstream `4a8e9bd7`, which is newer than the pin.
- `OpenAttributeGraph/0001`, `0002`: compile out what needs API Darling's overlays lack (`archiveJSON`, the Network debug client).
- `OpenAttributeGraph/0003` to `0005`: the graph context (values stored in the graph, rules evaluated, weak, indirect and offset attributes forwarded, callback closures retained), which is a set of TODO stubs upstream, including two fixes found by running an application: an indirect attribute evaluates its dependency before it is read (no `AnyGesture` ran before), and `@State`, `@Environment` and `@Binding` fields of a view are found (`OAGTypeApplyFields2` finds nothing).
- `OpenAttributeGraph/0006`: `OAGGraphSetValue` no longer notifies invalidation, which with the fields installed made an endless chain of empty transactions at 100% CPU.
- `OpenSwiftUI/0013`, `0014`: **Darling-specific stand-ins that make `Button` and `Slider` behave beyond what upstream implements** (a tap on a `Button`'s label runs its action; the system slider style is an `NSSlider`), until upstream has them.
- `OpenRenderBox/0001`: the public CoreGraphics path API instead of three private functions that Darling's CoreGraphics gets with darling-cocotron#1125; it can go once Darling's pin of cocotron has that.

Two earlier patches (`std::countr_zero` and `std::optional` for an older libc++) are gone: Darling's libc++ has both now.

The patched `Sources/` are what the framework was first built and run from.

## Test

`overlays/tests/openswiftui_sources.sh` fetches into a scratch directory and checks the commits, that every patch is applied and changes something the pin does not have (`openswiftui_patch_check.py`), that a second run fetches nothing, that a pin that is not a commit is refused, and that a complete directory is used without network access. It needs network access to GitHub (about 100 MB).

## Staging

OpenSwiftUI is two Swift targets, `OpenSwiftUICore` and `OpenSwiftUI`, but a name an application binds mentions one module, `SwiftUI`. `stage/stage-as-swiftui.py` turns the patched checkout into the tree that is compiled as that one module: it copies both targets into one tree, drops `import OpenSwiftUICore`, requalifies `OpenSwiftUI.X` and `OpenSwiftUICore.X` as `SwiftUI.X`, drops the aliases that would name themselves, and renames the five files whose names occur in both targets. swiftc rejects two files with one base name in a module, so two files that would end up under one are an error, whatever order the file system lists them in.

Every other change, the SPI headers and the source edits Darling's SDK needs (and the function that exports `Log.runtimeIssues` under the `OSLog` getter name applications bind), is a patch of the checkout (`patches/OpenSwiftUI/0010` to `0012`).

`tests/openswiftui_stage.sh` runs the step on freshly fetched sources and checks the result, that a self alias is dropped, and that two files staged under one base name are refused.
