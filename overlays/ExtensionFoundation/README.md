# ExtensionFoundation and ExtensionKit re-exporters

`extensionfoundation.cmake` builds `libswiftExtensionFoundation.dylib` and `libswiftExtensionKit.dylib`. Like the SDK's
`usr/lib/swift/libswiftExtensionFoundation.tbd` and `libswiftExtensionKit.tbd`, they export nothing and re-export
`/System/Library/Frameworks/ExtensionFoundation.framework/Versions/A/ExtensionFoundation` and the ExtensionKit equivalent, for
apps built for macOS 10.15 to 14.0, which ask for the libswift names.

Neither the frameworks nor these two dylibs are installed. Without the framework a re-exporter cannot be loaded, and
Darling's dyld prefers a file on disk over a macOS shared cache, so a stand-in framework would hide the real one. A cache
that has the frameworks has both re-exporters too. The dylibs are to be installed together with the frameworks. A
zero-export stand-in with the framework install name is built only so that ld64 can record the re-export.
