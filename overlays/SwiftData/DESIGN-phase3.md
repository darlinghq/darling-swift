# SwiftData phase 3: container, context, data stores, fetch execution

Design only. No code was written or built for this document. Lane cl-xcode, 2026-12-22.

Inputs read: `overlays/SwiftData` at feat/swiftdata 7d6b6cf (`PLAN.md`, `PROBES.md`, `README.md` and all sources); the macOS 26.2 SDK's
`SwiftData.swiftinterface` (arm64e-apple-macos, 1402 lines), `SwiftData.tbd` (1588 names, demangled for this document) and
`_SwiftData_CoreData.tbd`; Darling's CoreData in the darling-cocotron review branch `libfix/coredata-review-fixes`
(worktree `~/.claude/worktrees/cocotron-1836`, 175778e63, pending #1836); Darling's Foundation overlay
(`overlays/DARLING-CHANGES.md`, the vendored swift-foundation under `~/src/swift-darling/overlay-src/swift-foundation`) and the
Objective-C Foundation in `~/src/darling-foundation`. Clean room: public interface, `.tbd` names and Apple's public documentation
only. No Apple binary was disassembled and no Apple code is reproduced.

## Revision 3 (pass 2 fixes)

1. Inheritance fails loud: `DefaultStore.init` throws `DataStoreError.unsupportedFeature` when a configured entity has a superentity or subentities, so
   `includeSubclasses` (S10, S17) is correct by construction (a model type never has subclasses in a store). Rejection test in S8. The S24 CoreData
   builder keeps its superentity and subentity mapping. (Sections 8.1, 9, R8.)
2. 6.4 and R4: no silent fallback for a non-writable `schemaMetadata` key path; `assertionFailure` plus a log line. `PersistentModel` is `AnyObject`
   (`Model.swift:55`), so every model is a class, and a stored property of a class model, `var` or `let`, yields a key path that is
   `ReferenceWritableKeyPath` only when the property is settable; `@Model` properties are always `var` with a macro setter, so no real `@Model` shape
   gives a non-writable one. A hand-written model with a `let` or a get-only computed property in `schemaMetadata` is a programming error.
3. Stale text: section 1.3 says `NSUndoManager`; section 5.3 no longer mentions the dropped validator.
4. Sections 2.2 and R1: the in-memory store is "not persistent" only (its `save:` returns YES, `NSXMLPersistentStore.m:475` stores the values); the
   XML Date/Binary/Transformable remark is removed.
5. Pre-agreed split points: S6 splits into S6a (`ModelBackingData`) and S6b (`ApplyingKeyPath` and `isApplying`, before S13); S22 splits into S22a
   (lightweight inference and transform) and S22b (plan walking and custom stages). Task count 28 (the earlier "25" miscounted S9a/S9b: it was 26).

## Revision 2 (review findings applied)

1. Section 2 restated. The SQLite limits stand (also non-optional to-one and `minCount > 0` are rejected); the in-memory claim was wrong and is
   removed: `NSXMLPersistentStore.m:485-557` stores relationships, filled per `NSManagedObjectContext.m:1696-1706`. The "protocol shape"
   reason is withdrawn (an adapter over CoreData would also fit `DataStore`); the reasons are capability and risk. File compatibility is
   moot because Darling writes its own `DarlingCoreData` format (`NSSQLitePersistentStore.m:253-256`). Recorded as limitations:
   Core Data and SwiftData cannot share one store URL, and `ModelConfiguration(url:)` on an existing Core Data store (probe P64).
2. Sections 6.4, 7.2 and R4: the public route. `schemaMetadata` key paths of a class model are `ReferenceWritableKeyPath`; applying `Any`
   values through `model[keyPath:]` runs the macro setter and so `withMutation`. Used for inverse edits, rollback, refresh and reset. P56 reworded.
3. S23 (was S20) is no longer blocked: the overlay writes `NSValueTransformer.Type` (the `.tbd` mangling is the Objective-C name), no darling-foundation
   PR. `NSUndoManager` is spelled as such (no apinotes rename). The P9 premise stays corrected.
4. Tests: a test-only `-enable-testing` build of the same sources (section 10.1). Reason given there.
5. Section 5.1 step 3: "pending" means any pending change in the context, not only the requested entity.
6. Section 5.2: the Mirror validator is dropped until P43 (also because `persistentModelID` and per-component sort key paths would need
   handling). Only a nil `SortDescriptor.keyPath` is rejected.
7. Section 5.1 step 7: a total order is defined.
8. S2 now declares only empty classes and the migration types; every other member lands with the task that implements it (no real cycle).
9. S7 and S13 split (S9a/S9b, S15/S16). Task count 25.
10. Deleted: the `initializeState` registry, the reserved `sd_history` table, the two-process generation check. SQLite is replaced by an atomic
    whole-file write (section 9.1 weighs it).
11. Model inheritance is out of phase 3: no inheritance in fixtures or tests; the `\Sub.baseProp` versus `\Base.baseProp` mapping is left to
    the inheritance phase (R8).

## 0. Summary of decisions

1. **DefaultStore is self-contained and does not sit on CoreData.** The reasons are capability and risk (section 2). Darling's SQLite store
   cannot hold a SwiftData schema and its other pieces (uniqueness, history) are missing; making CoreData accept one is a store rewrite that
   belongs to #1836's review. DefaultStore keeps committed snapshots in memory and persists them with an atomic whole-file write
   (section 9.1). CoreData is used for exactly one thing: the `Schema` to `NSManagedObjectModel` bridge. This replaces the "ModelContext wraps
   NSManagedObjectContext" lines of `PLAN.md`.
2. **Predicates and sorts are evaluated by Swift, not translated.** Darling's Foundation has `Predicate`, `Predicate.evaluate` and
   `SortDescriptor` (with its public `keyPath`) but not the `NSPredicate(Predicate)` conversion. DefaultStore evaluates a predicate over
   throwaway model instances on snapshots; the context overlays unsaved changes.
3. **One backing-data class** (`ModelBackingData<Model>`, replacing `TransientBackingData`) serves unattached models, context models and the
   store's throwaway models, with a pluggable host. Framework-initiated value changes go through the model's own key paths (section 6.4).
4. **28 tasks**, each one commit of at most 400 lines, every commit builds and exports only members that have a caller or test.
   About 495 of the 749 names still missing from `SwiftData.tbd` belong to this phase; history (235) and about 19 others stay.
5. **Probes P26 to P64** (39 questions only a Mac can answer), section 12.

## 1. Facts the design rests on

### 1.1 The public surface (from the interface and `.tbd`)

- `ModelContext` is a non-final public class (its members have vtable entries in the `.tbd`: "dispatch thunk" and "method
  descriptor" names). Every public method therefore must be declared in the class body, with implementations in internal
  extensions. `ModelContainer` is the same. `DefaultStore` and `DefaultSnapshot` are final/struct.
- `ModelContext` is `@unchecked Sendable` unavailable ("contexts cannot be shared across concurrency contexts"); `ModelContainer`
  is `@unchecked Sendable`; `mainContext` is `@MainActor`.
- Names in the `.tbd` that the interface does not show, which therefore still have to be exported: `ModelContainer.deleteAllData()` (deprecated
  rename of `erase`), `ModelContainer.invalidate()`, `ModelContainer.remoteChange` (static `Notification.Name`),
  `ModelContainer.datastoresByIdentifier` (get/set `[String: any DataStore]`), `ModelContext.reset()`,
  `ModelContext._trackAccessors` (get/set `Bool`), `ModelContext._readAttributePathsFor(_:)` and `_readRelationshipPathsFor(_:)`
  (each `Set<PartialKeyPath<T>>`), `PersistentModel.markDirty()`, `FetchDescriptor.returnModelsAsFutures` and
  `.triggerObservationChanges` (both `Bool`, get/set), `Schema._coreDataManagedObjectModel(mergedWith: Any) -> Any?`,
  `static Schema._coreDataManagedObjectModel(for: [any PersistentModel.Type], mergedWith: Any) -> Any?`,
  `Schema._coreDataMakeManagedObjectModel() -> Any?`, `static Schema._coreDataMakeManagedObjectModel([any PersistentModel.Type]) -> Any?`.
  The `Any`-typed signatures are how SwiftData avoids importing CoreData; `_SwiftData_CoreData` adds the typed
  `NSManagedObjectModel.makeManagedObjectModel(for:mergedWith:)` wrappers (4 names, static and instance, for `Schema` and
  `[any PersistentModel.Type]`/variadic).
- `DataStoreFetchRequest`, `DataStoreFetchResult` (public init), `DataStoreSaveChangesRequest`, `DataStoreBatchDeleteRequest` and
  `EditingState` have no public initializer except `DataStoreFetchResult.init` and `DataStoreSaveChangesResult.init`: the context
  makes requests, a store makes results. `DataStoreSaveChangesResult` is a final class.
- `DefaultStore` conforms to `DataStore`, `DataStoreBatching` and (macOS 15) `HistoryProviding`; `Configuration = ModelConfiguration`,
  `Snapshot = DefaultSnapshot`. `ModelConfiguration` conforms to `DataStoreConfiguration` (`Store = DefaultStore`).
- `DataStoreError` has four cases: `unsupportedFeature`, `preferInMemoryFilter`, `preferInMemorySort`, `invalidPredicate`.
- The remaining names by group, from the demangled `.tbd`: FetchDescriptor and FetchResultsCollection 70, DataStore family and
  ModelConfiguration conformance 150, DefaultSnapshot 16, DefaultStore 28, ModelContainer 52, ModelContext 101 (shell 33,
  state 26, save 22, fetch 14, autosave and undo 14, `_read...`/`_trackAccessors` 11, counted partly in other groups),
  PersistentModel members 7, actors 43, MigrationStage and SchemaMigrationPlan 23, `Schema._coreData` 4, ValueTransformer 1.
  Total 495. History: 235.

### 1.2 What the implemented sources already give us

- `Schema.PropertyMetadata` (`name`, `keypath`, `defaultValue`, `metadata`) is the only runtime link between a model type and its
  properties. `Schema.entity(describing:)` caches an `Entity` per type; I add a process-wide registry `entityName -> model type`
  there (a hook in `describeUncached`), which hydration needs.
- `PersistentIdentifier` has an internal `ID` of (storeIdentifier?, entityName, primaryKeyType, primaryKey as text). A temporary
  identifier has `storeIdentifier == nil` and a UUID key. `identifier(for:entityName:primaryKey:)` is the public way to make
  permanent ones, which DefaultStore uses.
- `TransientBackingData` keeps `[AnyKeyPath: Any]` and answers defaults from `schemaMetadata`.
- The test harness is a plain Swift program that prints `PASS: <marker>`, with hand-written models (no `@Model` plugin on the Linux
  host). All new tests follow that pattern.

### 1.3 Foundation in Darling (what is and is not there)

| Needed | State | Evidence |
|---|---|---|
| `Predicate`, `PredicateExpressions.*`, `Predicate.evaluate`, `#Predicate` runtime | compiled from swift-foundation 6.3.3 | `overlays/swift-foundation-sources.cmake:47-77`, `DARLING-CHANGES.md` "Predicate" |
| `Predicate.expression`, `.variable`, `KeyPath.root/.keyPath` public | yes | `Predicate.swift:15-16`, `PredicateExpression.swift:140-148` |
| `NSPredicate(Predicate)` conversion | **not built**: the whole file is `#if FOUNDATION_FRAMEWORK` and needs `Foundation_Private.NSExpression`; PR 386 only fixes NSExpression header shapes | `NSPredicateConversion.swift:13-15` |
| Conversion could work for `@Model` key paths | **no**: it asks `keyPath._kvcKeyPathString`, which is nil for non-`@objc` Swift properties; macro models are not `@objc` | `NSPredicateConversion.swift:172-190` |
| `SortDescriptor`, `.keyPath`, `.order`, `.stringComparator`, `compare(_:_:)` | compiled with `FOUNDATION_FRAMEWORK` true | `DARLING-CHANGES.md` "Files compiled with FOUNDATION_FRAMEWORK"; `SortDescriptor.swift:186-206` |
| `NSUndoManager`, `NotificationCenter`, `RunLoop` | present (CoreData already uses `NSUndoManager`) | `NSManagedObjectContext.m:391,644-670` |
| `NSValueTransformer` | present in Objective-C (`~/src/darling-foundation/include/Foundation/NSValueTransformer.h`, 302-line `.m`), Swift name `NSValueTransformer`. The `.tbd` mangles `transformable(by:)` with `__C.NSValueTransformer.Type`, so the overlay writes `NSValueTransformer.Type` (identical ABI) and needs no Foundation change. The premise of P9 and of `README.md` ("no NSValueTransformer") is stale | `.tbd` demangle; header |
| libsqlite3 | not used (section 9.1 chooses an atomic file write) | |

Predicate key paths are single component (`KeyPath._validateForPredicateUsage` aborts for multi-component paths), and a chain such as
`$0.owner.name` is a nest of `PredicateExpressions.KeyPath` nodes. Mapping a node's key path to a property is therefore
`schemaMetadata.first { $0.keypath == kp }`, which `Schema` already does for `#Unique`/`#Index`.

## 2. Decision 1: the store

### 2.1 What Darling's CoreData supports today (libfix/coredata-review-fixes, 175778e63)

| Capability | What the code does | Evidence |
|---|---|---|
| SQLite store | `NSAtomicStore` subclass: loads all rows into cache nodes on open, rewrites an object's properties on update. Its own `DarlingCoreData` file format (`darling_metadata/objects/values/edges`), not Apple's | `NSSQLitePersistentStore.m:145-200,253-256,277-340` |
| Entity inheritance in SQLite | rejected (`NSPersistentStoreIncompatibleSchemaError` for abstract, superentity or subentities) | `NSSQLitePersistentStore.m:106` |
| Attribute types in SQLite | only String, Int16/32/64, Boolean, Float, Double, Date, Binary, URI. No Decimal, UUID or Transformable (so no Codable structs, enums or arrays) | `NSSQLitePersistentStore.m:112-116` |
| Relationships in SQLite | must be optional (so no non-optional to-one), non-transient, `minCount 0`, delete rule **nullify only**, mutual inverse, one side to-one and the other to-many (no many-to-many, no one-to-one, no unidirectional) | `NSSQLitePersistentStore.m:127-130` |
| In-memory store | `NSInMemoryPersistentStore : NSXMLPersistentStore`; attributes and relationships are both written to the cache node (relationships are built per object at `updateCacheNode`, filled by the context's save at lines 1696-1706). **My first draft said it drops relationships; that was wrong.** Its `save:` returns YES and nothing is written to disk, so it is not persistent | `NSXMLPersistentStore.m:280-293,456-557`; `NSManagedObjectContext.m:1696-1706` |
| Fetch | full scan of registered objects plus store cache nodes; predicate through `-evaluateWithObject:` (KVC on the managed object); `includesPendingChanges` must be YES; managed-object results only; no `propertiesToFetch`, prefetch or distinct; sort only on scalar attributes with `compare:` | `NSManagedObjectContext.m:940-1073` (checks at 946-955, predicate at 1054) |
| Delete rules | cascade, nullify, no action at `-processPendingChanges`; deny at save (#1836 fixes timing and re-propagation after rollback) | `NSManagedObjectContext.m:1230-1286,1630-1668`; `tests/coredata-delete-rules.m` |
| Uniqueness constraints and indexes | `NSConstraintConflict` is a stub; nothing enforces `uniquenessConstraints`. `NSFetchIndexDescription` exists (new in #1836) but no store uses it | `NSCoreDataAdditions.m:165-172`; `NSFetchIndexDescription.m` |
| Persistent history | stubs returning nil and 0 | `NSCoreDataAdditions.m:96-120` |
| Undo, parent contexts, merge notifications, validation, store replacement | present and tested | `NSManagedObjectContext.m`, `tests/` |

### 2.2 Why not build on it

The reasons are capability and risk. The protocol shape is not one: a thin adapter that implements `DataStore` over a CoreData stack would
also satisfy it, so that point is withdrawn.

1. **Capability of the only persistent store.** A SwiftData schema routinely uses what the SQLite store rejects: cascade and deny rules,
   many-to-many and unidirectional relationships, non-optional to-one and `minCount > 0`, Codable struct and enum attributes, UUID, Decimal
   (macOS 26 adds model inheritance). The in-memory store has no such structural limits but is not persistent, so it cannot serve the default configuration (a file in Application Support).
2. **Missing pieces SwiftData needs regardless of store**: uniqueness enforcement with upsert, indexes, history, and exact delete-rule and
   validation errors (SwiftData-specific `SwiftDataError`s). Each would be new CoreData work on top of #1836's review surface.
3. **Risk.** Every CoreData gap would become a blocker on #1836 landing and on a new storage engine there; a self-contained store is
   independent of both and is small (snapshot table plus atomic file write).
4. **File compatibility is moot.** Darling's CoreData already writes its own format (`NSSQLitePersistentStore.m:253-256`); a store file is
   never shared with a Mac either way, so using CoreData would buy no interchange.

### 2.3 What CoreData is still used for

Only `Schema._coreData...` and `_SwiftData_CoreData` (section 4.2), for apps that mix Core Data and SwiftData
(`NSManagedObjectModel.makeManagedObjectModel(for:)`). It needs the description classes, which exist, and for indexes `NSFetchIndexDescription` from #1836.

### 2.4 Cost and limitations of the decision, stated

- We write a small storage engine, deliberately simple (all committed objects in memory, atomic file write). Memory and per-save cost grow with
  store size (R5).
- **Core Data and SwiftData cannot coexist on one store URL**: Apple SwiftData stores are Core Data stores underneath, so an app that opens the same
  file with both works on a Mac. Darling's DefaultStore file is not a Core Data store, and Darling's Core Data would reject ours. Recorded as a limitation.
- **`ModelConfiguration(url:)` pointing at an existing Core Data store**: ours throws `loadIssueModelContainer` (format check); Apple would open it
  (probe P64 asks what it does with a plain Core Data store, with and without a matching model).

## 3. Architecture

```
  @Model class (macro code)           ModelContext (not Sendable, one thread/executor)
    getValue/setValue  ------------>   identity map, pending sets, undo, autosave, notifications
          |                                   |  DataStoreFetchRequest / DataStoreSaveChangesRequest
          v                                   v
  ModelBackingData<Model>   <--- host ---  ModelContainer ---- stores by configuration ----> any DataStore
   typed value cache + stored baseline                            DefaultStore (final class, lock)
   relationship identifiers                                         DefaultSnapshot table (committed)
                                                                    StoreFile (atomic whole-file write, optional)
```

Ownership and threading:

- `ModelContainer` owns the schema, the configurations, the stores (`datastoresByIdentifier`), a weak list of contexts, and the
  lazily made `mainContext`. It is thread-safe (one lock). It routes an entity name to the store whose configuration schema contains
  it.
- `ModelContext` is single-threaded by contract; it takes no lock except on the container and stores. Its identity map is
  `[PersistentIdentifier: weak model]`; models that are inserted, changed or deleted are also held strongly in pending sets until save
  or rollback (CoreData's rule; it keeps relationship cycles from leaking and lets clean models be re-hydrated from a snapshot).
- `DefaultStore` is a final class with one `NSLock`; all public methods lock. It never calls back into a context while holding it.
- Models hold their backing data strongly; backing data holds its context weakly (the context is the host).

### 3.1 Why one backing-data class with a host

`createBackingData()` returns `some BackingData<P>`. The model's `init` (macro) creates backing data before any context exists, so the
type must work unattached. At `insert` the same object is attached to the context (set `host`), so identity and typed values survive.
Hydrating from a snapshot makes a `ModelBackingData` whose baseline is the snapshot and whose typed cache is empty. DefaultStore makes
throwaway ones with a read-only host to evaluate predicates. Three behaviours, one class, no conversion step. `TransientBackingData`
is renamed and extended, not duplicated.

## 4. Schema mapping

### 4.1 Schema to the persisted description (DefaultStore)

DefaultStore does not persist `Schema`'s Codable form: that one stores module-qualified Swift type names and fails to decode when a
type has since been removed or renamed (`_typeByName`), which is exactly when migration needs it. It writes its own `StoredSchema`
(JSON in the store file): per entity name, superentity name, per property name, kind (attribute or relationship), `typeKey` (a coarse
class: int, double, bool, string, data, date, uuid, url, decimal, json), optional flag, default text, `originalName`, and for
relationships the destination, to-many flag, delete rule, inverse name, min and max counts; plus unique constraints and index
name lists; plus `Schema.version`. Comparing two `StoredSchema` values is how DefaultStore decides "same, lightweight-migratable, or
incompatible" (section 8.3).

Type classification of an attribute (decided from `Schema.Attribute.valueType` unwrapped from `Optional`):

| Swift type | StoredValue | Note |
|---|---|---|
| `Bool` | bool | |
| `Int`, `Int8...Int64`, `UInt8...UInt32` | int (Int64) | `UInt`, `UInt64` above `Int64.max` go to json |
| `Float`, `Double` | double | |
| `String` | string | |
| `Date` | date as `timeIntervalSinceReferenceDate` double | |
| `Data` | data | `externalStorage` stays inline in phase 3 |
| `UUID` | uuid (string) | |
| `URL` | url (string) | |
| `Decimal` | string (`description`) | exact; round trips with `Decimal(string:)` |
| `RawRepresentable` enum, `Codable` struct, array, dictionary, `Schema.CompositeAttribute` value | json (`JSONEncoder` output) | one codec for all Codable; fragments are allowed |
| `.transformable(by: name)` | data, produced by `NSValueTransformer(forName:)` | needs task S23 |
| `@Transient` | not in `schemaMetadata`, never stored | |

Relationships are `.ref(PersistentIdentifier?)` (to-one) or `.refs([PersistentIdentifier])` (to-many, ordered as the array was set;
probe P35 asks whether Apple keeps order for unordered to-many). Unidirectional and many-to-many are plain: a to-many side with no
inverse simply has its own list.

Unique and index lists come from `Entity.uniquenessConstraints`, `Entity.indices` and attributes with `.unique`. In phase 3,
uniqueness is enforced by DefaultStore at save with in-memory hash maps built at load; indices are recorded in `StoredSchema`
and are no-ops until SQL pushdown exists (stated, not hidden).

### 4.2 Schema to NSManagedObjectModel (`Schema._coreData...`, `_SwiftData_CoreData`)

`Schema._coreDataMakeManagedObjectModel()` builds a fresh `NSManagedObjectModel` from `entities`; `_coreDataManagedObjectModel(mergedWith:)`
builds it and merges it with the given model (the parameter is `Any`, an `NSManagedObjectModel` in practice); the static forms take model types
and build a `Schema` first. All four return `Any?`; the overlay file `_SwiftData_CoreData/CoreDataBridge.swift` calls them and casts to
`NSManagedObjectModel`, and defines the four typed `makeManagedObjectModel` names. The builder lives in `SwiftData` (it must, the `.tbd`
exports the `Schema` methods) and references CoreData only through the Objective-C runtime by class name
(`NSClassFromString`, `perform`/KVC) or through the `_SwiftCoreDataOverlayShims` module that `overlays/CoreData` already has, so
`SwiftData.framework` does not link CoreData. Decide at S24 which of the two; the shim route is preferred because the Objective-C
runtime route cannot create `NSFetchIndexElementDescription` ergonomically.

| Schema | NSManagedObjectModel | Notes |
|---|---|---|
| `Entity.name` | `NSEntityDescription.name`, `managedObjectClassName = "NSManagedObject"` | model types are not NSManagedObject subclasses; the class name is the entity name only when Apple's probe (P61) says so |
| `superentityName`, `subentities` | `superentity`/`subentities` (set via `NSEntityDescription.subentities`) | |
| `Attribute` | `NSAttributeDescription` (`name`, `isOptional`, `defaultValue`) | `isTransient` never set |
| Bool, Int, Int8...Int64 | `.booleanAttributeType`, `.integer64AttributeType` (Int16 and Int32 by width) | `Int` is 64 bit |
| Float, Double, Decimal | `.floatAttributeType`, `.doubleAttributeType`, `.decimalAttributeType` | |
| String, Date, Data, UUID, URL | string, date, binary, UUID, URI types | |
| Codable struct, enum, array, dictionary | `.transformableAttributeType` with `valueTransformerName` for the Codable adapter; P61 asks Apple's choice | |
| `.unique` option, `Entity.uniquenessConstraints` | `NSEntityDescription.uniquenessConstraints = [[name]]` | needs nothing from #1836 |
| `Entity.indices` | `NSFetchIndexDescription(name:elements:)` per index (binary elements; rtree not mapped) | needs #1836's `NSFetchIndexDescription` |
| `.externalStorage` | `allowsExternalBinaryDataStorage` | |
| `.preserveValueOnDeletion` | `preservesValueInHistoryOnDeletion` | |
| `.allowsCloudEncryption` | `allowsCloudEncryption` | |
| `.ephemeral` | `isTransient` stays NO; recorded in `userInfo` (P62) | |
| `.spotlight` | `isIndexedBySpotlight` | deprecated on macOS 26 |
| `Relationship` | `NSRelationshipDescription`: `destinationEntity`, `isOptional`, `minCount`, `maxCount`, `inverseRelationship` (by `inverseName`) | to-many iff the value type is a `RelationshipCollection`, then `maxCount = 0` |
| `deleteRule` | `.noAction`, `.nullify`, `.cascade`, `.deny` one to one | |
| `hashModifier` | `versionHashModifier` | |

Merging: entities of the other model are copied into the result; a name clash raises the same error as `NSManagedObjectModel(byMerging:)`.
The Mac probes P61 and P62 pin entity class names, transformer names and ephemeral handling. This path never reads or writes a store.

## 5. FetchDescriptor, Predicate and SortDescriptor

### 5.1 Pipeline

```
context.fetch(descriptor)
  1. processPendingChanges()
  2. reject a sortBy descriptor whose keyPath is nil (unsupportedSortDescriptor); nothing else is validated before evaluation (5.2)
  3. pending = the context has ANY unsaved change (insert, edit, delete) in any entity: a predicate that crosses a
     relationship ($0.owner.name) depends on other entities' edits, so reachability analysis is not attempted
  4. if includePendingChanges and not pending -> request = descriptor (limit and offset pass through)
     else                                      -> request = descriptor without fetchLimit and fetchOffset
  5. result = store.fetch(DataStoreFetchRequest(descriptor: request, editingState))
  6. models = hydrate(result.fetchedSnapshots)  (identity map: same instance for the same identifier)
  7. if includePendingChanges and pending: drop deleted models; for every registered inserted or changed model of a requested type, evaluate the
     predicate on the live model and add or drop it; then order and window as in 5.1.1
  8. return [T]
```

**5.1.1 Total order.** Rows are ordered by the descriptor's `sortBy` chain; ties and the no-sort case use the **base order**: committed rows by
(entity name, primary key) as the store returns them, then unsaved inserts in insertion order (a counter on the backing data). An edited
committed row keeps its committed position. `fetchOffset` then `fetchLimit` apply to the final order. The same base order is used by
the store (tie-break by key) so a pending-free fetch and a pending-overlay fetch agree.

Store side (`DefaultStore.fetch`):

1. Entity set = the requested entity name (inheritance is rejected at store init, so `includeSubclasses` has nothing to include).
2. For every committed snapshot of that entity, make a throwaway model (`Model.init(backingData:)` over a `ModelBackingData` with a read-only host that
   resolves relationship identifiers to other throwaway models from the same table, cached per call) and call `predicate.evaluate(model)`. A predicate
   that throws makes the whole fetch throw that error.
3. Sort survivors with `SortDescriptor.compare(_:_:)` chained across descriptors, ties by base order.
4. Apply `fetchOffset` then `fetchLimit`.
5. `relatedSnapshots` is filled for `relationshipKeyPathsForPrefetching` only; `propertiesToFetch` is a hint and ignored (all values are in memory).
   `fetchCount` and `fetchIdentifiers` share steps 1 to 4.

`includePendingChanges == false`: results come from the store only, so unsaved inserts are absent and unsaved edits do not move rows in or out
(the store compares committed values). Probe P26.

Errors: `unsupportedSortDescriptor` (nil key path), `includePendingChangesWithBatchSize` (batch size with `includePendingChanges`, P26),
`sortingPendingChangesWithIdentifiers` (identifier fetch with sort while pending, P26). `unsupportedPredicate` and `unsupportedKeyPath` are not
thrown in phase 3; a predicate that Swift cannot evaluate surfaces its own error. P43 decides what to reject.
`DataStoreError.preferInMemoryFilter`/`preferInMemorySort` are handled by the context for **custom** stores: on either error it repeats the
request without predicate or without sort and does that step itself (probe P46 asks whether Apple does this). DefaultStore never throws them.

### 5.2 Validation (deferred)

The earlier design walked the predicate with `Mirror` to check key paths against `schemaMetadata`. It is dropped until P43 tells us what Apple
rejects, because the check as designed was wrong in two places: `persistentModelID`/`id` are legal predicate key paths yet are not in
`schemaMetadata`, and a sort key path may have several components (`SortDescriptor.swift:186` returns any `PartialKeyPath`), so it cannot be
looked up whole. If P43 shows Apple throws for transient properties, add a check that maps each component, allowing `persistentModelID`.

### 5.3 What this gives up, and what it buys

Apple pushes most predicates to SQLite, so nil handling, string comparison and collation can differ from Swift's (`x != "a"` on nil,
`localizedStandardContains`, case folding). Swift evaluation gives the Foundation semantics apps are written against in tests and in
`#Predicate` documentation. Probe P44 and P45 compare the two on a Mac and individual operators can be rejected or wrapped to emulate SQL null rules if a difference matters. The code is smaller than a
predicate compiler and exact for everything Foundation can express. A SQL translator over the same tree is a future optimisation,
and the node visitor technique to build it is the one swift-foundation's own `NSPredicateConversion.swift` uses (extensions of each
`PredicateExpressions` type adopting an internal protocol).

`NSPredicate` conversion is **not** used for the context at all: with no `_kvcKeyPathString` for Swift properties it could not map
`@Model` key paths (section 1.3).

### 5.4 FetchDescriptor and FetchResultsCollection

`FetchDescriptor<T>` is a plain struct of the interface's fields plus `returnModelsAsFutures` and `triggerObservationChanges`
(both only stored; probes P27 and P56 for effects). Defaults: `includePendingChanges = true` (probe P26), `propertiesToFetch` and
`relationshipKeyPathsForPrefetching` empty, `fetchLimit` and `fetchOffset` nil, `sortBy` empty. `Equatable` (macOS 26) compares
fields, with predicates compared by their `description` (probe P27).
`FetchResultsCollection<Element>` is a `RandomAccessCollection` over `[PersistentIdentifier]` with a loader closure
`(Range<Int>) -> [Element]`; it loads the batch that contains an accessed index and keeps the last batch (for `batchSize` fetches).
For `Element == PersistentIdentifier` the loader is the identity.

## 6. BackingData flow

### 6.1 What the macro-generated code calls (public expansion, no private source)

The `@Model` macro's declared names are `_$backingData`, `persistentBackingData`, `schemaMetadata`, `init`, `_$observationRegistrar`,
`access`, `withMutation` (interface line 487). A stored property `var name: String` becomes accessors that (get) call
`access(keyPath:)` and `self.getValue(forKey: \.name)`, (set) call `withMutation(keyPath:)` around `self.setValue(forKey: \.name, to:)`,
and an `init` accessor that calls `_$backingData.setValue(forKey: \.name, to: initialValue)`. A to-one is `getValue(forKey:)` with a
`PersistentModel` value, a to-many with a `RelationshipCollection` value, a transformable with `getTransformableValue`. The model's
initializer is `init(backingData:)` and stores the backing data through the `persistentBackingData` setter.
`@Model` does not call anything that registers the model with a context; `ModelContext.insert` does.
