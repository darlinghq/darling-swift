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

404 of the 15908 names of the SDK's `AppIntents.tbd` (arm64-macos), none extra. The other three frameworks:
`AppIntentsTypeSupport` 0 of 436 (cache names; the SDK has no `.tbd`), `AppIntentSchemas` 0 of 988, `IntentsCore` 0 of 57.

## Open questions

`PROBES.md`.
