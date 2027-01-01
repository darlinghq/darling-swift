# How the Foundation overlay differs from swift-foundation

`libswiftFoundation` is built from three sources:

- the `release/5.4` Darwin Foundation overlay, adapted for Darling (see `README.md`);
- [apple/swift-foundation](https://github.com/swiftlang/swift-foundation) at tag `swift-6.3.3-RELEASE`
  (commit `dbacc67779dc0a41ddc9493acbaa332d76c9fb03`), Apache License v2.0 with the Runtime Library Exception.
  The files listed in `swift-foundation-sources.cmake` are compiled from a checkout exactly as upstream ships
  them. The files this overlay has to change are copies in `Foundation/`, each starting from the upstream file with
  its licence header kept; `LICENSE-swift-foundation.md` and `NOTICE-swift-foundation.txt` apply to them;
- [swiftlang/swift-cmark](https://github.com/swiftlang/swift-cmark) at the same tag (commit
  `924936d0427cb25a61169739a7660230bffa6ea6`), BSD-2-Clause (`LICENSE-swift-cmark.txt`), compiled into the
  overlay with hidden visibility for `AttributedString(markdown:)`.

Every place where a copied swift-foundation file differs from upstream carries a comment starting with `// Darling:`
that says why. To see the difference, diff the file against the checkout, for example
`diff -u <swift-foundation>/Sources/FoundationEssentials/AttributedString/Conversion.swift Foundation/Conversion.swift`.

## Reasons that recur

- **The overlay is built without `FOUNDATION_FRAMEWORK`.** The code written for Apple's Foundation framework that
  talks to `NSAttributedString`, `NSNumber` and the Objective-C runtime is wrapped in `#if FOUNDATION_FRAMEWORK`
  upstream; the copies of `AttributeScope.swift`, `AttributedStringAttribute.swift`,
  `AttributedStringAttributeStorage.swift`, `Conversion.swift` and `FoundationAttributes.swift` enable the parts
  that Darling's Foundation supports (the conversions between `AttributedString` and `NSAttributedString`, the
  Foundation attribute scope) and read scope contents with the standard library's reflection instead of
  `ReflectionInternal`.
- **Darling's ICU is version 66.** `ICU+Enums.swift` omits what ICU 67 and 70 added (the hour-cycle aliases and
  the narrow quarter symbols). `ICUPatternGenerator.swift`, `Decimal+FormatStyle.swift`,
  `Decimal+ParseStrategy.swift`, `Duration+UnitsFormatStyle.swift` and `DateComponents+ISO8601FormatStyle.swift`
  differ by the qualifiers of the module name, by `Calendar.Component` lacking `dayOfYear`, and by the closed
  `Measurement` format style that `Duration.UnitsFormatStyle` stores a width of.
- **Darling-written files.** `FormattingSupport.swift` supplies the `Locale` and `Calendar` internals that
  swift-foundation's formatting code expects over Darling's `NSLocale`, `NSCalendar` and ICU;
  `Date+ComponentsFormatStyle.swift` implements `Date.ComponentsFormatStyle` over ICU's measure formatter;
  `AttributedString+Markdown.swift`, `PresentationIntent.swift` and `AttributedString+Localized.swift`
  implement `AttributedString(markdown:)`, the presentation intents and `AttributedString(localized:)` from the
  public documentation, because swift-foundation does not have them. `FileHandle+SeekToEnd.swift` adds the throwing
  `seekToEnd()` over the NSError-returning methods of Darling's `NSFileHandle`. `Bundle+Localized.swift` adds
  `Bundle.localizedString(forKey:value:table:localizations:)` over the Objective-C method of the same name. `JSONDecoder.allowsJSON5` is a
  stored flag: the parser stays the 5.4 one, so JSON5-only input still fails to parse.
- **The ICU shim.** `shims/FoundationICU.h` exposes the libicucore headers as the module `_FoundationICU` that
  swift-foundation imports. A header is admitted only when an overlay source calls into it.
- **The Network shim.** `shims/NetworkOverlayShims.h` is the module `_SwiftNetworkOverlayShims` that the Network
  overlay of Swift 5.2.2 (`stdlib/public/Darwin/Network`) imports. It is the header of the same name from apple/swift
  `swift-5.2.2-RELEASE` (`stdlib/public/SwiftShims`, Apache-2.0 with Runtime Library Exception), with one change: the
  original `_swift_nw_parameters_create_custom_ip` did not return its result. The shim redeclares the functions that
  Network.framework exports but does not publish (`nw_endpoint_create_unix`, `nw_endpoint_copy_interface`,
  `nw_interface_create_with_name`, `NWCreateNSDataFromDispatchData`, ...), so libnetwork and the Network
  framework declare them with the same types.
- **The scope-cache lock.** `Foundation/AttributeScope.swift` uses `Synchronization.Mutex` instead of the
  `LockedState` helper of swift-foundation 6.3.3. Both offer `withLock`; `Mutex` is present in the pinned 6.3.3 Swift
  interfaces and is what upstream uses from 6.4.3, so this copy does not need `LockedState` when the submodule is
  bumped. `FoundationEssentials/LockedState.swift` stays in `swift-foundation-sources.cmake` until that bump because
  other 6.3.3 upstream files still use it.

## Data and NSData

`Foundation/Data.swift` is the `release/5.4` file, not a copy of swift-foundation's `Data.swift`, so it is not
compared against upstream line by line. Where it adopts a later upstream declaration, this section says so.

