# Provenance of the libswiftCore arm64 slice

Upstream: swiftlang/swift, tag `swift-6.3.3-RELEASE` (commit `064859e41d68596f486c5d724401cb370f260409`).
Licence: Apache License v2.0 with Runtime Library Exception (`../LICENSE.txt`). The patch lines are contributed under the same licence; copyright stays with the Swift project contributors.

Modified files:
1. `stdlib/public/runtime/ProtocolConformance.cpp`
   - upstream blob `aeaa383b16590ee5df144937e442c21aacbdc7f4`
   - patched blob `c977f70e471eb647cfda0f5d54dfd4f9e34213ca`
   - changes: `patches/0001-perf-runtime-index-conformance-records-by-protocol-p.patch` and `patches/0002-fix-runtime-key-section-index-on-begin-end.patch`
2. `include/swift/Threading/Impl/Darwin.h`
   - upstream blob `2cb48dc0bfff79b5c85cf8214cf246232781b70a`
   - patched blob `1450f08f809b07024b7e46fee17101e01edf0f55`
   - change: `patches/0003-fix-threading-disable-direct-tsd.patch` (disables direct TSD via `<pthread/tsd_private.h>` so the build uses public `pthread_key_init_np` / `pthread_getspecific` / `pthread_setspecific`, matching swift.org's 6.3.3 build)

Build paths are mapped away with `-ffile-prefix-map` and `-file-prefix-map`; `strings` on the slice and on the universal file finds no home directory path.

Build inputs: swift.org 6.3.3 Linux toolchain (debian12, aarch64), Darling macOS SDK, Darling ld64 (cctools-port), `build.sh`.

SHA-256:
- patched arm64 slice (ad-hoc signed, with patch `0003`): `d374925d441f5abb792779d9150e681da5c6a315d571b43ce685d9f6830274e8`
- prior patched arm64 slice (before patch `0003`, direct TSD enabled): `ff43cbfce4beaa662fecaf9f1ba3c758a9d62fff573d37aefc4008a77419ae02`
- prior unpatched control build (before patch `0003`, direct TSD enabled): `17a5f08fd2d42f3839c7625591f9644d44d9055fba60730df2053aceb17d659e`
- swift.org arm64 slice, for reference: `1ecbe3904a0d26b7efe3a78da3cbc4e6357693314f9da557a592a36c3a746052`
- x86_64 slice (unmodified swift.org): `4384c1d470e7d45057e70dc2d175dfe861c4de0d166cc677dcd78e64526175b8`
- merged universal `libswiftCore.dylib`: `67aacb8610870fb0d75579a4ea7f120b5b283657407250a2abb467aeaf628ee1`
- `swift-6.3.3-RELEASE-osx.pkg`: `ee82e57774d6650f94aa06302435d6f44a055b9411698db8ecb85d9a3bcc91d0`

Differences from the swift.org arm64 binary are listed in `DELTA.md`: identical export set (14884 names), same minos 13.0, sdk 15.2 and chained fixups; ours is built on Linux with Darling's ld64, so it adds `LC_ENCRYPTION_INFO_64` and a `/usr/lib/libc++abi.dylib` load command, records no linker tool in `LC_BUILD_VERSION`, and is ad-hoc signed.

## Clean room

The change is derived only from the open-source Swift 6.3.3 runtime sources and the author's own design of the index. No Apple binary or Apple private source was read, disassembled, decompiled or traced for it. The swift.org release binaries were used only as the baseline for byte comparison and for comparing exported symbol names, undefined import names and load-command headers; no instruction was inspected. Behaviour comparisons were black-box (program output and timing).
