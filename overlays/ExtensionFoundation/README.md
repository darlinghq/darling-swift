# ExtensionFoundation and ExtensionKit re-exporters

`extensionfoundation.cmake` builds `libswiftExtensionFoundation.dylib` and `libswiftExtensionKit.dylib`. Like the SDK's
`usr/lib/swift/libswiftExtensionFoundation.tbd` and `libswiftExtensionKit.tbd`, they export nothing and re-export
`/System/Library/Frameworks/ExtensionFoundation.framework/Versions/A/ExtensionFoundation` and the ExtensionKit equivalent, for
apps built for macOS 10.15 to 14.0, which ask for the libswift names.

`extensionfoundation.cmake` also builds Darling's ExtensionFoundation.framework (`AppExtensionPoint.swift`: extension
points, and a monitor that finds no extensions). `libswiftExtensionFoundation.dylib` is installed with it in the `system`
component; `libswiftExtensionKit.dylib` is installed in the `gui_stubs` component together with macOS `ExtensionKit.framework`
(`darling`, `src/frameworks/ExtensionKit/macos`).
Darling's dyld prefers a file on disk over a macOS shared cache, so the installed framework is used also
where a cache has the real one. A zero-export stand-in with the framework install name is built only so that ld64 can record
the re-export.

## Private names

`QueryClasses.m` adds `_EXExtensionIdentity`, `_EXQuery`, `_EXQueryController` and `EXExtensionKitErrorDomain`, which System
Settings links. The classes are placeholders: they find no extensions, and log each message they do not know.

## Private query and process

`AppExtensionQuery.swift` adds `_AppExtensionQuery`, `_AppExtensionIdentity` and `_AppExtensionProcess`, which Freeform
imports. A query's `results` gives one empty set and then stays open until its task is cancelled, and creating a process
throws `CocoaError.featureUnsupported`. The element type of `results` is assumed to be that of the public
`AppExtensionIdentity.matching`.

## ExtensionFoundation protocols

`Protocols.swift`, the framework's second source, declares `AppExtension` (`Configuration`, `configuration`, `init()`) and
`AppExtensionConfiguration` (`accept(connection:)`) with the availability and isolation of the SDK's
`ExtensionFoundation.swiftinterface`, so a type can conform and AppIntents can name them. `../check-exports.py` compares the
built binary with the framework's `.tbd`, and `../tests/extensionfoundation.swift` conforms to both protocols.

Not declared yet: the macOS 26.2 requirement `extensionPoint` with its default, its type aliases and the `Bind` it needs,
and `static func main() throws`. The protocol is resilient, so the runtime skips a missing requirement descriptor; what
fails is binding the symbols. An `@main` extension imports `main()` strongly whether it is built for macOS 14.0 or 26.2, so
an extension built by Xcode does not load until `main()` exists. `extensionPoint` is bound weakly by one built for 14.0 and
strongly by one built for 26.2, which therefore needs it too (darlinghq/darling#4472).
