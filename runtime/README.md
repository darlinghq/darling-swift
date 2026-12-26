# libswiftCore arm64 build (conformance index and pthread TLS)

`../libswiftCore.dylib` is a universal binary:

- x86_64: the unmodified slice from `swift-6.3.3-RELEASE-osx.pkg` (swift.org).
- arm64: built by `build.sh` from the `swift-6.3.3-RELEASE` sources plus `patches/*.patch`.

The patches change `stdlib/public/runtime/ProtocolConformance.cpp` and `include/swift/Threading/Impl/Darwin.h`:

- `0001`/`0002`: `swift_conformsToProtocol` no longer scans every `__swift5_proto` record of every section on a cache miss: the first query of a section builds a sorted `(protocol, position)` index, and later queries visit only the records of the queried protocol in the same order. Results are unchanged.
- `0003`: disables the `<pthread/tsd_private.h>` direct-TSD branch in `include/swift/Threading/Impl/Darwin.h` so `libswiftCore` uses the public `pthread_key_init_np` / `pthread_getspecific` / `pthread_setspecific` APIs, matching `swift.org`'s 6.3.3 macOS binary (Darling's SDK ships `<pthread/tsd_private.h>`, whose `<os/tsd.h>` emits raw `TPIDRRO_EL0` reads without `-DDARLING`).

Sources, hashes and the clean-room statement are in `PROVENANCE.md`; export and load-command differences from the swift.org binary are in `DELTA.md`.

## Reproducing the arm64 slice

`build.sh` needs a Linux host with the swift.org 6.3.3 toolchain (for example `swift-6.3.3-RELEASE-debian12-aarch64`), CMake, Ninja, `patch`, `curl`, and these Darling build products. All are required environment variables:

| variable | content |
|---|---|
| `SWIFT_TOOLCHAIN` | toolchain `usr/bin` (clang, clang++, swiftc, llvm-ar, llvm-ranlib, llvm-objdump, llvm-nm) |
| `DARLING_SDK` | Darling macOS SDK sysroot |
| `LD64` | Darling's ld64 (`aarch64-apple-darwin20-ld`) |
| `DYLIB_FILE_MAP` | `-dylib_file` pairs (`install-name:built-path`), one per line |
| `SDK_LIBS_DIR` | directory with Darling's `libSystem`, `libc++` and `libobjc` dylibs |
| `SWIFT_RESOURCE_DIR` | passed to swiftc as `-resource-dir`; a directory whose `clang/` subdirectory holds the clang builtin headers |
| `LIBDISPATCH_IMPLIB` | Darling's `libdispatch.dylib` |
| `LIBCXX_INCLUDE` | Darling's libc++ headers |
| `XNU_INCLUDE` | include directory holding `System/kern/cs_blobs.h` from the open xnu tree |
| `ADHOC_SIGN` | `adhoc-sign` from Darling's buildtools |
| `WORK_DIR` | build directory (kept between runs) |
| `LIPO` | optional, defaults to `lipo` (Darling's cctools or `llvm-lipo`) |
| `LLVM_OBJDUMP` | optional, defaults to `$SWIFT_TOOLCHAIN/llvm-objdump` |
| `LLVM_NM` | optional, defaults to `$SWIFT_TOOLCHAIN/llvm-nm` |

The script fetches the tagged source, applies the patches, configures with `-O2 -DNDEBUG`, target `arm64-apple-macosx13.0`, `-fixup_chains`, `-platform_version macos 13.0 15.2` and `-not_for_dyld_shared_cache`, builds the `swiftCore` target (`NINJA_JOBS` limits parallelism) (about 5 to 30 minutes), verifies via `llvm-objdump` and `llvm-nm` that the arm64 slice has zero `TPIDRRO_EL0` references, imports `_pthread_getspecific`, `_pthread_setspecific` and `_pthread_key_init_np`, and does not import `_sys_thread_get_tsd_base`, signs the result ad hoc and merges it into `../libswiftCore.dylib`, keeping the committed x86_64 slice. `os_version_check.c` provides the `@available` builtins that the Linux toolchain lacks; they are not exported.

The top-level `build.sh` skips `libswiftCore.dylib` while `runtime/patches` exists, so a refresh from the pkg does not overwrite the patched slice. Moving to a new Swift release means regenerating the patches against that tag first.

## Known trade-offs

- The index costs 16 bytes per conformance record (protocol pointer plus 32-bit position) in each queried section, and stays for the life of the process.
- Two threads that miss on the same section at the same time may each build an index; the first to insert is kept and the other is deleted, so the sort is duplicated once.
- Build paths are mapped away (`-ffile-prefix-map`, `-file-prefix-map`), so the binary carries no host paths. The build directory appears as `/build` and sources as relative paths.
