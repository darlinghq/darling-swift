# libswiftCore.dylib from source

`runtime.cmake` builds `/usr/lib/swift/libswiftCore.dylib` from the sources of the Swift release in `../version.txt`
instead of installing `../libswiftCore.dylib`, the binary of that release. The sources are in the repository
swift-runtime (`src/external/swift-runtime` in the main repository): the parts of swiftlang/swift that this library
needs, with Darling's changes in commits of their own.

## Why

The first time a program asks whether a type conforms to a protocol, the runtime walks the conformance records of all
loaded libraries. macOS avoids that with a table in the dyld shared cache. The release was built from public headers,
so it does not know that table, and Darling usually has no shared cache. The library built here has an index of the
records by protocol and type, which it fills at the first question after a library was loaded.

## How

- `DARLING_SWIFT_RUNTIME` (AUTO, ON, OFF) decides. It needs the Swift toolchain (with its clang) of the same release
  series, CMake 3.29 and ninja. Without them AUTO installs the binary, as before.
- Swift's own build of the library (`Runtimes/Core`) runs once for each 64-bit slice, inside the build directory. It
  compiles; `archive.cmake` makes it collect the objects in an archive instead of linking a library.
- Darling links the archives, like every other library.
- The other libraries keep linking `../libswiftCore.dylib`. It exports the same symbols, and a build without a toolchain
  has only that one.
- `SWIFT_RUNTIME_PUBLIC_HEADERS_ONLY` keeps the runtime from using declarations that Darling's SDK has and Apple's
  public SDK has not. With them, casts for example behave differently for programs built with an older SDK.

## Checking a new release

The library must export every symbol that the binary exports:

    comm -23 <(llvm-nm -arch x86_64 -gU --format=posix ../libswiftCore.dylib | cut -d' ' -f1,2 | sort -u) \
             <(llvm-nm -arch x86_64 -gU --format=posix <build>/src/external/swift/libswiftCore.dylib | cut -d' ' -f1,2 | sort -u)

prints nothing (the same for arm64). For 6.3.3 the two lists are equal.
