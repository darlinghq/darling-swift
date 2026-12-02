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

Two earlier patches (`std::countr_zero` and `std::optional` for an older libc++) are gone: Darling's libc++ has both now.

The patched `Sources/` are what the framework was first built and run from.

## Test

`overlays/tests/openswiftui_sources.sh` fetches into a scratch directory and checks the commits, that every patch is applied and changes something the pin does not have (`openswiftui_patch_check.py`), that a second run fetches nothing, that a pin that is not a commit is refused, and that a complete directory is used without network access. It needs network access to GitHub (about 100 MB).

## Staging

OpenSwiftUI is two Swift targets, `OpenSwiftUICore` and `OpenSwiftUI`, but a name an application binds mentions one module, `SwiftUI`. `stage/stage-as-swiftui.py` turns the patched checkout into the tree that is compiled as that one module: it copies both targets into one tree, drops `import OpenSwiftUICore`, requalifies `OpenSwiftUI.X` and `OpenSwiftUICore.X` as `SwiftUI.X`, drops the aliases that would name themselves, and renames the five files whose names occur in both targets. swiftc rejects two files with one base name in a module, so two files that would end up under one are an error, whatever order the file system lists them in.

Every other change, the SPI headers and the source edits Darling's SDK needs (and the function that exports `Log.runtimeIssues` under the `OSLog` getter name applications bind), is a patch of the checkout (`patches/OpenSwiftUI/0010` to `0012`).

`tests/openswiftui_stage.sh` runs the step on freshly fetched sources and checks the result, that a self alias is dropped, and that two files staged under one base name are refused.

## Building