- **`Data` is `Sendable`**, as Apple documents. `Data` and its internal `InlineData`, `InlineSlice`, `LargeSlice` and
  `_Representation` conform to `Sendable`; the storage classes `__DataStorage` and `RangeReference` are
  `@unchecked Sendable`, because they hold mutable state and a deallocator closure that the compiler cannot check.
  These are the declarations swift-foundation's `Data.swift` has at `swift-6.3.3-RELEASE`. Each `@unchecked Sendable`
  has a comment saying why it is sound: no two `Data` values can mutate the same bytes, because every mutation path
  checks the reference count of the storage and then calls `ensureUniqueBufferReference`. Paths read for that claim:
  the subscript setter, `reserveCapacity`, `append`, `resetBytes`, `replaceSubrange`, `withUnsafeMutableBytes` and
  `_uniqueMutableBuffer` (the last two since the commits before this one). The
  exceptions are `bytesNoCopy` storage, written in place by contract, and the `Data` values that `NSData.regions` returns, which
  are `bytesNoCopy` views (see the open items below). `Sendable` is a marker protocol and adds no symbol to
  `libswiftFoundation`: a scratch library built with library evolution showed none, and the reviewer's `llvm-nm` of
  the built arm64 Debug `libswiftFoundation` found no `Sendable` conformance symbol for `Data` in the export table
  (checked for absence). Clients in language mode 6, for example CryptoKit.framework, need it.
  `tests/data_sendable.swift` is the check.
  **Why the series travels together.** Once `Data` is `Sendable`, a write that reaches another `Data` through shared
  bytes is an unflagged data race, so the write-through paths are closed or recorded in the same series. The commits
  are independent and can be split into separate PRs if the maintainers prefer.

  Verification scope. Built: the final candidate (`local/integration-2215d`) with `ninja swiftCryptoKit`, arm64 Debug: exit
  0, 29.2 s, 0 errors and no lifetime warning; it compiled `libswiftFoundation` and linked both libraries (CryptoKit
  was not recompiled; CryptoKit builds in language mode 6 with `Data` Sendable). The intermediate commits were NOT built one by one. Run:
  `tests/data_sendable.swift` (built with `-swift-version 6`) printed 3 ok, 0 FAIL against each of the four variants
  (d-fixed, d-unfixed-helper, d-unfixed-wumb, d-unfixed-guard) in a Darling guest on a refresh prefix plus this overlay,
  with hand-linked arm64 Debug test binaries, not on `master` and not on a clean install (the full matrix is in the
  verification scope below).
- **`Data.bytes`, `.span`, `.mutableBytes` and `.mutableSpan`** (`RawSpan`, `Span<UInt8>`, `MutableRawSpan`,
  `MutableSpan<UInt8>`, documented by Apple since macOS 10.14.4) replace the two unavailable `bytes` and
  `mutableBytes` stubs of the `release/5.4` file. Origin: `Sources/FoundationEssentials/Data/Data.swift` of
  [swiftlang/swift-foundation](https://github.com/swiftlang/swift-foundation) at `swift-6.3.3-RELEASE` (commit
  `dbacc67779dc0a41ddc9493acbaa332d76c9fb03`), lines 2212 to 2326 there; Apache License v2.0 with the Runtime Library
  Exception, copyright The Swift Project authors, covered by the existing `LICENSE-swift-foundation.md` and
  `NOTICE-swift-foundation.txt`. Upstream's comments are not copied. Differences from upstream: the unique-storage
  step of the two mutable accessors is one helper, `_uniqueMutableBuffer` (upstream repeats it; its
  swiftlang/swift#81218 workaround block is therefore not needed), the `unsafe` expressions are left out because the
  module is not built with strict memory safety, and `@_addressableForDependencies` on `Data` is unconditional
  because the toolchain is fixed at 6.3.3, and the lifetime attribute is spelled `@_lifetime` (see below).
  `Data.swift` is identical between the tag and the pinned checkout (`git diff dbacc67 HEAD` on that path is empty).
  Compiling it needs `import Builtin` (in the branch of the file that Darling compiles: the overlay is built without
  `DEPLOYMENT_RUNTIME_SWIFT`, which only swift-corelibs-foundation sets) and the experimental features `Lifetimes`,
  `BuiltinModule` and `AddressableTypes`, set on the Foundation target in `CMakeLists.txt`.
  Behaviour taken from upstream, none of it documented by Apple (GUESS that it is acceptable, it is the open-source
  code Apple ships): an empty `Data` gives an empty span; the mutable accessors make the storage unique first (a copy
  taken earlier is unchanged). Same rule as the existing `withUnsafeMutableBytes`: storage that the `Data` does not own
  (`bytesNoCopy`, capacity equal to length) is written in place.
  Two more differences from upstream:
  - **`@_lifetime` and `Lifetimes`.** swift-foundation spells the attribute `@lifetime` and enables `LifetimeDependence`.
    With the 6.3.3 toolchain that combination compiled but made `@lifetime` inert: the first build of this overlay
    gave four `Unsupported use of @lifetime, use @_lifetime` warnings. The overlay uses `@_lifetime` and `Lifetimes`;
    on a stand-in struct with swiftc 6.3.3 (library evolution, `-O` and `-Onone`) that compiles without a warning, and
    `@_lifetime` with `LifetimeDependence` is an error. The whole Foundation module with `Lifetimes` and `@_lifetime`
    builds: the integration build above had exit 0, 0 errors and no lifetime warning.
  - **`_uniqueMutableBuffer` also calls `storage.ensureUniqueBufferReference()`.** A `Data` made by
    `Data(referencing:)` holds the `NSData` bytes in a storage with capacity 0 (`isExternallyOwned`). Upstream's
    accessors (Data.swift of swift-foundation, `mutableBytes` and `mutableSpan`) check only the reference count, so a
    write through `mutableSpan` or `mutableBytes` could reach the `NSData`; this overlay copies that storage first.
    `bytesNoCopy` storage has capacity equal to its length and is still written in place. The aliasing was observed
    under Darling: test binaries compiled against the module without this call changed the `NSData` and a second
    `Data` made from it, so Darling's `NSData` does return itself from `copy` for an immutable object. How upstream
    behaves for its own `Data(referencing:)` was not checked.
  - **`ensureUniqueBufferReference` does not unwrap a nil `_bytes` when the length is 0.** The helper calls it for
    every slice. An empty slice that does not start at index 0 (`base[10..<10]`) stays a slice that shares its parent's
    storage; while the parent is alive `ensureUniqueReference` replaces the storage by `mutableCopy` of an empty range,
    which has capacity 0 and no bytes, and the `newLength == 0` branch then moved from `_bytes!` and trapped (read from
    the code; `mutableSpan` and `mutableBytes` on such a slice were the cases). The branch now copies only when
    `_bytes` is non-nil, the same guard swift-foundation has (swiftlang/swift-foundation PR 2058, current `main` at
    commit `511394753aa873fd390674301594b4bb8460a74b`, `DataStorage.swift`; Apache License v2.0 with the Runtime
    Library Exception). The function is `@usableFromInline` code in `libswiftFoundation`, not inlined into clients, so
    this fix needs the rebuilt dylib, unlike the helper itself.
    Evidence: in the guest, with this guard removed from the dylib, `tests/data_span.swift` dies with SIGTRAP in the
    live-parent empty-slice case; with it the case passes.

- **`Data.withUnsafeMutableBytes` copies storage that the `Data` does not own.** `InlineSlice.withUnsafeMutableBytes`
  and `LargeSlice.withUnsafeMutableBytes` (the `release/5.4` code, and so `Data.withUnsafeMutableBytes`) checked only
  the reference count of the storage. A `Data` made by `Data(referencing:)` holds the `NSData` bytes in a storage with
  capacity 0, so a write through `withUnsafeMutableBytes` reached the `NSData` and every `Data` made from it later.
  Both functions now call `storage.ensureUniqueBufferReference()` after `ensureUniqueReference()`, the same two lines
  as `_uniqueMutableBuffer`. `bytesNoCopy` storage (capacity equal to length) is still written in place. Observed in a
  Darling guest without the change: the write reached the `NSData` at 15 and 100000 bytes, for referencing slices (40
  and 100000 bytes) and at `Int32.max` bytes. A bridged `third = (first as NSData) as Data` can share the storage with
  `first` by reading the code, so `third.withUnsafeMutableBytes { $0[0] = 1 }` would change `first`; that was NOT
  reproduced in the guest with the direct `(x as NSData) as Data` (the compiler can cancel the two bridge calls), and
  the round-trip cases now also hop through an `NSArray` in a function that is never inlined; they passed in the guest without
  the fix too, so round-trip aliasing remains expected by reading the code and not reproduced, and those cases do not
  discriminate this fix.
  `tests/data_nsdata_aliasing.swift` holds the cases. GUARDS in it, which cannot fail by design or pass in every
  variant: the 1 and 14-byte cases (inline storage, copied by construction) and the four other writers below. Other
  write paths, read for the same gap: the subscript setter (`storage.set`), `replaceSubrange` and `append`
  (`storage.replaceBytes`) and `resetBytes` all call `ensureUniqueBufferReference`, and the test checks the four.
  `Data(contentsOf:)` with a mapped file goes through `Data(referencing:)`, so writing to such a `Data` now copies the
  mapping first; before, the write went to the mapping, and a crash on a read-only mapping was possible (GUESS: not
  tried).

- **Left open: `NSData.regions`.** `NSData.regions` (`Foundation/NSData+DataProtocol.swift`) returns one
  `Data(bytesNoCopy:)` over the bytes of the `NSData`, with a deallocator that keeps the `NSData` alive. That is what
  swift-corelibs-foundation does (commit `f41070b9399539519cc0432a75972fdcfd74371f`, `Sources/Foundation/NSData+DataProtocol.swift`
  lines 33 to 41, over `NSData.enumerateBytes`, `Sources/Foundation/NSData.swift` lines 637 to 645, which hands out
  `bytes` as one range; Apache-2.0, re-read at that commit), so it is not changed here. `bytesNoCopy` storage is
  written in place, by contract, so writing to a region changes the `NSData`: `var r = (a as NSData).regions[0];
  r[0] = 9` changes `a[0]` for a `Data` `a` (read from the code, not run); and for an `NSMutableData` the pointer can
  dangle after the object reallocates. NOT fixed; whether Darling should diverge from corelibs here is a question for
  the maintainers.
- **Left open: binaries that do not take these fixes.** The bodies that were fixed are `@inlinable` or
  `@_alwaysEmitIntoClient`, so a binary built against an older Foundation module keeps the old behaviour until it is
  rebuilt. An app compiled on macOS inlines Apple's accessor body (swift-foundation's version of it checks only the
  reference count for `mutableBytes` and `mutableSpan`), so such an app can still write through for
  `Data(referencing:)` storage under Darling.
