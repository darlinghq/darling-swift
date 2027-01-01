# Provenance of CollectionsInternal.framework

| | |
|---|---|
| Upstream | <https://github.com/apple/swift-collections> |
| Submodule | `src/external/swift-collections` of the main repository, the upstream repository itself |
| Tag | 1.3.0 (commit `7b847a3b7008b2dc2f47ca3110d8c782fb2e5c7e`), **provisional**: the release the original library was built from is not known. Of the two tags built, it is the closer one (see Export names) |
| Licence | Apache-2.0 with the Runtime Library Exception (`LICENSE.txt` of the checkout) |
| Use | Ten module directories of `Sources` are compiled as one Swift module `CollectionsInternal` (the package's `COLLECTIONS_SINGLE_MODULE` switch) and linked as `/System/Library/PrivateFrameworks/CollectionsInternal.framework`. No upstream file is copied into this repository and none is rewritten |

Sources read for this overlay: the swift-collections repository and the exported symbol names (names only, no code) of
the library that the overlay replaces. No Apple binary was disassembled and no private source was read.

## What is compiled

`InternalCollectionsUtilities`, `BasicContainers`, `BitCollections`, `ContainersPreview`, `DequeModule`,
`HashTreeCollections`, `HeapModule`, `OrderedCollections`, `RopeModule`, `TrailingElementsModule`. Not compiled: the
`Collections` umbrella and `SortedCollections` (the original has no sorted types).

Compiler settings (from `Package.swift`): `-package-name swift-collections`, `-DCOLLECTIONS_SINGLE_MODULE`, the
`SwiftStdlib` availability macros, the experimental features `BuiltinModule`, `Lifetimes`, `InoutLifetimeDependence`, `SuppressedAssociatedTypes`, and the
upcoming feature `MemberImportVisibility`. The library is built **without library evolution**.

`AddressableParameters`/`AddressableTypes` are commented out in `Package.swift` and not enabled here either. CI run
51766916916 of cristim/darling built 1.3.0 without them and measured the names below on both CPUs; the numbers are the
same as with them.

## Rope and utilities symbols

`libswiftFoundation.dylib` links its own `_RopeModule` and `InternalCollectionsUtilities` (overlays/Collections) with
their symbols hidden. The original CollectionsInternal exports the Rope and BigString API under its own module name
(780 of its names), and so does this build, because the modules are one. No symbol has `_RopeModule` or
`InternalCollectionsUtilities` as its module, so the hidden Foundation copies and this framework do not collide.

## Export names

| Tag | missing of 4265 | extra |
|---|---|---|
| 1.3.0 | 8 | 12 |
| 1.4.0 | 56 | 241 |

`tests/swiftpkg-exports.py <binary> tests/collectionsinternal-exports.txt CollectionsInternal` checks the names; the file
marks the known differences.

Missing with 1.3.0: five names of `_HeapSourceCompatibilityShim`, a protocol that no public release that was looked at
has; `_UnsafeBitSet._Word.allBits` (two names), which is internal in 1.3.0; and
`UnsafeMutableBufferPointer.initialize(fromContentsOf:)` for a collection. A program that imports one of them cannot
start. Whether any does is not known.

Extra with 1.3.0: eight methods of `_UnsafeBitSet` that take a `Range<UInt>` (`formUnion`, `formIntersection`,
`formSymmetricDifference`, `subtract`, `isEqual`, `isSubset`, `isSuperset`, `isDisjoint`), and the getters and property
descriptors of `BigString.Index._isKnownScalarAligned` and `_isKnownCharacterAligned` (four names).

The release is provisional: 8 names of the original are missing and 12 are extra. Matching names do not prove matching
type layouts: a client that has field accesses of the original's types inlined could misbehave with this build.

The names listed in `tests/collectionsinternal-exports.txt` come from the arm64e slice of the original library only: for x86_64 the check is
a consistency check of this build against that list, not parity with the original. The macOS build of the original
library that the names were taken from is not recorded.
