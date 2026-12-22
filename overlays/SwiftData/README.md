# SwiftData

`SwiftData.framework` for Darling, written from the macOS 26 SDK's module interface and `.tbd` and Apple's public
documentation. No Apple binary or private source was read, and the interface is not copied into this repository.
`PLAN.md` has the API groups, the approach over Darling's CoreData and the order of the work.

## What is here

- `SwiftDataError.swift`: the 16 error constants and `~=`.
- `PersistentIdentifier.swift`: `PersistentIdentifier` and `.ID`.
- `swiftdata.cmake`: builds the framework, installed as `/System/Library/Frameworks/SwiftData.framework/Versions/A/SwiftData`.
- `check-exports.py`: compares a built library with the SDK's `SwiftData.tbd`.

## Exports

75 of the 1588 names of the SDK's `SwiftData.tbd` (arm64), none extra. `SwiftDataError._explanation` (2 names) waits for
probe P1; the other groups are in `PLAN.md`. Run
`check-exports.py <SwiftData.tbd> <built SwiftData> llvm-nm --list` for the current numbers.

## Open questions

`PROBES.md`.
