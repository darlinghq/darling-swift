# libswiftCore arm64 build: delta against swift.org 6.3.3

Built from `swift-6.3.3-RELEASE` (064859e41d6) with the two patches in `patches/` (patched) and without them
(unpatched control: `ProtocolConformance.cpp` at blob aeaa383b1659). Both use the settings in `build.sh` and are ad-hoc signed.
Compared with the arm64 slice of the swift.org 6.3.3 `libswiftCore.dylib` by export names and load-command headers only.

## sha256
08cbbcafad8e86d4ba126447fa522490ad78ce772d5c0cf3b341c4d65fcb622d  patched
045d990283f2db0d0b106416709810b18b0d2b373cc5d37f0fd694060f8e30f4  unpatched control
1ecbe3904a0d26b7efe3a78da3cbc4e6357693314f9da557a592a36c3a746052  swift.org arm64 slice (reference)

## Export set (names only)
Both arms export 14884 symbols, identical to swift.org: no names only in swift.org, none only in ours.

## Load commands (both arms)
- cmd LC_ID_DYLIB
- name /usr/lib/swift/libswiftCore.dylib (offset 24)
- cmd LC_DYLD_CHAINED_FIXUPS
- cmd LC_DYLD_EXPORTS_TRIE
- cmd LC_SYMTAB
- cmd LC_DYSYMTAB
- cmd LC_UUID
- cmd LC_BUILD_VERSION
- sdk 15.2
- minos 13.0
- cmd LC_SOURCE_VERSION
- cmd LC_ENCRYPTION_INFO_64
- cmd LC_LOAD_DYLIB
- name /usr/lib/libc++.1.dylib (offset 24)
- cmd LC_LOAD_DYLIB
- name /usr/lib/libSystem.B.dylib (offset 24)
- cmd LC_LOAD_DYLIB
- name /usr/lib/libc++abi.dylib (offset 24)
- cmd LC_LOAD_DYLIB
- name /usr/lib/libobjc.A.dylib (offset 24)
- cmd LC_FUNCTION_STARTS
- cmd LC_DATA_IN_CODE
- cmd LC_CODE_SIGNATURE

Against swift.org: same LC_BUILD_VERSION platform/minos 13.0/sdk 15.2 and chained fixups/exports trie. Remaining differences:
- LC_ENCRYPTION_INFO_64 present (our ld64); swift.org has none.
- LC_BUILD_VERSION has ntools 0 (swift.org records tool ld 1115.7.3).
- extra LC_LOAD_DYLIB /usr/lib/libc++abi.dylib: our ld64 binds __cxa_demangle, __cxa_guard_*, __gxx_personality_v0 to
  libc++abi directly; swift.org binds them to libc++. Darling's libc++.1.dylib reexports libc++abi (LC_REEXPORT_DYLIB), so
  the symbols resolve either way.
- LC_CODE_SIGNATURE: ad-hoc (identifier libswiftCore).
