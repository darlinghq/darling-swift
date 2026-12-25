# ExtensionFoundation and ExtensionKit re-exporters

`extensionfoundation.cmake` builds `libswiftExtensionFoundation.dylib` and `libswiftExtensionKit.dylib`. Like the SDK's
`usr/lib/swift/libswiftExtensionFoundation.tbd` and `libswiftExtensionKit.tbd`, they export nothing and re-export
`/System/Library/Frameworks/ExtensionFoundation.framework/Versions/A/ExtensionFoundation` and the ExtensionKit equivalent, for
apps built for macOS 10.15 to 14.0, which ask for the libswift names.

`extensionfoundation.cmake` also builds Darling's ExtensionFoundation.framework (`AppExtensionPoint.swift`: extension
points, and a monitor that finds no extensions). `libswiftExtensionFoundation.dylib` is installed with it. `libswiftExtensionKit.dylib` is built but not installed: Darling has ExtensionKit for
Mac Catalyst only. Darling's dyld prefers a file on disk over a macOS shared cache, so the installed framework is used also
where a cache has the real one. A zero-export stand-in with the framework install name is built only so that ld64 can record
the re-export.

## ExtensionFoundation protocols

`Protocols.swift`, the framework's second source, declares `AppExtension` (`Configuration`, `configuration`, `init()`) and
`AppExtensionConfiguration` (`accept(connection:)`) with the availability and isolation of the SDK's
`ExtensionFoundation.swiftinterface`, so a type can conform and AppIntents can name them. `../check-exports.py` compares the
built binary with the framework's `.tbd`, and `../tests/extensionfoundation.swift` conforms to both protocols.

Not declared, because nothing needs them yet: the macOS 26.2 requirement `extensionPoint` with its default, its type
aliases, and `static func main() throws`. A protocol without that requirement has a different witness table layout from
Apple's, so a conformance compiled against Apple's module (an `.appex` built by Xcode) is not binary compatible until it is
added (darlinghq/darling#4472).
