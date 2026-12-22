# SwiftData plan

Goal: Xcode in a Darling guest loads SwiftData from our `SwiftData.framework`, not from the dyld shared cache.

Sources: the macOS 26 SDK's `SwiftData.swiftinterface` (the arm64e-apple-macos file, 1402 lines), `SwiftData.tbd`,
`_SwiftData_CoreData.tbd`, `_SwiftData_SwiftUI.tbd`, `libSwiftDataMacros.tbd` and Apple's public documentation. Apple binaries:
export names only (`nm -gU`). No Apple-derived file is committed.

## The surface

`SwiftData.tbd` (arm64-macos) lists 1588 names, all Swift manglings. Counts by group, measured by demangling the names:

| Group | Names | Declarations |
|---|---|---|
| Errors | 45 | `SwiftDataError` (16 constants, `~=`, `_explanation`) |
| Identity | 32 | `PersistentIdentifier`, `.ID` |
| Configuration | 61 | `ModelConfiguration` (`GroupContainer`, `CloudKitDatabase`) |
| Container | 53 | `ModelContainer` |
| Context | 122 | `ModelContext` (insert, delete, fetch, save, transaction, notifications) |
| Model | 104 | `PersistentModel` protocol and extensions, `RelationshipCollection`, `BackingData`, `FetchResultsCollection` |
| Schema | 646 | `Schema` and `.Entity`, `.Attribute`, `.Relationship`, `.Index`, `.Unique`, `.CompositeAttribute`, `.Version`; `SchemaProperty`; `VersionedSchema`, `SchemaMigrationPlan`, `MigrationStage` |
| Fetch | 41 | `FetchDescriptor` |
| Actors | 43 | `ModelActor`, `ModelExecutor`, `SerialModelExecutor`, `DefaultSerialModelExecutor` |
| DataStore | 204 | `DataStore` protocol family and `DefaultStore` |
| History | 237 | `HistoryTransaction`, `HistoryToken`, `HistoryDescriptor`, insert/update/delete types and their `Default*` structs |

Also in the SDK: `_SwiftData_CoreData` (4 names) and `_SwiftData_SwiftUI` (54), the cross-import overlays named by
`SwiftData.swiftcrossimport`. The second needs SwiftUI (OpenSwiftUI); the first needs `NSManagedObjectModel` from CoreData.

## Macros

`@Model`, `@ModelActor`, `@Attribute`, `@Relationship`, `@Transient`, `#Unique`, `#Index` and the two `_PersistedProperty`
macros are `#externalMacro(module: "SwiftDataMacros", ...)` declarations in the interface. The SDK toolchain ships the
plugin as a Mach-O dylib, `Developer/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins/libSwiftDataMacros.dylib`
(220 exported names, public `.tbd` next to it). Xcode's own compiler in the guest loads it; the Linux 6.3.3 toolchain we
cross-compile with only has `libFoundationMacros.so`, `libObservationMacros.so`, `libSwiftMacros.so` and
`libTestingMacros.so`, so building a client of `@Model` on the host needs a Linux SwiftData macro plugin. That is separate
work (a SwiftSyntax package written from the macros' public documentation and the attached-macro names in the interface:
`_$backingData`, `persistentBackingData`, `schemaMetadata`, `_$observationRegistrar`, ...). The expansion names the
framework members the macro-generated code calls, so Phase 4 fixes the `PersistentModel` and `BackingData` shapes first.

## Approach

Layout follows the VideoToolbox and RelevanceKit overlays: `overlays/SwiftData/*.swift`, `swiftdata.cmake` (a framework
built with library evolution, module `SwiftData`, installed as `SwiftData.framework/Versions/A/SwiftData`),
`check-exports.py` (done/missing/extra against the `.tbd`), tests in `overlays/tests/swiftdata.swift`, `PROBES.md`.
Every export is a real implementation; names that need data only a Mac can give are not exported yet and are listed.

Behaviour over Darling's CoreData (darling-cocotron, #1836 improves it), from the interface and public documentation:

- `Schema` and its entities, attributes and relationships are value types owned by us. `Schema._coreDataManagedObjectModel`
  builds an `NSManagedObjectModel` from them.
- `ModelContainer` creates an `NSPersistentContainer` over that model; a `ModelConfiguration` becomes a store description
  (SQLite file, in-memory when `isStoredInMemoryOnly`). `DefaultStore` is the `DataStore` that executes against it.
- `ModelContext` wraps an `NSManagedObjectContext`: `insert`, `delete`, `save`, `fetch` (a `FetchDescriptor`'s predicate
  and sort descriptors become an `NSFetchRequest`), `rollback`, `transaction`, `autosaveEnabled`, change notifications.
- `PersistentModel` instances hold a `BackingData`; `PersistentIdentifier` is the identity an object ID maps to.
- History uses persistent history tracking (`NSPersistentHistoryTransaction`) when the store has it; otherwise
  `SwiftDataError.historyTokenExpired` is not raised and the history fetch returns no transactions.

## Phases

1. (done here) Scaffolding, `check-exports.py`, `SwiftDataError`, `PersistentIdentifier`.
2. (done, except what needs the context) Value types without a store: `ModelConfiguration`, the `DataStoreConfiguration` protocol, `MigrationStage`,
   `VersionedSchema`, `SchemaMigrationPlan`, `Schema.Version`, `SchemaProperty` and `Schema.Attribute`, `.Relationship`,
   `.Index`, `.Unique`, `.CompositeAttribute`, `.Entity`, `Schema` (646 names, the largest group; several commits).
3. `PersistentModel`, `BackingData`, `RelationshipCollection`, `FetchResultsCollection`, `FetchDescriptor`.
4. `ModelContainer`, `ModelContext`, `DataStore`, `DefaultStore` and its snapshots over CoreData, `ModelActor` and the executors.
5. History types.
6. `_SwiftData_CoreData` and `_SwiftData_SwiftUI`, after CoreData #1836 and OpenSwiftUI.
7. A Linux SwiftData macro plugin, so the host build compiles `@Model` clients; Xcode in the guest uses Apple's plugin.

## Mac probes

`PROBES.md`. Each probe is marked `// probe: Pn` in the source and answered by calling the exported API on a Mac.
