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
The 691 exported names (names only, `tests/asyncalgorithmsinternal-exports.txt`) chose the version and the settings:

| Candidate | cache names missing | extra names |
|---|---|---|
| 1.0.0 to 1.0.4, library evolution | 8 (`variable initialization expression of ...`) | 32 (enum case, dispatch thunk and class metadata symbols) |
| 1.0.0 to 1.0.4, no library evolution | 0 | 0 |
| 1.1.0 and later | the sources need compiler features the 6.3.3 build does not enable (the MultiProducerSingleConsumer channel) and add types the library lacks | |

1.0.0, 1.0.1 to 1.0.4 export the same 691 names without library evolution; 1.0.4, the last of the series, is pinned.
The names carry no collections symbols, so the parity does not depend on how CollectionsInternal is built. They
were measured against upstream swift-collections modules in a scratch build, not against `CollectionsInternal`
itself, which is not in this change.

`__swift_FORCE_LOAD_$_swiftAsyncAlgorithmsInternal` is the one export beyond the 691 (the load marker that
`add_darling_swift_library` gives every library).

## Checks

- `tests/swiftpkg-exports.py <AsyncAlgorithmsInternal binary> tests/asyncalgorithmsinternal-exports.txt AsyncAlgorithmsInternal`.
- `tests/asyncAlgorithmsInternal.swift`: behaviour of the algorithms and the channel (guest test).