- Known limitations of the Data storage are recorded separately and are not part of this series.
- **Expected fixed (by reading the code; not run): `withUnsafeMutableBytes` on an empty slice whose parent is alive.** In the `release/5.4` code,
  `base[10..<10].withUnsafeMutableBytes { _ in }` with `base` still referenced trapped: the slice's storage is a copy
  of an empty range with no bytes, and `storage.withUnsafeMutableBytes(in:)` unwraps `_bytes`. With the `_bytes` guard
  of the accessor commit and the call this series adds to `withUnsafeMutableBytes`, that
  storage is given bytes before the closure runs, so the trap is expected to be gone. This is by reading the code: no
  test covers the `withUnsafeMutableBytes` path and it was not run. (The accessor path of the same scenario trapped in
  the guest without the guard.)

  Verification scope. Built: the final candidate (`local/integration-2215d`, the tree whose Foundation code equals the last commit of
  this series) with `ninja swiftCryptoKit`, arm64 Debug: exit 0, 29.2 s, 0 errors and no lifetime warning; it compiled
  `libswiftFoundation` and linked both libraries (the Swift of CryptoKit was not recompiled: its module input was unchanged). The intermediate commits of this series were NOT built one by one; the
  tree before the `withUnsafeMutableBytes` commit is approximated by the d-unfixed-wumb variant and the tree without the
  helper fix by the d-unfixed-helper variant (below). Run: in a Darling guest on a refresh prefix plus this overlay, with
  hand-linked arm64 Debug test binaries, not on `master` and not on a clean install; each variant had its own
  `libswiftFoundation` and modules.
  - d-fixed (the final candidate): `data_span` PASS 111 ok, 0 FAIL, `data_nsdata_aliasing` PASS 26/0, `data_sendable` PASS 3/0.
  - d-unfixed-helper (the helper's `ensureUniqueBufferReference` call removed): `data_span` FAIL, 96 ok, 15 FAIL, namely
    the `NSData` cases at 15 and 100000 bytes (the `mutableSpan` and `mutableBytes` writes and the `Data` made from the
    `NSData` afterwards), four round-trip lines at 15 and 100000 bytes (the cause was not isolated), the two referencing
    slices (40 and 100000 bytes) with their `mutableBytes` write, and the `Int32.max` `NSData` case; `data_nsdata_aliasing` PASS 26/0; `data_sendable` PASS 3/0.
  - d-unfixed-wumb (the `withUnsafeMutableBytes` fix removed): `data_nsdata_aliasing` FAIL, 19 ok, 7 FAIL, namely the
    `withUnsafeMutableBytes` write and the later `Data` at 15 and 100000 bytes (4), the referencing slices at 40 and
    100000 bytes (2) and the `Int32.max` case (1); `data_span` PASS 111/0; `data_sendable` PASS 3/0.
  - d-unfixed-guard (the `_bytes` guard in `ensureUniqueBufferReference` removed; it lives in the dylib, the module is
    the same as d-fixed, so the dylib decides for it): `data_span` CRASHES with SIGTRAP (exit 133, stderr empty, no
    stdout when piped); a re-run under a pty stops in the live-parent empty-slice case (`data_span.swift` lines 38 to
    43) right after `ok: an empty slice gives empty spans`, so that case discriminates the guard; `data_nsdata_aliasing` PASS 26/0; `data_sendable` PASS 3/0.
  - Against d-fixed: `cryptokit_smoke` PASS (9 ok) and the CryptoKit known-answer tests PASS (hash 27, aead 64, curves
    44), 0 FAIL.
  The helper and the `withUnsafeMutableBytes` bodies are `@_alwaysEmitIntoClient` or `@inlinable`, so for those cases
  the module that a test is compiled against decides, not the dylib.

  Round trip through the bridge pair: that a write to a `Data` that went through `(x as NSData) as Data` reaches the
  first `Data` is expected by reading the code and NOT reproduced in the guest. The direct `(x as NSData) as Data` and
  the variant that hops through an `NSArray` in an `@inline(never)` function both passed without the
  `withUnsafeMutableBytes` fix, so these round-trip cases do not discriminate that fix; they stay as guards. The
  round-trip lines of `data_span` that failed without the helper fix are listed above with their cause not isolated.

  Still GUESS: that `@_addressableForDependencies` is not an ABI change, and that macOS 26 does not export the four removed names,
  `_$s10Foundation4DataV5bytesSVvg`, `_$s10Foundation4DataV5bytesSVvpMV`, `_$s10Foundation4DataV12mutableBytesSvvg`
  and `_$s10Foundation4DataV12mutableBytesSvvpMV`, which only a Mac can confirm. CryptoKit.framework needs these four
  members.

## Predicate

`Predicate`, `PredicateExpressions` (the expression builders and their value types), `PredicateBindings`,
`StandardPredicateExpression` and `Expression` come from `FoundationEssentials/Predicate` of swift-foundation at
`swift-6.3.3-RELEASE`: the 33 files below that directory are in `swift-foundation-sources.cmake` and compile as
upstream ships them. The `#Predicate` and `#Expression` macros are declarations in those files (`#externalMacro`
in the `FoundationMacros` module); the compiler plugin that expands them belongs to the toolchain, so the dylib
holds only the runtime code that the expansion calls. These files were left out of the list before, so the overlay
had no `Predicate` type: a program or framework that names `Predicate<...>` (for example SwiftUI's file import
metadata) bound `_$s10Foundation9PredicateVMa`, which nothing exported.

Parts that upstream compiles only for Apple's Foundation framework (`FOUNDATION_FRAMEWORK`) stay out, as for the other
upstream files: the `Codable` archiving of `Predicate` (its conformance and the keypath allow list; the expressions
stay `Codable`, but `PredicateExpressions.KeyPath` throws "not supported" when encoding or decoding). `Predicate`
therefore has no `Codable` conformance here. The conversion to and from `NSPredicate` and `NSExpression` is built
(next section), and so are `PredicateEvaluate` and `StringCaseInsensitiveCompare` (framework list). `PredicateExpressions.VariableID` takes its numbers from `LockedState` (already in the list): the
`Synchronization` branch of `PredicateExpression.swift` is compiled only off Darwin or with the framework flag.

### NSPredicate.init?(Predicate)

`FoundationEssentials/Predicate/NSPredicateConversion.swift` moves from the plain list to
`SWIFT_FOUNDATION_FRAMEWORK_FILES`, so it gets `#if FOUNDATION_FRAMEWORK` as true like the other framework files
and adds `NSPredicate.init?(_: Predicate<T>)` (the symbol Notes.app binds) and `NSExpression.init?(_: Expression<...>)`.
`CMakeLists.txt` rewrites three things in the copy, each because the file names an Apple-private module:
`#if canImport(Foundation_Private.NSExpression)` becomes `#if true`; `internal import Foundation_Private.NSExpression`
becomes an import of `_SwiftFoundationOverlayShims`; `internal import Foundation_Private.NSPredicate` is dropped.
`shims/FoundationOverlayShims.h` declares the three Darling-implemented methods the file calls and Apple's public
headers lack: `+[NSExpression expressionForSymbolicString:]`, `+[NSExpression _newKeyPathExpressionForString:]` (Swift
name `_newKeyPathExpression(for:)`) and `-[NSKeyPathExpression initWithOperand:andKeyPath:]`. So upstream's
`NSKeyPathExpression(operand:andKeyPath:)` line compiles unchanged and makes an `NSKeyPathExpression`; for an operand
other than `SELF` its `expressionType` is the function type, as observed on macOS 27.3.

The file also relies on the Swift shapes of Apple's public API (`NSComparisonPredicate.Operator`, the
`NSCompoundPredicate(andPredicateWithSubpredicates:)` initializers, `NSExpression.expressionType` as a property,
`NSExpression(forConditional:...)`). Darling's headers give those through darling-foundation
(`include/Foundation/Foundation.apinotes` and the NSExpression, NSComparisonPredicate and NSCompoundPredicate
headers), so this overlay needs a darling-foundation that has them (darlinghq/darling-foundation#381 and #386);
against older headers the file does not compile.

Sources: swift-foundation open source (Apache-2.0), Darling source. No Apple binary or private source was read.

`Foundation/Dictionary.swift` (the `Dictionary` and `NSDictionary` bridging of the 5.4 overlay) is now
`Foundation/DictionaryBridging.swift`: swiftc names private declarations by file name and refuses two inputs both
called `Dictionary.swift`, and upstream's `Predicate/Expressions/Dictionary.swift` has to come in. The content is unchanged.

`tests/predicate.swift` evaluates the expansion of `#Predicate` written out through the `PredicateExpressions.build_*`
builders (one and two inputs), the `Predicate<URL>` that SwiftUI binds, the literals `Predicate.true` and `.false`, `Sequence.filter(_:)` and the expression description.

## Morphology

swift-foundation does not include `Morphology` or `InflectionRule`; `Foundation/Morphology.swift` comes from
[swiftlang/swift-corelibs-foundation](https://github.com/swiftlang/swift-corelibs-foundation) `Sources/Foundation/Morphology.swift`
at tag `swift-6.3.3-RELEASE` (`6da8413b9a088eb59badcf0665aa73116db51edf`), Apache License v2.0 with the Runtime Library
Exception, with its header kept. Four places differ from that file:

- the `NSAttributedString.Key` constants (`morphology`, `inflectionRule`, `inflectionAlternative`, `language`) are
  omitted, because on macOS they come from Foundation's Objective-C headers rather than the Swift overlay;
- the internal `CustomPronoun.keyPath(forObjectiveCKey:)` and `value(forObjectiveCKey:)` helpers are omitted (unreferenced
  without `NSMorphology` bridging, and `value(forObjectiveCKey:)` wrapped `String?` in `Any?`);
- `CustomPronoun.isSupported(forLanguage:)` takes the primary subtag up to the first `-` or `_` instead of computing
  `index(_, offsetBy: 2)` up front (upstream traps on `< 2` characters); the tag is supported when that subtag is `en`
  in any case, and the rest of the tag is not looked at, which is what macOS 26.7.3 answers (it also answers `true`
  for `"en-"`, `"en_"` and `"en--US"`);
- `CustomPronoun.validate(forLanguage:)` tests the `String?` form directly (upstream assigns it to `Any?`, wrapping
  `nil` as non-nil so incomplete pronouns never fail validation, as macOS 26.7.3 does by throwing for them).

Decoding keeps `customPronouns` as written, as in that file and on macOS 26.7.3 (no validation, no lowercasing of the keys).

`Morphology`, `Morphology.CustomPronoun`, `GrammaticalGender`, `PartOfSpeech`, `GrammaticalNumber` and `InflectionRule`
stay resilient (non-`@frozen`), as in swift-corelibs-foundation, while `FoundationAttributes.swift` ungates `morphology`
and `@frozen` `MorphologyAttribute` (with its unavailable `Sendable` extension and `name = "NSMorphology"`, matching the
key string swift-corelibs-foundation uses while `darling-foundation` declares no `NSAttributedString.Key.morphology`).
`Morphology` does not conform to `_ObjectiveCBridgeable` (avoiding a link dependency on `NSMorphology` across older SDK
trees): `NSAttributedString(attributedString)` boxes `Morphology` as `__SwiftValue` under `"NSMorphology"`, which
round-trips back to `AttributedString`, while non-`Morphology` Objective-C values under `"NSMorphology"` throw
`CocoaError.coderInvalidValue` in scoped conversion and are dropped in unscoped conversion. Not provided: the macOS 14
properties and `Morphology.Pronoun`, `isUnspecified` and `Morphology.user`. The `inflect` and `inflectionAlternative`
attributes are stored and coded, but nothing inflects text (`canInflect` answers `false`).

`tests/morphology.swift` (it also passes against the macOS 26.7.3 Foundation) covers `Morphology` raw values and `Codable` string forms, `CustomPronoun` language
checks, case-insensitive storage and decoding as written, `InflectionRule`, `AttributedString` and
`NSAttributedString` conversions, and the `morphology` Markdown extended attribute (including `failurePolicy`).

## ListFormatStyle and PersonNameComponents.FormatStyle

`ListFormatStyle`, `StringStyle`, `ICUListFormatter` and the `Sequence.formatted` members come from swift-foundation
(`FoundationInternationalization/Formatting/ListFormatStyle.swift` and `ICUListFormatter.swift`, tag
`swift-6.3.3-RELEASE`), compiled as they are; the ICU list formatter is already in the shim. `Range<Date>.formatted(_:)`
(only the generic overload, in `FormattingSupport.swift`) is from `Date+IntervalFormatStyle.swift`; the other two
overloads need `Date.IntervalFormatStyle`, which the overlay does not have.

swift-foundation has no `PersonNameComponents.FormatStyle`: on macOS it sits on `NSPersonNameComponentsFormatter`.
`Foundation/PersonNameComponents+FormatStyle.swift` does the same with Darling Foundation's
`NSPersonNameComponentsFormatter`: `format(_:)` maps the four styles onto the formatter's styles, and the parse
strategy (`.name`) uses `personNameComponents(from:)`, throwing `CocoaError.formatting` when it returns nil.

`tests/list_format_style.swift` covers the list format style; `tests/foundation_person_name_formatting.swift` covers the person name format style.

# How CryptoKit.framework differs from swift-crypto

`CryptoKit.framework` is the `Crypto` module of [apple/swift-crypto](https://github.com/apple/swift-crypto) at tag
`5.1.2` (commit `3280a5f72874d2f73bf25551bbb64f524c76d834`), Apache License v2.0, with BoringSSL (Apache-2.0) and
XKCP (CC0-1.0) as vendored by swift-crypto; `CryptoKit/NOTICE.md` has the notices. Unlike the Foundation overlay no
upstream file is copied into this repository: the files are compiled from a checkout (`SWIFT_CRYPTO_SOURCE_DIR`) and
the differences below are made on a copy in the build directory, so there are no `// Darling:` comments.

- **Module name.** Built with `-module-name CryptoKit`. The 92 `#if canImport(CryptoKit)` tests of the API files
  (which re-export Apple's CryptoKit when true) become `#if canImport(CryptoKit) && !DARLING_CRYPTOKIT_MODULE`, and
  `-DDARLING_CRYPTOKIT_MODULE` is defined, so the implementation in the `#else` branch is compiled. The four
  `Crypto.X` qualifiers (`Digests/HashFunctions.swift`, `Message Authentication Codes/MACFunctions.swift`,
  `HPKE/Ciphersuite/HPKE-KexKeyDerivation.swift`, `HPKE/Ciphersuite/KEM/Conformances/DHKEM.swift`) become
  `CryptoKit.X`. `CryptoKit/rewrite-sources.cmake` does both and asserts the counts. To see the difference, diff the
  build directory's `cryptokit-src` against `Sources/Crypto` of the checkout: 99 changed lines.
- **Library evolution.** `add_darling_swift_library` always compiles with `-enable-library-evolution`, which
  swift-crypto has never been built with. The first build found one class of error that comes from it: an
  `@inlinable` initializer of a struct that is not `@frozen` that assigns `self.x` directly. `@inlinable` becomes
  `@usableFromInline` on exactly three initializers, named by file and text in `CryptoKit/rewrite-sources.cmake`
  (rule 3, each must occur once, else the build stops before writing): `init(rawRepresentation:)` of
  `OpenSSLCurve25519PublicKeyImpl` in `Keys/EC/BoringSSL/Ed25519_boring.swift` (line 109 in 5.1.2) and in
  `X25519Keys_boring.swift` (line 39), and `init(wrapping:)` of `OpenSSLNISTCurvePublicKeyImpl` in
  `NISTCurvesKeys_boring.swift` (line 119). A scan of every `@inlinable` or `@_alwaysEmitIntoClient` initializer in
  `Sources/Crypto` found no other one that assigns a stored property without delegating (done by script). Reproduced
  and fixed on a stand-in file with the toolchain's swiftc (library evolution on: the error with `@inlinable`, none
  with `@usableFromInline`), then on the real sources: with these three rules and the Foundation changes
  (`Data: Sendable`, the span accessors) `ninja swiftCryptoKit` compiles and links the whole module (5 min 16 s,
  arm64 Debug), so no fourth initializer needed a rule. Any other `@inlinable` or `@usableFromInline` fix that a
  later tag needs becomes another rule here.
- **Failed AEAD open.** On macOS `AES.GCM.open` and `ChaChaPoly.open` throw `CryptoKitError.authenticationFailure` when the
  tag does not authenticate. swift-crypto's BoringSSL path throws `underlyingCoreCryptoError(error: <BoringSSL code>)`,
  because on Apple platforms swift-crypto re-exports Apple's CryptoKit and this path only runs elsewhere. Rules 4 and 5
  of `CryptoKit/rewrite-sources.cmake` (counts asserted): the two failed-open sites of
  `CryptoBoringWrapper/AEAD/BoringSSLAEAD.swift` (the wrapper, which cannot name `CryptoKitError`) throw
  `CryptoBoringWrapperError.authenticationFailure` when BoringSSL's newest error is the cipher library's bad-decrypt
  error, and keep `internalBoringSSLError()` for any other failure; the two `open` wrappers in Crypto's
  `ChaChaPoly_boring.swift`, which already convert the wrapper's `underlyingCoreCryptoError`, convert
  `authenticationFailure` to `CryptoKitError.authenticationFailure`. Pinned by `tests/cryptokit_vectors.swift`.
- **Backports on every toolchain.** `Util/Backports.swift` of swift-crypto declares `ContiguousBytes.withBytes` and the
  `MutableRawSpan` byte subscript under `#if compiler(<6.4)`, because a Swift 6.4 toolchain provides both. CryptoKit
  is compiled against the Darling SDK's modules, not the toolchain's own: the Foundation overlay (swift-foundation at
  `swift-6.3.3-RELEASE`) and the standard library module interfaces in `stdlib-modules`, which have neither API
  whichever compiler builds them. Rule 6 of `CryptoKit/rewrite-sources.cmake` (the guard must occur once) turns the
  guard into `#if true`, so the two declarations, internal to the CryptoKit module, exist with every toolchain. Found
  with a 6.4.2 toolchain, where `HMAC.swift` stopped at "value of type 'H.Digest' has no member 'withBytes'"; the
  overlays and CryptoKit build with 6.3.3 and 6.4.2 (x86_64 and arm64).
- **Files left out.** `CryptoError_boring.swift` and `_CryptoModuleAnchor.swift` of `Crypto` (see README.md, CryptoKit),
  the three socket files of BoringSSL, and every other target of the package.
- **Flags of Package.swift that are carried:** `-package-name com.apple.swift-crypto`, the experimental features
  `Lifetimes` and `SourceWarningControl`, the upcoming feature `MemberImportVisibility`, and language mode 6 (given
  as `-swift-version 6`, after the 5 that the function passes; it takes effect: the first build in that mode reported
  the Sendable errors for `Data` that exist only in language mode 6).
- **Platform branches that take the Darwin side.** `Util/BoringSSL/Zeroization_boring.swift` (`!canImport(Darwin)`,
  so the `memset_s` shim over `OPENSSL_cleanse` is not compiled), `HPKE/Ciphersuite/HPKE-Utils.swift` (`import
  Darwin`) and `CryptoBoringWrapper/Util/RandomBytes.swift` (`SystemRandomNumberGenerator`). The framework therefore
  depends on Darling's `memset_s`, `getentropy` and `pthread_atfork`.
- **CryptoBoringWrapper** is compiled with `add_darling_swift_object`, like the `_RopeModule` of the Foundation
  overlay, and its symbols are unexported.
- **Native code.** The BoringSSL and XKCP sources are unchanged. The C++ files get `-std=c++17 -fno-exceptions
  -fno-rtti`, which swift-crypto's `Package.swift` does not pass (it sets only the C++ standard); that BoringSSL
  compiles that way is verified by the build: all 243 files compile with those flags (`build.ninja` of the build shows
  them on the compile rules; a grep also found no `virtual` under `crypto/` and `include/`). All native sources of the
  arm64 slice also get `-Xarch_arm64 -march=armv8-a+crypto`: Darling's arm64 default (`-mcpu=generic`) defines neither
  `__ARM_FEATURE_AES` nor `__ARM_FEATURE_SHA2`, and BoringSSL's `crypto/cpu_aarch64_apple.cc` stops with `#error`
  without them. The arm64 slice therefore assumes the AES and SHA extensions at run time (SIGILL on a CPU without
  them).
- **Added, not from swift-crypto: `overlays/CryptoKit/SecureEnclave.swift`.** swift-crypto has no `SecureEnclave`, and
  images that Apple ships bind its P256, P384 and Curve25519 signing and key agreement types at load time. The file
  declares them with no behaviour: `SecureEnclave.isAvailable` is false and every initializer throws
  `CryptoKitError.underlyingCoreCryptoError(error: -4)` (errSecUnimplemented; INFERRED, Apple documents no error), so no
  key exists and `signature(for:)` and `sharedSecretFromKeyAgreement(with:)` cannot be reached. The P256 declarations
  follow the SDK's public CryptoKit.swiftinterface; the rest is inferred from mangled names and carries only what they
  show (see the header of the file). `LAContext` is imported from the new shim module `_SwiftCryptoKitOverlayShims`
  (`overlays/shims/CryptoKitOverlayShims.h`), and the framework links Security for the default `accessControl`
  argument.
- **Not in the framework:** `CorecryptoCurveType` and the SPI names listed in `README.md` under "What is not provided",
  which swift-crypto does not have.

## Files compiled with FOUNDATION_FRAMEWORK

`SWIFT_FOUNDATION_FRAMEWORK_FILES` in `swift-foundation-sources.cmake` lists upstream files whose Apple-framework
variant the overlay needs: `SortDescriptor.swift`, `KeyPathComparator.swift`, `String+SortComparator.swift`,
`Predicate/LocalizedString.swift`, and `PredicateEvaluation.swift` and `StringComparison.swift` (which used to be
compiled as they are). At configure time `CMakeLists.txt` writes a copy of each into the build directory with
`#if FOUNDATION_FRAMEWORK` replaced by `#if true` and `#if !FOUNDATION_FRAMEWORK` by `#if false`, and compiles that
copy. This is the configuration Apple builds, so it defines the names that Apple's clients import: the `NSObject` key
path initializers of `SortDescriptor`, `NSSortDescriptor(_: SortDescriptor)` and `SortDescriptor(_: NSSortDescriptor,
comparing:)`, the `String.StandardComparator` selectors, `StringLocalizedStandardContains`, `StringLocalizedCompare`,
`StringCaseInsensitiveCompare` and `PredicateEvaluate`.

One more edit is applied to `SortDescriptor.swift`: Darling's `NSSortDescriptor.h` declares `key`, `selector` and
`ascending` as methods where Apple's header has properties, so the copy calls `descriptor.key()`, `.selector()` and
`.ascending()`. Declaring them as properties in the header makes that edit unnecessary.

`AttributedStringCodable.swift` is in the list for `AttributedString: Codable`, the `CodableWithConfiguration`
conformances of `AttributedString` and `AttributeContainer`, and the coding of attribute values that conform to
`NSSecureCoding`. Its import of Apple's `CollectionsInternal` becomes one of `_RopeModule`, which this overlay builds.

`ComparisonResult.swift` is in the list for `ComparisonResult: Codable`, which applications import from Foundation.
Its enum is inside `#if !FOUNDATION_FRAMEWORK`, so only the conformance is compiled, on `NSComparisonResult`.
`tests/foundation_comparison_result_codable.swift` covers it.

Still not usable this way: `Predicate/Archiving` imports `ReflectionInternal` and `AsyncMessage+AsyncSequence.swift` needs
`Deque`; those need Darling-written replacements. The `NotificationCenter` message files compile this way with their
Apple-internal imports stripped (see "NotificationCenter messages").

## Calendar.RecurrenceRule and Locale.Components

`Calendar.RecurrenceRule` is swift-foundation's `RecurrenceRule.swift`, unmodified, and its evaluator is a port of
swift-foundation's own: `FoundationEssentials/Calendar/Calendar_Recurrence.swift` (the recurrence enumeration) and
`Calendar_Enumerate.swift` (the date matching it builds on) are listed in `swift-foundation-sources.cmake` and compiled
as they are from the pinned checkout (swift-6.3.3-RELEASE); the overlay keeps no copy. What Darling's Calendar (a wrapper over
NSCalendar, not swift-foundation's Calendar) lacked, and was added instead of editing the upstream files:

- `Calendar.Component.isRepeatedDay` and `.dayOfYear` (cases in the SDK's order), `DateComponents.dayOfYear` (now public)
  and `.isRepeatedDay`, and their `setValue`/`value` handling.
- `Calendar.dateComponents(_:from:)` computes `.dayOfYear` as the ordinality of the day in the year, `.isLeapMonth` (also whenever
  `.month` is requested, as upstream) from ICU for the calendars that repeat a month number (`UCAL_IS_LEAP_MONTH` on a
  `UCalendar` for the calendar's identifier and time zone) and `false` for the rest and returns `false` for
  `.isRepeatedDay`. Known gap: Darling's ICU 66 has no `UCAL_IS_REPEATED_DAY` (swift-foundation-icu issue 62: upstream
  only reads it in the Apple-framework build), so the repeated wall-clock day of a DST change is never reported;
  `range`, `dateInterval` and `ordinality` treat `.dayOfYear` as `.day`.
- `Calendar.ComponentSet` completed from upstream (isLeapMonth, isRepeatedDay, `count`, `highestSetUnit`, the `Set` and
  variadic initializers), `Calendar.hasRepeatingMonths`, `Date.isValidForEnumeration`, `DateComponents.scaled(by:)` and
  `ComparisonResult.init(_:_:)`, all copied from upstream; Darling's own `nextHigherUnit` was dropped for upstream's.
- `DateComponents` has upstream's `==` (`isLeapMonth` nil equals false) and a matching hash: upstream's
  `date(_:containsMatchingComponents:)` compares the components of a date, which report `isLeapMonth == false`, with the
  caller's, which do not mention it; the synthesized `==` called every such match inexact.
- `Calendar+Recurrence.swift` keeps only the `Codable` conformances, the ICU keyword keys and the other pieces
  `RecurrenceRule` and `Locale.Components` need.

Upstream's evaluator runs on Darling's NSCalendar for `date(from:)`, `dateComponents` and `range`, so results for rules
that depend on a leap month or a repeated day (lunisolar calendars, DST repeats) are as good as NSCalendar's. `Calendar+Recurrence.swift` also gives `Calendar.MatchingPolicy`,
`Calendar.RepeatedTimePolicy` and `Calendar.Identifier` the `Codable` conformances (and the ICU keyword key) that
`RecurrenceRule` and `Locale.Components` need.

`Locale.Components` is no longer excluded: `Locale+Components.swift` is compiled in full, together with upstream's
`Locale+Components_ICU.swift` and `ICU+Enumeration.swift` and the ICU `uregion` and `ucol` headers in
`shims/FoundationICU.h`. `Locale+Darling.swift` lost the `Locale.Language` members that the upstream file defines and
gained `legacyKey(forKey:)` and `keywordValue(identifier:key:)` (ported from `Locale_ICU.swift`), `forceHourCycle` and
`forceMeasurementSystem` (always nil: there are no user overrides) and `Calendar.Identifier(identifierString:)`.
`Locale.Collation` is upstream's: it lowercases its normalized identifier in `init(_:)` and capitalizes it when decoding, so a
decoded `Locale.Components` that has a collation does not compare equal to the original (identifier strings still match).
The new calendar identifiers (bangla ... vietnamese) use the lower-case name for the Apple, CLDR and CoreFoundation
strings, as swift-foundation's `Calendar.swift` (`cldrCalendarIdentifier`, `cfCalendarIdentifier`) does. Darling's
NSCalendar does not create them, so `Calendar(identifier:)` falls back as for any other calendar it lacks.

## NotificationCenter messages

`NotificationCenter/{ActorQueueManager,AsyncMessage,MainActorMessage,NotificationCenterMessage}.swift` are compiled
with `FOUNDATION_FRAMEWORK` on (see "Files compiled with FOUNDATION_FRAMEWORK"). Their `_ForSwiftFoundation` and
`Foundation_Private` imports are stripped by CMake and replaced by `Foundation/NotificationCenter+Messages.swift`: an
observer token over `addObserver(forName:object:queue:using:)`, a per-center queue manager kept as an associated object,
and `_NSRuntimeIssuesLog`/`Logger.fault` over `os_log`. `AsyncMessage+AsyncSequence.swift` (needs `Deque`) and
`NotificationCenter.swift` are not compiled, so `NotificationCenter.messages(of:for:)` is still missing.

## AsyncBytes, lines and characters

`AsyncBytes.swift` and `AsyncLines.swift` define `FileHandle.AsyncBytes`/`bytes`, `URL.AsyncBytes`/`resourceBytes`/`lines`,
`URLSession.AsyncBytes`/`bytes(for:)`/`bytes(from:)`, `_AsyncBytesBuffer` and the `AsyncLineSequence`,
`AsyncCharacterSequence` and `AsyncUnicodeScalarSequence` views. They are written from the public
`Foundation.swiftinterface` (not swift-foundation). Inference: lines end at LF, CR or CRLF. `URLSession+AsyncTransfers.swift`
adds `upload(for:fromFile:)`, `download(for:)` and `download(resumeFrom:)` over the completion-handler tasks
(`upload(for:from:)` and `download(from:)` are not part of this file) (a download is moved to a new temporary file before the handler returns, as the
session deletes its own). `URLSession.bytes(for:)` installs its own task delegate, so the `delegate:` argument of
that call is ignored (documented limitation).

## URL additions

`URL+Additions.swift`: well-known directory statics, `URL.init(for:in:appropriateFor:create:)`, `append(components:)`,
`append(queryItems:)`, cached/promised resource value members, new `URLResourceValues` getters, `URLComponents`
`init(string:encodingInvalidCharacters:)`/`encodedHost`/`NSURLComponents` bridging, `URLRequest.assumesHTTP3Capable`
(stored, no effect), `URLError.uploadTaskResumeData`, `NSURLCache.init(...directory:)`. Inference: `encodedHost` is
percent-encoded, not punycode (the setter stores the value as given); `URL(resolvingAliasFileAt:)` returns its argument
(Darling has no alias files). `URLComponents` bridges to and from `NSURLComponents` through the `percentEncoded*`
properties. `URLRequest.assumesHTTP3Capable` is an associated object on the NSURLRequest that URLRequest's own copy and
bridging carry across; a copy made by other code (`NSURLRequest.copy()`) does not carry it. Not done:
`URLResourceValues.fileProtection` and `NSURLSessionTaskTransactionMetrics.remotePort` (header lacks the type or the
name clashes with the NSNumber property).

## Accelerate BNNS descriptor overlay

The default build compiles `overlays/Accelerate/BNNSShape.swift`, which holds `BNNS.Shape`, `BNNSScalar` and the typed
`BNNSNDArrayDescriptor` initializer over the BNNS types of Darling's Accelerate headers, together with the Swift 5.2.2
vImage and Quadrature wrappers below (`Quadrature.swift`, `vImage_Buffer.swift`, `vImage_CGImageFormat.swift`,
`vImage_CVImageFormat.swift`, `vImage_Converter.swift`, `vImage_Error.swift`, `vImage_Options.swift` and the namespace enums of `Accelerate.swift` in
`overlays/Accelerate/Swift522`). `DARLING_SWIFT_ACCELERATE_BNNS` replaces it with the opt-in source overlay for
isolated validation: the same BNNS API in `overlays/Accelerate/BNNS.swift`, built over Darling's BNNS types, plus all
the wrappers below. The opt-in overlay does not yet cover the rest of the legacy export surface. Its regression fixture checks
exact buffer length, strided writes through the existing C random generator, and pointer identity. The API follows the
public SDK and black-box descriptor checks on Intel macOS 26.7.3.

The source overlay also builds the geometry and interpolation wrappers from
[Swift 5.2.2](https://github.com/swiftlang/swift/tree/d66af16429153d81a8f5791a6da9d9b3d4b61bc7/stdlib/public/Darwin/Accelerate)
under Apache-2.0 with the Swift Runtime Library Exception. The four files in
`overlays/Accelerate/Swift522` come from that release with trailing whitespace normalized and retain their license
notices. The wrappers link Darling's typed vDSP functions. 

The Swift 5.2.2 vForce wrapper uses Darling's C vMisc implementation through
the vForce Clang submodule. Its provenance and license follow the other files
in `overlays/Accelerate/Swift522`.

The source overlay also builds the vImage wrappers (`vImage.Options`, `vImage_Buffer`, `vImage_CGImageFormat`,
`vImageConverter`, `vImageCVImageFormat`, `vImage.Error`) from
[Swift 5.2.2](https://github.com/swiftlang/swift/tree/d66af16429153d81a8f5791a6da9d9b3d4b61bc7/stdlib/public/Darwin/Accelerate)
under Apache-2.0 with the Swift Runtime Library Exception. The six files in `overlays/Accelerate/Swift522` keep their
license notices, with trailing whitespace normalized. Darling changes `vImage_CVImageFormat.swift` in three places: the
results of the two Get functions are taken unretained, an unknown pixel buffer format gives nil instead of a crash, and
the const view of a format no longer allocates memory. `Quadrature.swift` comes from the same release, unchanged but
for trailing whitespace, over the C `quadrature_integrate`. The wrappers link the C vImage library.

## simd

`simd/simd.swift` and `simd/Quaternion.swift` come from the simd overlay of
[swiftlang/swift](https://github.com/swiftlang/swift) at tag `swift-5.2.2-RELEASE` (commit
`d66af16429153d81a8f5791a6da9d9b3d4b61bc7`), `stdlib/public/Darwin/simd`, Apache License v2.0 with the Runtime
Library Exception. Upstream keeps them as `.gyb` templates; the files here are the output of `utils/gyb.py` of the same
tag (`--line-directive ''`), with the licence header kept, and these changes:

- `SIMD2`, `SIMD3` and `SIMD4` `_descriptionAsArray` are `@inlinable internal`, as the macOS SDK's
  `simd.swiftinterface` declares them.
- `Quaternion.swift` is unchanged. Darling's `QuaternionHashable.swift` adds the `Hashable` conformances of
  `simd_quatf` and `simd_quatd`, which the 5.2.2 overlay does not have.