`DARLING_BUILD_OPENSWIFTUI` is `AUTO` by default: SwiftUI is built when the Swift toolchain that builds the overlays was found, the build has exactly one 64-bit slice (x86_64 or arm64) and every source is already in the source directory (the build directory's `openswiftui-sources`, or `DARLING_OPENSWIFTUI_SOURCE_CACHE`). `AUTO` never fetches and needs no network and no git: without the sources configuring prints one line saying that SwiftUI is not built and goes on, and the generated `build.ninja` is the same as with `OFF`. `ON` fetches what is missing (`git`, network access to GitHub) and makes any failure a hard error; `OFF` restores the configuration without it. Only `AUTO`, `ON` and `OFF` are accepted (as for `DARLING_CRYPTOKIT`). Under `AUTO` the same commit builds with SwiftUI where the sources were fetched before and without it where they were not; staging failures with present sources still warn with "THIS BUILD HAS NO SwiftUI.framework".

```
cmake ... -DTARGET_x86_64=OFF                       # SwiftUI is built when the toolchain is found
cmake ... -DDARLING_BUILD_OPENSWIFTUI=OFF           # not built, as before
ninja openswiftui                                   # only SwiftUI and what it binds
```

What configuring needs when it is on: network access to GitHub for the sources (about 100 MB of git data), unless they are already in `DARLING_OPENSWIFTUI_SOURCE_CACHE` (a directory made by `cmake -DOPENSWIFTUI_DEST=<dir> -P fetch-sources.cmake`, which another host may have made; nothing is fetched for what is complete, and two configures may share it), `git` (only to fetch what is not in the cache), `python3`, and CMake 3.20 or newer (Darling itself needs 3.13). With `AUTO`, a host that lacks any of them gets a warning that says which, and no SwiftUI; with `ON` it is an error.

Configuring again changes nothing: the staged tree is made again only when the sources, the staging scripts or the SPI patches change, so ninja does not recompile SwiftUI because CMake ran.

| Target | Output | Installed in |
|---|---|---|
| `swiftSwiftUI` | `SwiftUI.framework`, module `SwiftUI`, install name `/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI` | `libexec/darling/System/Library/Frameworks` |
| `OpenSwiftUILogging`, `OpenSwiftUIObservation`, `OpenSwiftUIAttributeGraph`, `OpenSwiftUIRenderBox` | `libLogging.dylib`, `libOpenObservation.dylib`, `libOpenAttributeGraph.dylib`, `libOpenRenderBox.dylib` | `libexec/darling/usr/lib` |
| `openswiftui` | all of the above | |

It uses the Swift toolchain and the overlay modules that the other overlays use (`swift-overlay-modules/<arch>`), and the AppKit, CoreText, UniformTypeIdentifiers, Symbols and Combine overlays are built first.

## What an installed SwiftUI does to programs

Read this before turning it on in a build that is installed.

- **The framework is linked flat.** A program that binds it needs the four libraries inserted, `DYLD_INSERT_LIBRARIES=/usr/lib/libLogging.dylib:/usr/lib/libOpenObservation.dylib:/usr/lib/libOpenRenderBox.dylib:/usr/lib/libOpenAttributeGraph.dylib`, or it dies at load.
- **Three names it imports are not in Darling yet** (`undefined-allowlist.txt`): the date format keys `_NSDateFormatterPatternCharacterKey`, `_NSDateFormatterPatternLiteralKey` and `_NSDateFormatterPatternStringKey` of Foundation. The eight others that this note used to list (`_CALayerGetSuperlayer`, `CATransactionCompletionItem`, two private CoreFoundation functions and four CoreText constants) are in Darling since the submodules include darling-cocotron #1128/#1129, darling-corefoundation #97, darling-swift #48 and darling #2841, so they are off the allow list. SwiftUI also needs darling-foundation #213 (the Swift names of four formatters) to compile. `prerequisites.cmake` checks at configure time that the submodules `src/external/foundation` and `src/external/corefoundation` have #213 and #97 (Darling's pointers did not at the time of writing: they are bumped by Darling's maintainers). Under `AUTO` a Darling whose pointers are older gets the warning "THIS BUILD HAS NO SwiftUI.framework", which names the submodule and the pull request, and is built without SwiftUI; `ON` makes it an error. While a name is missing dyld refuses to load the framework (see the next point) unless `DARLING_DYLD_COLLECT_MISSING=<file>` is set, which binds missing names to traps and lists them.
- **Before, there was no SwiftUI; now there is one that does not load.** Measured in a guest while a name is missing and `DARLING_DYLD_COLLECT_MISSING` is not set: a program that links SwiftUI **strongly is stopped by dyld at launch** (`dyld: Symbol not found: _OBJC_CLASS_$_CATransactionCompletionItem`, exit 134), and so is one that links it **weakly**, which started without SwiftUI before; `dlopen` of the framework returns NULL with the same message in `dlerror`, and the program goes on. `tests/run_swiftui_smoke.sh` checks all three while a name is missing (when the root has every name it checks that the program that links SwiftUI runs). With every name present (or collected) the framework loads.
- **A SwiftUI inside a prefix shadows the installed one.** A guest prefix (`DPREFIX`) that was made from a deploy that already has its own `System/Library/Frameworks/SwiftUI.framework` uses that one, not the one in `libexec/darling`; a program then runs the old framework against the new libraries (an old SwiftUI's imports of `OpenAttributeGraph` names that the new library does not have made the first `NSHostingView` abort with `dyld: a collected missing symbol was called`). Install the framework into the prefix as well, or remove the prefix's copy, and check with the md5 of the file the process maps. `tests/run_swiftui_smoke.sh` uses a fresh prefix.
- The build checks the names itself: `check-undefined.py` runs after the link and fails the build on any imported name that no library of the build defines, except the eight above.

Frameworks that ld64 cannot read in a build tree (it reads every library a flat link names, and what those re-export, by install name) are linked as empty stubs with the right install name: CoreGraphics, CoreText, QuartzCore, AppKit, UniformTypeIdentifiers, Security. dyld loads the real ones through them.

## Tests

`tests/openswiftui_sources.sh` and `tests/openswiftui_stage.sh` (fetching, patching, staging; network access), `tests/openswiftui_check_undefined.sh` (the name check, with a stand-in `nm`), `tests/openswiftui_prerequisites.sh` (the submodule check, on stand-in trees). `tests/run_swiftui_smoke.sh` builds `swiftui_smoke.swift` against the module of the build, links it against an installed tree and runs it in a guest: a `View` and a `DragGesture` are made and read back; without the inserted libraries it does not run; and `swiftui_load.swift` shows what loading the framework does. With `-DENABLE_TESTS=ON` CTest has `openswiftui_sources` and `openswiftui_stage`, and `openswiftui_smoke` when `-DDARLING_OPENSWIFTUI_TEST_ROOT=<installed libexec/darling>` and `-DDARLING_OPENSWIFTUI_TEST_DARLING=<darling>` are given.

`tests/run_swiftui_gui.sh` does the same for the programs `tests/swiftui_gui_*.swift`, which host views in a window (`NSHostingView`) and read back what SwiftUI built: a view inside an `if` follows the `@State` it reads, and the switch of a `Toggle` writes its binding (`swiftui_gui_conditional_toggle.swift`: OpenAttributeGraph/0007 and OpenSwiftUI/0015), and a gradient is drawn with all its stops, also on a `RoundedRectangle`, and a long `Text` wraps, honours `lineLimit` and `multilineTextAlignment` (`swiftui_gui_gradient_text.swift`: OpenSwiftUI/0016, 0017 and OpenRenderBox/0002). They need a compositor of your own: run `ctest -R openswiftui_gui` (with `-DDARLING_OPENSWIFTUI_TEST_GUI=ON`) with `DISPLAY` set to your Xvfb, or `WAYLAND_DISPLAY` (absolute socket path) and `XDG_RUNTIME_DIR` set to your headless compositor. A hosted switch or slider is only measured when AppKit has `-[NSView measureMin:max:ideal:]` (darling-cocotron#1191); the program installs a stand-in for it when AppKit does not.

Not verified: Swift 6.4, an application on this build's output.
