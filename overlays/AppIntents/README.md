# AppIntents

`AppIntents.framework` for Darling, written from the macOS 26 SDK's module interface and `.tbd` and Apple's public
documentation. No Apple binary or private source was read, and the interface is not copied into this repository.
`PLAN.md` has the four frameworks, the API groups, the runtime model and the order of the work.

## What is here

- `Modes.swift`: `IntentAuthenticationPolicy`, `IntentCollectionSize`, `EntityQueryComparatorMode`, `IntentModes`.
- `Display.swift`: `TypeDisplayRepresentation`, `IntentDescription`, `IntentDialog`, `DisplayRepresentation` and `.Image`.
- `Protocols.swift`: the display protocols, `PersistentlyIdentifiable`, `EntityIdentifierConvertible`.
- `appintents.cmake`: builds the framework, installed as `/System/Library/Frameworks/AppIntents.framework/Versions/A/AppIntents`.
- `check-exports.py`: compares a built library with an SDK `.tbd` (optionally with a file of further expected names).

## Exports

654 of the 15908 names of the SDK's `AppIntents.tbd` (arm64-macos), none extra. The other three frameworks:
`AppIntentsTypeSupport` 0 of 436 (cache names; the SDK has no `.tbd`), `AppIntentSchemas` 0 of 988, `IntentsCore` 0 of 57.

Known gap: the generic protocol witness table patterns of `StringFromIntResolver<Input, Output>` and `EmptyResolverSpecification<Value>`
for `Resolver` and `ResolverSpecification` are in Apple's `.tbd` and not in this build (Swift 6.3.3 does not emit them from the same
source; Apple's compiler is swiftlang 6.2), as in the earlier overlays.

Known gap: the three `AppDependency` convenience initializers' initializing entry points (`...tcfc`) are in Apple's `.tbd`, so
Apple's Swift 6.2 emits them. Our toolchain (Swift 6.3.3) emits no `fc` for these convenience initializers; only the allocating
`fC` is exported. Every source shape tried either omits them or adds names Apple's binary lacks: `final` and open classes,
`required`, an extension, `@_hasMissingDesignatedInitializers`, `-enable-library-evolution`, `-library-level api` and `-Onone` omit
them; designated initializers export the three `fc` but also six extra names (`fCTj`, `fCTq`, dispatch thunk and method
descriptor, which no attribute removed). The overlay keeps the initializers convenience: 654 exported, 0 extra.

## Tests

`overlays/tests/appintents.swift` uses `@testable import AppIntents`, because the resolver and context initializers are internal,
as in the SDK. It needs the testing variant: `build-testing.sh <out-dir>` builds the same sources with `-enable-testing` into
`<out-dir>/lib/AppIntentsTesting.dylib` (install name `@rpath/AppIntentsTesting.dylib`) and its own module directory, as the
SwiftData overlay in darlinghq/darling-swift#245 does. It is never installed. The shipping `AppIntents` framework built by `appintents.cmake` is a separate binary
without `-enable-testing`, and `check-exports.py` is run against that one.

## Open questions

`PROBES.md`.
