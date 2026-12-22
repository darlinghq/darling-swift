# ExtensionFoundation and ExtensionKit re-exporters

`extensionfoundation.cmake` builds `libswiftExtensionFoundation.dylib` and `libswiftExtensionKit.dylib`. Like the SDK's
`usr/lib/swift/libswiftExtensionFoundation.tbd` and `libswiftExtensionKit.tbd`, they export nothing and re-export
`/System/Library/Frameworks/ExtensionFoundation.framework/Versions/A/ExtensionFoundation` and the ExtensionKit equivalent, so
apps built for macOS 10.15 to 14.0, which ask for the libswift names, load.

No framework binary is installed: Darling's dyld prefers a file on disk over the shared cache, so the cache keeps serving both
frameworks. A zero-export stand-in with the framework install name is built only so that ld64 can record the re-export; it is
not installed.

# ExtensionFoundation protocols

`Protocols.swift` declares `AppExtension` (`Configuration`, `configuration`, `init()`) and `AppExtensionConfiguration`
(`accept(connection:)`) with the availability and isolation of the SDK's `ExtensionFoundation.swiftinterface`, so a type can
conform and AppIntents can name them. The framework exports 13 names of the framework's `.tbd` (the two protocol descriptors, their
requirements base descriptors, the dispatch thunks and method descriptors of `configuration`, `init()` and `accept(connection:)`,
`Configuration`'s associated type and conformance descriptors, and the force-load symbol); the other 1300 stay with the shared
cache's framework. `overlays/check-exports.py` compares the built binary against the `.tbd`.

`CMakeLists.txt` builds the framework as the target `swiftExtensionFoundation`, and nothing of it is installed. The directory
is added with `EXCLUDE_FROM_ALL` (`add_darling_swift_library` has no switch to skip its install rules, and such a directory has none),
so the framework is built when a dependant lists `ExtensionFoundation` in `MODULES`, and its `ExtensionFoundation.swiftmodule`
reaches those dependants through the module directory. Installing the binary would put a file at the framework path, which Darling's
dyld prefers over the cache; that waits until a guest run shows no cache image is left half-served
(darlinghq/darling#4472). The re-exporters of `extensionfoundation.cmake` are the
targets `swiftExtensionFoundationReexport` and `swiftExtensionKitReexport` for that reason: the framework owns the name
`swiftExtensionFoundation`.

A guest run binds to the cache's framework, because ours is not installed: the test therefore shows that a conformance compiled
against this module is ABI compatible with Apple's binary, not that our binary works. The test also links our build directly.

Not declared, because they need `AppExtensionPoint` (no caller yet): the macOS 26.2 requirement `extensionPoint` with its default,
its type aliases, and `static func main() throws`. A protocol without that requirement has a different witness table layout from
Apple's, so a conformance compiled against Apple's module (an `.appex` built by Xcode) is not binary compatible until it is added.
Discovery, `AppExtensionIdentity` and `AppExtensionProcess` follow when a caller needs them (darlinghq/darling#4472).
