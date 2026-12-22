# Provenance of the libswiftCore arm64 slice

Upstream: swiftlang/swift, tag `swift-6.3.3-RELEASE` (commit `064859e41d68596f486c5d724401cb370f260409`).
Licence: Apache License v2.0 with Runtime Library Exception (`../LICENSE.txt`). The patch lines are contributed under the same licence; copyright stays with the Swift project contributors.

Modified file: `stdlib/public/runtime/ProtocolConformance.cpp`
- upstream blob `aeaa383b16590ee5df144937e442c21aacbdc7f4`
- patched blob `c977f70e471eb647cfda0f5d54dfd4f9e34213ca`
- changes: `patches/0001-perf-runtime-index-conformance-records-by-protocol-p.patch` and `patches/0002-fix-runtime-key-section-index-on-begin-end.patch`

Build inputs: swift.org 6.3.3 Linux toolchain (debian12, aarch64), Darling macOS SDK, Darling ld64 (cctools-port), `build.sh`.

SHA-256:
- patched arm64 slice (ad-hoc signed): `08cbbcafad8e86d4ba126447fa522490ad78ce772d5c0cf3b341c4d65fcb622d`
- unpatched control build, same settings: `045d990283f2db0d0b106416709810b18b0d2b373cc5d37f0fd694060f8e30f4`
- swift.org arm64 slice, for reference: `1ecbe3904a0d26b7efe3a78da3cbc4e6357693314f9da557a592a36c3a746052`
- x86_64 slice (unmodified swift.org): `4384c1d470e7d45057e70dc2d175dfe861c4de0d166cc677dcd78e64526175b8`
- merged universal `libswiftCore.dylib`: `27f49add88e664c2a6eed6cd729d6acca002365908dda94501a85720db202a42`
- `swift-6.3.3-RELEASE-osx.pkg`: `ee82e57774d6650f94aa06302435d6f44a055b9411698db8ecb85d9a3bcc91d0`

Differences from the swift.org arm64 binary are listed in `DELTA.md`: identical export set (14884 names), same minos 13.0, sdk 15.2 and chained fixups; ours is built on Linux with Darling's ld64, so it adds `LC_ENCRYPTION_INFO_64` and a `/usr/lib/libc++abi.dylib` load command, records no linker tool in `LC_BUILD_VERSION`, and is ad-hoc signed.

## Clean room

The change is derived only from the open-source Swift 6.3.3 runtime sources and the author's own design of the index. No Apple binary or Apple private source was read, disassembled, decompiled or traced for it. The swift.org release binaries were used only as the baseline for byte comparison and for comparing exported symbol names and load-command headers; no instruction was inspected. Behaviour comparisons were black-box (program output and timing).
