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
