# Provenance and Third-Party Notices (`overlays/sdk-arm64`)

`build.sh` in this directory builds Swift overlay libraries (arm64 and x86_64) for Darling. No library is checked in.

- **Upstream project**: `apple/swift` (<https://github.com/apple/swift>)
- **Tag / commit**: `swift-5.2.2-RELEASE` (`d66af16429153d81a8f5791a6da9d9b3d4b61bc7`)
- **Subtree used**: `stdlib/public/Darwin/*` (Swift Darwin SDK overlay sources), plus this repository's `overlays/Accelerate` and `overlays/simd` for those two modules
- **Licence**: Apache License v2.0 with Runtime Library Exception (see upstream `LICENSE.txt` in `apple/swift`; original licence headers are preserved)
- **Build provenance**: Compiled from open-source `apple/swift` sources using `overlays/sdk-arm64/build.sh` against public macOS SDK headers and `.tbd` stub files on the build host.
- **No Apple binaries copied**: No Apple runtime binaries, `.dylib` files from the dyld shared cache, or private Xcode/Apple sources were copied into or read for this overlay build.
- **Redistribution**: installed or shipped dylibs built by this script must be accompanied by apple/swift's `LICENSE.txt` (Apache-2.0 section 4).
