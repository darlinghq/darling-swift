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
- `DefaultStore.swift`, `DefaultStoreFetch.swift`, `SnapshotTable.swift`, `StoreFile.swift`: the default store, in memory
  or in one JSON file (not a Core Data or SQLite store) that several stores and processes may share.
- `ModelContainer.swift`: the container: its checks, its stores and its main context.
- `ModelContext.swift`, `ModelContextState.swift`: a context's registered models, insert, delete, lookup by identifier, pending
  changes, rollback, reset and editing state. It cannot fetch yet; nothing saves by itself.
- `ModelContextRules.swift`: the other side of a relationship follows each change at once; `processPendingChanges` applies the
  delete rules and lists what a save will have to refuse.
- `ModelContextSave.swift`: `save` (also through `transaction`), the `willSave` and `didSave` notifications and their keys.
- `swiftdata.cmake`: builds the framework, installed as `/System/Library/Frameworks/SwiftData.framework/Versions/A/SwiftData`.
- `check-exports.py`: compares a built library with the SDK's `SwiftData.tbd`.

## Exports

1240 of the 1588 names of the SDK's `SwiftData.tbd` (arm64), none extra. Not yet exported from these groups:

- `DefaultStore`'s conformance to `HistoryProviding`, with `historyType`, `fetchHistory` and `deleteHistory`: no history yet.
- `ModelContext`'s fetching, `undoManager`, history and `_` members.
- `PersistentModel.modelContext`, `hasChanges`, `isDeleted`, `markDirty()`; the `Schema._coreData...` methods: need the context
  and CoreData.
- `Schema.Attribute.Option.transformable(by: ValueTransformer.Type)`: Darling's Foundation has no `NSValueTransformer`.
- `BackingData._superClassBackingData` and `_generateCurrentClassBackingData`: model inheritance (macOS 26), no data to build on.
- `SwiftDataError._explanation`: probe P1.
- Names that Swift 6.3.3 (the toolchain used here) does not emit from the source that gives every other name in
  these groups: the initializing entry points (`init`) of the convenience initializers of
  `ModelContainer` (three), `Schema` (two) and `DefaultStore` (one), the protocol witness tables of `Schema.Index<T>` and `Schema.Unique<T>` for `SchemaProperty`, and those of `[A]` and `A?` for
  `RelationshipCollection`. The `.tbd` is from Apple's own compiler (swiftlang 6.2); that the difference comes from the compiler
  version is a guess. Making `Schema`'s two initializers designated adds four vtable names the `.tbd` lacks, so they stay missing.

Run `check-exports.py <SwiftData.tbd> <built SwiftData> llvm-nm --list` for the current numbers.

## Limits

- An insert that `rollback` or `reset` discards keeps its values, so discarded models that refer to each other, as models
  linked through an inverse do, are not released until one of them lets go.
- A required to-one cannot be emptied, since its property cannot be nil: it keeps its value and the save will be refused.
- While the framework writes a property (the other side of a relationship, a rollback), an observer that sets that same
  property is not heard: its value is neither marked changed nor kept. The same holds when it changes that property through
  the other side: that side keeps the new value, and the two disagree until one of them is set again.
- Inserting a deleted model again after `processPendingChanges` does not restore what the delete rules changed.
- A store file written for fewer entities than the schema now has, also ones it only reaches through relationships, is refused
  and not changed (there is no migration yet).
- A private or local value type encodes by its mangled name, which cannot be resolved again: `Schema.load(from:)` and any
  other decode of such a schema throw a `DecodingError` saying "Unknown value type".

- A save does not refresh other models: one saved elsewhere keeps what it read, and a model the save did not write may still
  refer to a row another context deleted.
- When an upsert or merge leaves two objects for one row, the registered one stays and the other works on its backing data:
  both read and write the row, but observers of one do not hear of a property set through the other.
- A save does not run the observers of a property whose value another context or the store changed in the row.
- A `transaction` whose block throws rolls back everything pending, also what was changed before it (a guess, P39).
- With several stores a save is not atomic: what the stores before a failing one saved stays saved.
- A relationship of a model saved to a store that returns no `cachedSnapshots` keeps its related objects, so models that refer
  to each other there are not released.

## Open questions

`PROBES.md`.
