# SwiftUI from OpenSwiftUI

Darling has no SwiftUI. [OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) (MIT) is an open source reimplementation. Compiled as one Swift module named `SwiftUI`, it exports the mangled names that applications bind, because a Swift symbol name is the declared API plus the module name. This directory holds what is needed to build it here.

As on macOS 15, the result is two frameworks: `SwiftUICore`, and `SwiftUI`, which re-exports it. The module is compiled
once and only linked apart: the objects of `OpenSwiftUICore`, `OpenSwiftUI_SPI` and the files of
`core-link-sources.txt` make `SwiftUICore`, the others `SwiftUI`. Compiling two modules would change the names of conformances and extensions that cross them, which programs
bind. After the link `check-exports.py` fails the build if a name is missing from both frameworks, if `SwiftUICore` needs
`SwiftUI`, or if a name of `required-exports.txt` is gone.

## Sources

Nothing is downloaded by the build. Every source is a git submodule of Darling under `src/external`, a repository of the darlinghq organisation. In each of them the branch `main` is the upstream history and the branch `master` is what Darling builds: the upstream commit named below, with Darling's changes as commits on top (what used to be patch files). The submodule pointers in Darling are the pins, so a new upstream revision is a merge of upstream `main` into `master` and a pointer bump.

| Submodule (`src/external/...`) | Upstream | `master` is | Licence | Darling's commits |
|---|---|---|---|---|
| `OpenSwiftUI` | [OpenSwiftUIProject/OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) | upstream `0f791a97` + 22 commits | MIT | yes |
| `OpenAttributeGraph` | [OpenSwiftUIProject/OpenAttributeGraph](https://github.com/OpenSwiftUIProject/OpenAttributeGraph) | upstream `1d8e7623` + 7 commits | MIT | yes |
| `OpenRenderBox` | [OpenSwiftUIProject/OpenRenderBox](https://github.com/OpenSwiftUIProject/OpenRenderBox) | upstream `ab24fe2b` + 2 commits | MIT | yes |
| `OpenObservation` | [OpenSwiftUIProject/OpenObservation](https://github.com/OpenSwiftUIProject/OpenObservation) | upstream `51c52f31` | MIT | none |
| `OpenCoreGraphics` | [OpenSwiftUIProject/OpenCoreGraphics](https://github.com/OpenSwiftUIProject/OpenCoreGraphics) | upstream `df5ab4c4` (two shim modules) | MIT | none |
| `swift-log` | [apple/swift-log](https://github.com/apple/swift-log) | upstream `9c6fb142` (1.15.1) | Apache-2.0 | none |
| `swift-runtime-headers` | [swiftlang/swift](https://github.com/swiftlang/swift), tag `swift-6.3.3-RELEASE` (`064859e4`) | a subset of the runtime's C++ headers (its README lists the paths) | Apache-2.0 with the Runtime Library Exception | none |

`swift-runtime-headers` is not a fork: the Swift toolchain on the build host is for Linux and has none of the runtime headers that OpenAttributeGraph and OpenRenderBox include, and the whole of `swiftlang/swift` is far larger than the few directories that are used.

A checkout that lacks any of them (`git submodule update --init --jobs 8 src/external/OpenSwiftUI ...`) leaves SwiftUI out of an `AUTO` build, with a message that names the missing paths.

## Darling's changes

Upstream did not take the Darling adaptations (its maintainer asked for the SDK, not the library, to change), so they are carried as commits on `master` of the submodules. A commit message gives the reason. The numbers below are the order of those commits in each repository (`git log --reverse <upstream commit>..master`), which is the order the patch files had, so `OpenSwiftUI/0013` is the 13th commit after the upstream one.

- `OpenSwiftUI/0001` to `0003`, `0008`, `0010`: build against Darling's SDK and overlays, and fix AppKit rendering found by running an application.
- `OpenSwiftUI/0002`: spell hand-written mangled names with the ABI module `SwiftUI`.
- `OpenSwiftUI/0004` to `0007`: SwiftUI API that applications bind and this OpenSwiftUI revision lacks (`allowsHitTesting`, `contentShape`, mask and blend effects, button styles, `Toggle` titles, an AppKit `TextField`, gradient layouts, hover, `accessibilityHidden`, the symbol-effect content transition). Upstream has since added some of it; a later pin would drop those patches.
- `OpenSwiftUI/0011`, `0012`: the SPI headers take the definitions of Darling's AppKit and QuartzCore where it has them (an ODR clash otherwise).
- `OpenSwiftUI/0009`: `DragGesture`, the files of upstream `4a8e9bd7`, which is newer than the pin.
- `OpenAttributeGraph/0001`, `0002`: compile out what needs API Darling's overlays lack (`archiveJSON`, the Network debug client).
- `OpenAttributeGraph/0003` to `0005`: the graph context (values stored in the graph, rules evaluated, weak, indirect and offset attributes forwarded, callback closures retained), which is a set of TODO stubs upstream, including two fixes found by running an application: an indirect attribute evaluates its dependency before it is read (no `AnyGesture` ran before), and `@State`, `@Environment` and `@Binding` fields of a view are found (`OAGTypeApplyFields2` finds nothing).
- `OpenAttributeGraph/0006`: `OAGGraphSetValue` no longer notifies invalidation, which with the fields installed made an endless chain of empty transactions at 100% CPU.
- `OpenSwiftUI/0013`, `0014`: **Darling-specific stand-ins that make `Button` and `Slider` behave beyond what upstream implements** (a tap on a `Button`'s label runs its action; the system slider style is an `NSSlider`), until upstream has them.
- `OpenAttributeGraph/0007`: a rule attribute is evaluated by its first read even if a value was set on it before. The conditional views (`Optional`, `_ConditionalContent`) make their child view a rule (`UnwrapConditional`) and assign its initial value, so the rule never ran and never registered its inputs: every view inside an `if` kept the value of the first update after a `@State` change.
- `OpenSwiftUI/0015`: **a Darling-specific stand-in for what upstream's macOS `Toggle` does not do**: it set the target of its `NSSwitch` but not the action, so flipping the switch never wrote the binding.
- `OpenSwiftUI/0016`: **a Darling-specific stand-in that upstream does not carry.** `LinearGradient` and `RadialGradient` fill with all their stops (they resolved to the first stop's colour); the shape layer draws them with Core Graphics. Test expectation: a `Rectangle` and a `Circle` filled with a three-stop `LinearGradient` and a two-stop `RadialGradient` show the first stop at one end, the last at the other and the middle stop between (pixels compared in a guest); a `RoundedRectangle` filled with a `LinearGradient` shows the gradient and leaves the corners outside its radius unpainted.
- `OpenSwiftUI/0017`: a `Text` wraps its lines at the proposed width and truncates only the last line that is kept (the line limit, or the proposed height): the `NSStringDrawingContext` has `wrapsForTruncationMode` set, as a paragraph style whose line break mode is a truncating one otherwise makes one truncated line. `multilineTextAlignment` (the paragraph style's `horizontalAlignment`), `.lineLimit` (the context's `maximumNumberOfLines`) and head, middle and tail truncation are AppKit's (darling-cocotron and the UIFoundation of darlinghq/darling; this needs the changes of those two repositories in the pins). Test expectation: `.lineLimit(2)` on a long `Text` is two lines high and ends in an ellipsis, `.lineLimit(nil)` wraps fully, and lines align leading, centred or trailing.
- `OpenRenderBox/0002`: `ORBPathRetain` and `ORBPathRelease` passed a stack copy of the path to the callbacks instead of its storage (every `ORBPathRelease` of a path made by `ORBPathMakeRoundedRect` or `ORBPathMakeEllipse` stopped the program), and `ORBPathCopyCGPath` returned no path; the first is what crashed a gradient-filled `RoundedRectangle`.
- `OpenSwiftUI/0018`: **Darling-specific: `_TaskModifier2` and `_TaskValueModifier2`**, the types an application built with the macOS 26.4 SDK constructs for `.task(name:executorPreference:priority:)`; upstream has only `_TaskModifier` and `_TaskValueModifier`. Without them such an application calls a null metadata accessor.
- `OpenSwiftUI/0019`: **Darling-specific stand-in: `Path` editing, `forEach` and `strokedPath`** (upstream stops the program in them) through a `CGMutablePath`.
- `OpenSwiftUI/0020`: **Darling-specific stand-in: the paths of the inset `RoundedRectangle`, `UnevenRoundedRectangle`, `Capsule`, `Ellipse` and `Circle`** (what `strokeBorder` uses; upstream stops the program).
- `OpenSwiftUI/0021`: **Darling-specific stand-in: `Path(roundedRect:cornerRadii:style:)` and `Path.addRoundedRect(in:cornerRadii:style:transform:)`** (the path of `UnevenRoundedRectangle` and its inset; upstream stops the program), with circular corners and the system framework's reduction of radii that do not fit.
- `OpenSwiftUI/0022`: **Darling-specific: `_TaskModifier2` and `_TaskValueModifier2` build their view like `_TaskModifier` and `_TaskValueModifier`**, so that the three modifier requirements (`_makeView`, `_makeViewList`, `_viewListCount`) that the system framework exports for them are exported too.
- `OpenRenderBox/0001`: the public CoreGraphics path API instead of three private functions that Darling's CoreGraphics gets with darling-cocotron#1125; it can go once Darling's pin of cocotron has that.

Two earlier changes (`std::countr_zero` and `std::optional` for an older libc++) are gone: Darling's libc++ has both now.

The changed `Sources/` are what the framework was first built and run from.

## Staging

OpenSwiftUI is two Swift targets, `OpenSwiftUICore` and `OpenSwiftUI`, but a name an application binds mentions one module, `SwiftUI`. `stage/stage-as-swiftui.py` turns the patched checkout into the tree that is compiled as that one module: it copies both targets into one tree, drops `import OpenSwiftUICore`, requalifies `OpenSwiftUI.X` and `OpenSwiftUICore.X` as `SwiftUI.X`, drops the aliases that would name themselves, turns `#if canImport(Accessibility)` into `#if false` (SwiftUI is not built after Darling's Accessibility module or linked to it), and renames the five files whose names occur in both targets. swiftc rejects two files with one base name in a module, so two files that would end up under one are an error, whatever order the file system lists them in.

`stage/stage-as-attributegraph.py` does the same for OpenAttributeGraph, which becomes Apple's private `AttributeGraph.framework`: applications, and the SwiftUI they were built against, bind `AG*` names and the module `AttributeGraph`. The sources keep their `OAG` names, so that upstream merges stay easy, and the staged copy has `OAG` as `AG` (identifiers, file names, the C++ namespace) and `OpenAttributeGraph` as `AttributeGraph` (the module, include paths). The macros (`OPENATTRIBUTEGRAPH...`) and the Clang module `OpenAttributeGraphCxx`, which is in no symbol, keep their names. `OpenAttributeGraphShims`, which OpenSwiftUI imports, is not staged: it is compiled with `OPENATTRIBUTEGRAPH_ATTRIBUTEGRAPH`, upstream's adapter for a module named `AttributeGraph`, and linked into SwiftUI. A name that the sources already have, two files under one path, or an `OAG` that no rule renames is an error.

Every other change, the SPI headers and the source edits Darling's SDK needs (and the function that exports `Log.runtimeIssues` under the `OSLog` getter name applications bind), is a Darling commit of the OpenSwiftUI checkout (`OpenSwiftUI/0010` to `0012`).

`tests/openswiftui_stage.sh` runs both steps on the submodules and checks the results, that a self alias is dropped, that a condition on Accessibility is turned off or refused, that two files staged under one base name are refused, and that the AttributeGraph step refuses a name collision.

## What AttributeGraph.framework does not have

It has the names of the sources under Apple's spelling, at the 2024 API level of OpenAttributeGraph. Of the 778 names that Apple's library (7.0.80) exports, 128 are missing: a program that binds one of them does not load, or fails when it first uses it.

A name that is present is not always a finished function. `AGCompareValues` always answers that the values differ, `Graph.withoutSubgraphInvalidation`, `Graph.withDeadline` and `AnyAttribute.breadthFirstSearch` stop the program, and the tracing, profiling and tree-recording functions do nothing. Search the sources of OpenAttributeGraph for `TODO` for the full list.

A build directory from before this framework still holds `libOpenAttributeGraph.dylib`. Delete that file: `check-undefined.py` reads every library in the build directory and would accept a name that only the old library has.

## Building

`DARLING_BUILD_OPENSWIFTUI` is `AUTO` by default: SwiftUI is built when the Swift toolchain that builds the overlays was found (a Linux Swift release of the version in `version.txt`, 6.3 or newer, from [swift.org](https://www.swift.org/install/linux/); unpack it and configure with `-DSWIFT_TOOLCHAIN=<directory>`), the build has a 64-bit slice (x86_64, arm64 or both: the libraries are fat, like the overlays) and the submodules of the table above are checked out. Otherwise the configuration says in one line why SwiftUI is not built. `ON` makes any of that a hard error; `OFF` restores the configuration without it. Only `AUTO`, `ON` and `OFF` are accepted (as for `DARLING_CRYPTOKIT`). Under `AUTO`, a failed staging or an older submodule pointer warns with "THIS BUILD HAS NO SwiftUI.framework" and the rest of Darling still configures.

```
cmake ... -DSWIFT_TOOLCHAIN=<directory>             # SwiftUI is built for every 64-bit slice
cmake ... -DDARLING_BUILD_OPENSWIFTUI=OFF           # not built, as before
ninja openswiftui                                   # only SwiftUI and what it binds
```

What configuring needs when it is on: the submodules (no network access, no `git`), `python3`, and CMake 3.20 or newer (Darling itself needs 3.13). With `AUTO`, a host that lacks any of them gets a message that says which, and no SwiftUI; with `ON` it is an error.

Configuring again changes nothing: a staged tree is made again only when the content of its sources or its staging script changes (`stage/stage.cmake`), so ninja does not recompile SwiftUI because CMake ran.

| Target | Output | Installed in |
|---|---|---|
| `swiftSwiftUI` | `SwiftUI.framework`, module `SwiftUI`, install name `/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI` | `libexec/darling/System/Library/Frameworks` |
| `AttributeGraph` | `AttributeGraph.framework`, module `AttributeGraph`, install name `/System/Library/PrivateFrameworks/AttributeGraph.framework/Versions/A/AttributeGraph`, current version 7.0.80 | `libexec/darling/System/Library/PrivateFrameworks` |
| `OpenSwiftUILogging`, `OpenSwiftUIObservation`, `OpenSwiftUIRenderBox` | `libLogging.dylib`, `libOpenObservation.dylib`, `libOpenRenderBox.dylib` | `libexec/darling/usr/lib` |
| `openswiftui` | all of the above | |

It uses the Swift toolchain and the overlay modules that the other overlays use (`swift-overlay-modules/<arch>`), and the AppKit, CoreText, UniformTypeIdentifiers, Symbols and Combine overlays are built first.

## What an installed SwiftUI does to programs

Read this before turning it on in a build that is installed.

- **Direct dylib dependencies.** `SwiftUI.framework` links `libLogging.dylib`, `libOpenObservation.dylib`, `libOpenRenderBox.dylib` and `AttributeGraph.framework` directly, so dyld loads them automatically without `DYLD_INSERT_LIBRARIES`.
- **Zero undefined imports.** `undefined-allowlist.txt` is empty. `prerequisites.cmake` checks at configure time that `src/external/foundation` has darling-foundation#213 and `src/external/corefoundation` has darling-corefoundation#97 and #128. Under `AUTO` a Darling whose pointers are older gets the warning "THIS BUILD HAS NO SwiftUI.framework", which names the submodule and the pull request, and is built without SwiftUI; `ON` makes it an error.
- **Before, there was no SwiftUI; now there is one that does not load.** Measured in a guest while a name is missing and `DARLING_DYLD_COLLECT_MISSING` is not set: a program that links SwiftUI **strongly is stopped by dyld at launch** (`dyld: Symbol not found: _OBJC_CLASS_$_CATransactionCompletionItem`, exit 134), and so is one that links it **weakly**, which started without SwiftUI before; `dlopen` of the framework returns NULL with the same message in `dlerror`, and the program goes on. `tests/run_swiftui_smoke.sh` checks all three while a name is missing (when the root has every name it checks that the program that links SwiftUI runs). With every name present (or collected) the framework loads.
- **A SwiftUI inside a prefix shadows the installed one.** A guest prefix (`DPREFIX`) that was made from a deploy that already has its own `System/Library/Frameworks/SwiftUI.framework` uses that one, not the one in `libexec/darling`; a program then runs the old framework against the new libraries (an old SwiftUI's imports of `OpenAttributeGraph` names that a newer library did not have made the first `NSHostingView` abort with `dyld: a collected missing symbol was called`). Install the framework into the prefix as well, or remove the prefix's copy, and check with the md5 of the file the process maps. `tests/run_swiftui_smoke.sh` uses a fresh prefix.
- The build checks the names itself: `check-undefined.py` runs after the link and fails the build on any imported name that no library of the build defines (`undefined-allowlist.txt` is empty).

Frameworks that ld64 cannot read in a build tree (it reads every library a flat link names, and what those re-export, by install name) are linked as empty stubs with the right install name: CoreGraphics, CoreText, QuartzCore, AppKit, UniformTypeIdentifiers, Security. dyld loads the real ones through them. CoreTransferable is a stub too, and re-exported: `Never.body` is defined there and applications bind it to SwiftUI.

## Tests

`tests/openswiftui_stage.sh` (staging the OpenSwiftUI submodule), `tests/openswiftui_check_undefined.sh` (the name check, with a stand-in `nm`), `tests/openswiftui_prerequisites.sh` (the submodule check, on stand-in trees). `tests/run_swiftui_smoke.sh` builds `swiftui_smoke.swift` against the module of the build, links it against an installed tree and runs it in a guest without `DYLD_INSERT_LIBRARIES`: a `View` and a `DragGesture` are made and read back, and `swiftui_load.swift` shows what `dlopen` does. With `-DENABLE_TESTS=ON` CTest has `openswiftui_sources` and `openswiftui_stage`, and `openswiftui_smoke` when `-DDARLING_OPENSWIFTUI_TEST_ROOT=<installed libexec/darling>` and `-DDARLING_OPENSWIFTUI_TEST_DARLING=<darling>` are given.

`tests/run_swiftui_gui.sh` does the same for the programs `tests/swiftui_gui_*.swift`, which host views in a window (`NSHostingView`) and read back what SwiftUI built: a view inside an `if` follows the `@State` it reads, and the switch of a `Toggle` writes its binding (`swiftui_gui_conditional_toggle.swift`: OpenAttributeGraph/0007 and OpenSwiftUI/0015), and a gradient is drawn with all its stops, also on a `RoundedRectangle`, and a long `Text` wraps, honours `lineLimit` and `multilineTextAlignment` (`swiftui_gui_gradient_text.swift`: OpenSwiftUI/0016, 0017 and OpenRenderBox/0002). Further programs cover controls, layouts, input and scenes (`swiftui_gui_{fixes,state_layout,input,drawing,scenes}.swift`). They need a compositor of your own: run `ctest -R openswiftui_gui` (with `-DDARLING_OPENSWIFTUI_TEST_GUI=ON`) with `DISPLAY` set to your Xvfb, or `WAYLAND_DISPLAY` (absolute socket path) and `XDG_RUNTIME_DIR` set to your headless compositor. A hosted switch or slider is only measured when AppKit has `-[NSView measureMin:max:ideal:]` (darling-cocotron#1191); the program installs a stand-in for it when AppKit does not.

Not verified: Swift 6.4, an application on this build's output.
