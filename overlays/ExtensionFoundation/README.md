# ExtensionFoundation and ExtensionKit re-exporters

`extensionfoundation.cmake` builds `libswiftExtensionFoundation.dylib` and `libswiftExtensionKit.dylib`. Like the SDK's
`usr/lib/swift/libswiftExtensionFoundation.tbd` and `libswiftExtensionKit.tbd`, they export nothing and re-export
`/System/Library/Frameworks/ExtensionFoundation.framework/Versions/A/ExtensionFoundation` and the ExtensionKit equivalent, so
apps built for macOS 10.15 to 14.0, which ask for the libswift names, load.

No framework binary is installed: Darling's dyld prefers a file on disk over the shared cache, so the cache keeps serving both
frameworks. A zero-export stand-in with the framework install name is built only so that ld64 can record the re-export; it is
not installed.
