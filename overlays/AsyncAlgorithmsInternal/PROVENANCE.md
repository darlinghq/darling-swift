# AsyncAlgorithmsInternal provenance

AsyncAlgorithmsInternal.framework is apple/swift-async-algorithms compiled under the module name
AsyncAlgorithmsInternal. None of its sources is stored here: `async-algorithms.cmake` compiles a copy, made in the
build directory, of the checkout named by `SWIFT_ASYNC_ALGORITHMS_SOURCE_DIR` (the main repository's
`src/external/swift-async-algorithms` submodule). The copy differs in the seven lines `import DequeModule` and
`import OrderedCollections`, which become `import CollectionsInternal`: the framework that holds swift-collections'
Deque and OrderedSet/OrderedDictionary here. The checkout is never written to. A missing checkout stops the configuration, like ArgumentParserInternal;
`-DDARLING_ASYNC_ALGORITHMS_INTERNAL=OFF` skips the framework.

- Upstream: https://github.com/apple/swift-async-algorithms
- Version: tag 1.0.4, commit 042e1c4d9d19748c9c228f8d4ebc97bb1e339b0b
- Licence: Apache License 2.0 with Runtime Library Exception (`LICENSE.txt` in the checkout; headers kept as they are)
- Used: `Sources/AsyncAlgorithms/**/*.swift` (50 files). The test targets, `AsyncSequenceValidation` and the
  other products are not built.

## Sources of the build settings

Only the package itself, the public names of the library the Xcode tools bind, and the Swift compiler were used.
No Apple binary was disassembled or read for strings, and no private header, class dump or Apple source was read.
The 691 exported names (names only) chose the version and the settings:

| Candidate | cache names missing | extra names |
|---|---|---|
| 1.0.0 to 1.0.4, library evolution | 8 (`variable initialization expression of ...`) | 32 (enum case, dispatch thunk and class metadata symbols) |
| 1.0.0 to 1.0.4, no library evolution | 0 | 0 |
| 1.1.0 and later | the sources need compiler features the 6.3.3 build does not enable (the MultiProducerSingleConsumer channel) and add types the library lacks | |

1.0.0, 1.0.1 to 1.0.4 export the same 691 names without library evolution; 1.0.4, the last of the series, is pinned.
The names carry no collections symbols, so the parity does not depend on how CollectionsInternal is built. The table
was measured against upstream swift-collections modules in a scratch build. Against `CollectionsInternal` from
swift-collections 1.3.0, CI run 51766916916 of cristim/darling measured 0 missing and 0 extra of 691 names on both CPUs.

The library is therefore built **without library evolution**. Matching names do not prove matching type layouts: a
client that has field accesses of the original's types inlined could misbehave with this build.

The names listed in `tests/asyncalgorithmsinternal-exports.txt` come from the arm64e slice of the original library only: for x86_64 the check is
a consistency check of this build against that list, not parity with the original. The macOS build of the original
library that the names were taken from is not recorded.

## Checks

- `tests/swiftpkg-exports.py <AsyncAlgorithmsInternal binary> tests/asyncalgorithmsinternal-exports.txt AsyncAlgorithmsInternal`:
  every listed name is exported and no other Swift name is.
- `tests/asyncAlgorithmsInternal.swift`: behaviour of the algorithms and the channel (guest test).
