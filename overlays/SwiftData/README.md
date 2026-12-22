# SwiftData

`SwiftData.framework` for Darling, written from the macOS 26 SDK's module interface and `.tbd` and Apple's public
documentation. No Apple binary or private source was read, and the interface is not copied into this repository.
`PLAN.md` has the API groups, the approach over Darling's CoreData and the order of the work.

## What is here

- `SwiftDataError.swift`, `PersistentIdentifier.swift`: the error constants and the identifier.
- `Model.swift`: `PersistentModel`, `BackingData`, `RelationshipCollection`, and an in-memory backing data
  (`createBackingData()`): values by key path, defaults from the model's metadata.
- `Schema.swift`, `SchemaEntity.swift`, `SchemaProperty.swift`, `SchemaRelationship.swift`, `SchemaConstraints.swift`:
  `Schema` (with `Version`, `PropertyMetadata`, JSON `save`/`load`), `VersionedSchema`, `Schema.Entity`, `.Attribute`
  (with `Option`), `.CompositeAttribute`, `.Relationship`, `.Index` and `.Unique`.
- `ModelConfiguration.swift`: the configuration and its `GroupContainer` and `CloudKitDatabase`.
- `swiftdata.cmake`: builds the framework, installed as `/System/Library/Frameworks/SwiftData.framework/Versions/A/SwiftData`.
- `check-exports.py`: compares a built library with the SDK's `SwiftData.tbd`.

## Exports

839 of the 1588 names of the SDK's `SwiftData.tbd` (arm64), none extra. Not yet exported from these groups:

- `DataStoreConfiguration`, `ModelConfiguration.validate()`, `MigrationStage`, `SchemaMigrationPlan`: they name `DataStore`,
  `ModelContext` or `DefaultStore`, which come with the container and context.
- `PersistentModel.modelContext`, `hasChanges`, `isDeleted`, `markDirty()`; the `Schema._coreData...` methods: need the context
  and CoreData.
- `Schema.Attribute.Option.transformable(by: ValueTransformer.Type)`: Darling's Foundation has no `NSValueTransformer`.
- `BackingData._superClassBackingData` and `_generateCurrentClassBackingData`: model inheritance (macOS 26), no data to build on.
- `SwiftDataError._explanation`: probe P1.
- Three names Swift 6.3.3 does not emit: the initializing entry points (`init`) of the two convenience initializers of `Schema`,
  and the `CompositeAttribute` method lookup function; and the witness tables of `Schema.Index<T>` and `Schema.Unique<T>` for
  `SchemaProperty` (the compiler emits the generic pattern instead).

Run `check-exports.py <SwiftData.tbd> <built SwiftData> llvm-nm --list` for the current numbers.

## Open questions

`PROBES.md`.
