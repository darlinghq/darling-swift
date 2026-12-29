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
- Names in the `.tbd` that the interface does not show, which therefore still have to be exported: `ModelContainer.invalidate()`, `ModelContainer.remoteChange` (static `Notification.Name`),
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

- `ModelContainer` owns the schema, the configurations, the stores (`datastoresByIdentifier`) and the lazily made `mainContext`;
  S16 adds a weak list of the other contexts, to tell them of an erase. It is thread-safe (one lock). It routes an entity name to the store whose configuration schema contains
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
uniqueness is enforced by DefaultStore at save with hash maps built at each save; indices are recorded in `StoredSchema`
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

Rows whose references lead nowhere (`PROBES.md` P69). macOS ends the process when saving a reference to another store; here a
fetch that follows one traps, and the save path (S13, S15) must refuse it first. A required to-one whose target was deleted
is saved by both. A model's getter cannot throw, and a stand-in model with made-up values could wrongly match, so the store
fails the fetch with `modelValidationFailure` before evaluating, when some row has the relationship empty and the predicate
names it, or a sort path that is neither a stored property nor `persistentModelID` belongs to a type that leads to that row's
entity (`id` counts as such a path: generic code cannot recognise it). A predicate inside another one is searched too; the test
programs leave that out, because it needs `Predicate: Codable`, which Darling's Foundation lacks. The refusal covers the whole fetch, also when another part of the predicate already decides the row. macOS instead
matches nothing and sorts the row. A computed property that reads the relationship still traps, and a path formed through a
protocol in generic code may be missed and then ends the process in the same way. A context that strips the offset because of pending changes (S17)
must itself refuse a negative one.

Measured on macOS for S9 (`PROBES.md` P43 to P45 and P68), after this section was written: a limit of zero or less is no limit;
a negative offset fails; the identifier-sort error needs no pending change. Evaluation keeps Swift's nil semantics where macOS
keeps SQL's. The nil key path check is the store's; the two pending-change errors belong to the context (S17).

Errors: `unsupportedSortDescriptor` (nil key path), `includePendingChangesWithBatchSize` (batch size with `includePendingChanges`, P26),
`sortingPendingChangesWithIdentifiers` (identifier fetch with sort while pending, P26). `unsupportedKeyPath` is
thrown only for a prefetched key path that is not a relationship, `unsupportedPredicate` not at all in phase 3; a predicate that Swift cannot evaluate surfaces its own error. P43 decides what to reject.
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

### 6.2 The `ModelBackingData<Model>` class (internal, final)

State per object:

- `modelID: PersistentIdentifier?` (the `BackingData.persistentModelID` requirement).
- `baseline: [String: StoredValue]` (the last snapshot loaded or saved; empty for an unattached object).
- `typed: [String: Any]` (values read or written through `getValue`/`setValue`, keyed by property name).
- `changed: Set<String>` (properties set since the baseline).
- `host: BackingHost?` (weak for the context). Protocol `BackingHost` has `resolvedModel(for:) -> (any PersistentModel)?`, `registerChange(of:key:added:)`,
  `isReadOnly`, and is implemented by `ModelContext` and by the store's read-only evaluator.
- `isMissing` (made for an identifier nothing is stored under; reads trap). The context's sets say what is inserted or deleted;
  S16 and S18 add what they need of `isDeleted` and `revision` (the store generation of the baseline).

`getValue` family, by overload:

| Overload (interface) | Behaviour |
|---|---|
| `getValue<V: Decodable>(forKey: KeyPath<Model, V>)` attribute | `typed[name]`, else decode `baseline[name]` (fast paths for scalars, JSON otherwise), else the `schemaMetadata` default, else nil for `Optional`, else trap with the existing P7 message |
| `getValue<V: PersistentModel>` / `V?` | read `ref(id)` from `typed`/`baseline`, ask `host.resolvedModel(for: id)`; no host: return what was set (an unattached model holds real objects) |
| `getValue<V: RelationshipCollection, OtherModel>` (with and without `Decodable`) | same with `refs`; build `[Element]`, cast to `V` with the idiom already used in `emptyCollection` (`as? V` also covers `Optional<[Element]>`) |
| `getTransformableValue` | decode `baseline[name]` as data through the named transformer, cache in `typed` |
| `setValue` overloads | store in `typed[name]`, add to `changed`, call `host?.registerChange`; for a relationship also update the **inverse** (6.4) and insert an unattached target into the host's context |
| `setTransformableValue` | store typed value; encoding happens when a snapshot is made |

The snapshot of an object is: for every persisted property, `changed.contains(name) ? encode(typed[name]) : baseline[name]` (typed values
are encoded lazily at snapshot time, so a getter/setter pair costs no encode). `DefaultSnapshot.init(from:relatedBackingDatas:)` casts the
`any BackingData` to an internal `SnapshotSource` protocol that `ModelBackingData` adopts and reads that. A foreign `BackingData`
type cannot be a source; no such type can exist except through the `@Model` macro, which always calls `createBackingData()`.

### 6.3 Lifecycle

1. `Person(name:)`: macro init -> `createBackingData()` -> unattached `ModelBackingData`; `init` accessors set values.
2. `context.insert(person)`: the context assigns the temporary `persistentModelID`, sets `host = context`, registers in
   the identity map and pending-inserted set, and walks relationships: every unattached model reachable through `typed` relationship
   values is inserted too (SwiftData inserts the graph; probe P36).
3. `context.save()`: snapshots for inserted and changed backings -> `store.save` -> result remaps temporary identifiers; the
   context rewrites `modelID` on backings and keys of the identity map, resets `baseline` to the saved snapshot and clears `changed`.
4. `context.fetch`: snapshot -> `Model.init(backingData: ModelBackingData(baseline: snapshot, modelID:))` and a `host`, registered.
5. `context.delete(model)`: pending-deleted set; delete rules run at `processPendingChanges` (section 7.2).
6. Context deinit: backing data keeps `baseline`; reads of attributes keep working, relationship reads return nil/empty (probe P58).

### 6.4 Applying values: inverse edits, rollback, refresh, reset

`Schema.PropertyMetadata.keypath` of a class model is a `ReferenceWritableKeyPath<Model, Value>`. Writing `model[keyPath: kp] = value` runs the macro's
setter, so it fires `withMutation` (Observation) and then calls our `setValue`. The framework therefore changes a model through its own key
path instead of poking backing data, which is the only way to reach the generated registrar.

Mechanism: an internal protocol `ApplyingKeyPath` with one method `apply(to: AnyObject, value: Any)`, adopted retroactively by
`ReferenceWritableKeyPath` (extension in our module; the method opens `Root` and `Value`, casts the object and the value, and assigns).
`ModelBackingData` lists the properties being applied (`applying`); `setValue` of one of them stores the value and nothing else: no change
registration, no inverse recursion, no undo entry. Uses:

- **Inverse edit**: after a relationship set on side A is stored (and registered), the framework builds the new value for side B (ids resolved to
  models through the host, array or optional of the right type) and applies it to B's key path. B's registrar fires; B's backing is marked changed
  explicitly by the framework (applying suppressed the automatic registration) and the edit joins A's undo group.
- **Rollback, refresh from another context, reset**: reset the backing's typed cache and baseline to the new snapshot, then for each key whose value
  differs apply `model[keyPath: kp]` read back into itself (read, then write under `applying`), so Observation fires and the values observers read
  are the new ones. Observers of `willSet` may already see the new value; probe P56 compares with Apple.
  A relationship whose stored destination is gone (erased) is not applied, since reading it back would trap.
- A `schemaMetadata` key path that is not a `ReferenceWritableKeyPath` is a programming error (see Revision 3, item 2): `assertionFailure` plus a log line naming the model and property; there is no silent fallback.

Hydration and the macro's `init` accessor do not apply anything. Cost: one `Any` cast per applied property.

## 7. ModelContext

### 7.1 State

- Identity map `[PersistentIdentifier: WeakModel]`; pending sets `inserted`, `changed`, `deleted` (strong).
- `container`, `editingState` (made with a fresh UUID, `author` mirrors `editingState.author`), `autosaveEnabled`, `undoManager`,
  `_trackAccessors`, store generation per store.
- `init(_ container)` calls `store.initializeState(for: editingState)` on every store;
  `deinit` calls `invalidateState`, holding the stores weakly so that `ModelContainer.invalidate()` still lets them go. A container
  being released ends its main context's editing state first, while its stores are there.
- `Equatable` is identity. `mainContext` autosaves (probe P28 for the default of other contexts).

### 7.2 Operations

- **insert(model)**: 6.3 step 2. Inserting an already inserted or saved-and-registered model is a no-op; a model attached to another context
  is a precondition failure (P36).
- **delete(model)**: moves to pending-deleted, removes from `changed`. Not-yet-saved inserts are simply dropped.
- **processPendingChanges()**: runs before every fetch and save. (a) Delete rules to a fixed point, over the pending deletes and the
  unsaved inserts deleted since the last call: `cascade` deletes the destinations, `nullify` clears both sides of a relationship that
  has an inverse (not where the other side is a required to-one, which cannot be nil), `deny` and `noAction` change nothing. Dropped
  inserts are then taken out of the relationships of pending models. (b) The state is then checked and what a save must refuse is
  listed in the context's `violations`, made anew at each call: a `deny` relationship of a deleted model that holds a model not
  deleted; `minimumModelCount`/`maximumModelCount` (0: no limit) of the to-many relationships of inserted models and the changed
  ones of changed models; a required to-one with an inverse that is emptied or leads to a deleted model, and any that leads to a
  dropped insert. (c) Undo grouping boundary (S20).
  Timing follows CoreData's (at `processPendingChanges`, not at `delete`; `tests/coredata-delete-rules.m`). Probes P34, P38.
- **Inverses** are maintained at once, when a relationship of a held model is set and when a model is inserted, with the rule the
  store uses (`Schema.relationshipPairs`, P35), by applying the value to the other side. Setting `child.parent = p` reads and
  writes `p`'s array, so it is O(n) in its n children each time. A cascade follows a relationship that has an inverse only where
  the other side still holds the model, and never reaches a model of another context. Only the property being applied is not
  heard: an observer that sets that same property then, also through its other side, is overwritten. Inverse-linked models refer to each other, so discarded
  inserts keep each other alive.
- **save()** (S15, `ModelContextSave.swift`): with nothing pending it does nothing and posts nothing. Else `willSave`, then
  `processPendingChanges` and a throw (`modelValidationFailure`) on recorded violations. Per store: a changed model is written as
  the store's `cachedSnapshots` row (a `DefaultSnapshot` only) with the properties it set, so it keeps what others saved in the rest;
  of a to-many only the members added and removed since the baseline are applied to the row's list. The baseline moves only when
  the save succeeds. Inserts are sent in the order they were made. Dropped inserts have their rules applied first. Then, before any store is called, every pending model must give its values, and a reference into another
  store or a required to-one without an inverse that was never given is refused. The requests are built (a related backing data a
  snapshot reports and no context holds is inserted, and the whole step is made again, each identifier once and 10 rounds at most), and the stores save in the
  order of their names. After each store: the pending sets let go of its models, remapped identifiers are moved, the written values become the
  baselines (the entries of changed properties are dropped, so the context holds no model strongly), deleted and remapped references
  are rewritten in every registered baseline, and the store's rows are read back (`cachedSnapshots`, `snapshotsToReregister`), so
  a reference the store dropped reads as nil. A property set while the store saves stays changed. A store that gives an insert no
  identifier fails the save. A store that throws leaves its models
  and the later stores' pending; what earlier ones saved stays saved and is reported by `didSave`, and the error is thrown.
  A save asked for by an observer of a running save does nothing: it is part of it. A store that is no `DefaultStore` may give no row
  back, so its models keep the related objects they were given.
  `didSave` carries `insertedIdentifiers`, `updatedIdentifiers` and `deletedIdentifiers` as arrays of permanent identifiers (P50).
  When a remapped identifier already has a registered object, that one stays on the row and the other takes its backing data
  (P37). A model deleted by a save and inserted again is a new one, with a new temporary identifier.
- **rollback()**: discard inserts (forget them), restore `baseline`, clear `changed`/`deleted`.
  **reset()** additionally forgets everything registered and posts `didSave` with
  `invalidatedAllIdentifiers` holding the forgotten identifiers (P50, P52).
- **transaction(block:)**: run the block with autosave off, then `save()`; if the block throws, `rollback()` and rethrow (P39).
  `rollback` also takes back what was pending before the block. An error of the save leaves the changes pending.
- **model(for:)**: registered instance, else hydrate from `store.cachedSnapshots(for:editingState:)`, else a faulted model whose first read
  traps; **registeredModel(for:)**: registered instance or nil (P33).
- **insertedModelsArray / changedModelsArray / deletedModelsArray**: from the pending sets.
- **fetch family, enumerate, delete(model:where:includeSubclasses:)**: section 5.1. `delete(model:where:)` hands a `DataStoreBatching`
  store the batch request: it takes effect at once, without the pending changes, and `DefaultStore` applies the delete rules, as
  macOS does (P40). Any other store gets a fetch, `delete` of each model, then `save()`.
  `enumerate` fetches identifiers, then hydrates `batchSize` at a time with `cachedSnapshots`; models are released between batches unless
  `allowEscapingMutations` (P41).
- **Cross-context refresh** (pull, never push, because contexts are single-threaded): each store reports a generation (DefaultStore: an
  `Int` bumped per committed save, plus the last generation per identifier). On `fetch`, `model(for:)`, `processPendingChanges` and `save`
  the context asks DefaultStore (through an internal protocol, not the public one) which registered identifiers changed since its last sync and
  replaces the baseline of those that have no local `changed` keys; dirty objects keep local values (property-level last writer wins,
  P57). Custom stores get refresh only through fetch results.

### 7.3 `PersistentModel` members that need a context

| Member | Implementation |
|---|---|
| `modelContext` | `(persistentBackingData as? any HostedBackingData)?.host as? ModelContext`, nil when unattached or after the context died (P30) |
| `hasChanges` | the backing is in the context's inserted, changed or deleted set (P30: unattached models report false) |
| `isDeleted` | the backing's `isDeleted` flag, which stays set after the delete is saved (P30) |
| `markDirty()` | `@_spi(SwiftDataPrivate)`, exported (listed in the `.tbd`); adds the backing to the changed set with an empty key set so the next save includes its snapshot and `changedModelsArray`/`updatedIdentifiers` contain it (P31) |
| `_readAttributePathsFor`, `_readRelationshipPathsFor`, `_trackAccessors` | the first two return the key paths of `schemaMetadata` split by `metadata is Attribute/Relationship`; `_trackAccessors` is a stored flag, effect probed (P56) |

These are extension members of `PersistentModel` and need no vtable.

### 7.4 Autosave

`autosaveEnabled` is true on `mainContext`; other contexts default to P28's answer. When a context with autosave on gets its first
unsaved change in a run loop pass, it schedules one `RunLoop.current.perform(inModes: [.common])` that runs `processPendingChanges` then `save`,
coalescing further changes. A failed autosave is logged and leaves changes pending. The context also saves on `NSApplicationWillTerminateNotification` and
`NSApplicationWillResignActiveNotification`, subscribed by name so the framework does not link AppKit. A context on a thread without a
spinning run loop never autosaves (documented; the usual case is the main thread or a `@ModelActor`, where the caller saves). Probe P28.

### 7.5 Undo

`undoManager` is nil by default (probe P29; SwiftUI assigns one). When set, every registered change creates an undo entry: property edits
(old and new value, per property, by backing id), inserts (undo deletes), deletes (undo re-registers the model with its backing), in the
manager's current group (CoreData groups per run-loop event unless the manager says otherwise, and the cocotron fix already pins
registration without an open group on macOS). Undo and redo apply through the same path with registration disabled, then call
`processPendingChanges`. Inverse-side edits belong to the edit that caused them.

### 7.6 ModelActor and executors

`ModelActor` is already a protocol of the public surface; the `@ModelActor` macro creates `modelContainer`, `modelExecutor` and
`init(modelContainer:)`, which makes `DefaultSerialModelExecutor(modelContext: ModelContext(container))`. We provide:

- `DefaultSerialModelExecutor`: a final-style class owning a private serial `DispatchQueue`; `enqueue(_ job: __owned ExecutorJob)` converts
  the job to `UnownedJob` and runs it with `runSynchronously(on: asUnownedSerialExecutor())` on that queue; `asUnownedSerialExecutor()`
  returns `UnownedSerialExecutor(ordinary: self)`. `modelContext` is a stored `let`.
- `ModelActor.unownedExecutor`: `(modelExecutor as? any SerialModelExecutor)?.asUnownedSerialExecutor()`, trapping with a clear message for a non-serial executor.
- `ModelActor.modelContext`: `modelExecutor.modelContext`.
- `ModelActor` subscript `[id, as: T.Type]`: `registeredModel(for:)`, else `model(for:) as? T` (P55).

History (`fetchHistory`, `deleteHistory`, `DefaultStore: HistoryProviding`) is phase 5; phase 5 adds its own records to the store file then (the format has a version field).

## 8. ModelContainer, configuration, migration

### 8.1 Container initialisation (`init(for:migrationPlan:configurations:)` and the `DataStoreConfiguration` forms)

1. The schema is the one given, or made of the given types and those their relationships reach (`Schema.init`, as macOS, P51). A migration plan is kept and handed to the stores; its schemas are not looked at
   until S22, so a plan whose last schema is the current one opens and a file of another schema fails with `loadIssueModelContainer`.
   The `DataStoreConfiguration` forms take no plan.
2. No configuration, or an empty list: one default `ModelConfiguration()` (measured, P51). A configuration with no schema gets the container's.
3. The checks, in macOS's order (P51), all before the first store is opened:
   - two configurations with one name, or two files with one path (links resolved): `duplicateConfiguration`. macOS accepts some of
     these and then crashes; Darling refuses them all;
   - an entity of a configuration that the container does not have (compared by name): `configurationSchemaNotFoundInContainerSchema`;
   - `validate()` of each configuration (8.2);
   - an entity of the container that no configuration has: `loadIssueModelContainer`. macOS opens such a container and crashes at the
     first insert of that entity;
   - for each `ModelConfiguration`, `DefaultStore.check`: the schema can be kept (no inheritance), and its file, if it exists, is a store of
     that schema; a read-only one must exist. Nothing is created or written.
4. The stores are opened in the order given: `DefaultStore(config)` for `ModelConfiguration`, `C.Store(c, migrationPlan:)` for another.
   Any failure is `loadIssueModelContainer`; two stores with one identifier (copies of one file) are `duplicateConfiguration`.
   A failure here leaves files that hold a store as they were, but a new store opened before it has been written: its file, missing or
   empty before, stays, without rows. Causes: a custom store that
   fails, a directory that cannot be written to, or two new paths that the file system takes for one (another case of a name). A custom
   store's initializer may write what it likes.
5. Routing: macOS accepts an entity in two configurations and keeps it in the one with more entities, in either order (P51). Darling does
   the same, and among equals takes the first given (guess). Reordering such configurations therefore moves the entity to another
   store; the rows saved before stay where they are.
   `datastoresByIdentifier` holds the stores. Setting it, or `configurations`, opens nothing and moves no entity.

`mainContext` is made on first access (`@MainActor`). The container holds it and it does not hold the container (P65), so there is no
cycle; it traps if used after its container is gone. Any other context holds its container, and the container holds none of them.
`autosaveEnabled` is true on both (P28). `erase()` calls `erase()` of every store, in the order of their names. Before the first
it requires of every `DefaultStore` that it may save and that its file is there, is still this store and can be written over; if not, it
throws and erases none (macOS erases a read-only one, P52; Darling does not). A custom store that throws, or a write that fails or is
overtaken, can still leave earlier stores erased. After an erase the container stays usable; on macOS 26.7.3 the file stays without rows, but a save through the
same container crashes (P52). `deleteAllData()` is `erase()` with
the error dropped. `invalidate()` lets the stores go, after which `erase()` throws `loadIssueModelContainer`; no file is touched.
`==` is identity (P65). `remoteChange` is a name only; nothing posts it. Telling live contexts about an erase is S16.

### 8.2 `ModelConfiguration: DataStoreConfiguration`

`schema` already exists as a `var`. `validate()` has the name rule above and `allowsSave == false` is enforced by DefaultStore
(save throws, P38). The in-memory configuration's URL is `/dev/null` (phase 2 decision); DefaultStore keys an in-memory
database by the container, not the URL.

### 8.3 Migration (`MigrationStage`, `SchemaMigrationPlan`)

`MigrationStage` and `SchemaMigrationPlan` are declarations (already specified by the interface). Behaviour, in `DefaultStore.init`:

1. A new or empty file: write `StoredSchema` and version; done.
2. An existing file (until S22 only the reading-shape comparison of section 9.1 is made, and a difference fails the open): compare the stored `StoredSchema` with the requested one.
   - Equal: open.
   - Different without a plan: attempt lightweight inference: adding an optional or defaulted attribute, removing an attribute,
     adding or removing an entity or relationship, renaming an attribute through `originalName`; anything else
     (type change, required attribute with no default, relationship rule change that would orphan data) throws `loadIssueModelContainer`.
   - Different with a plan: locate the stored `Schema.Version` among `plan.schemas`; absent: `unknownSchema`; stored newer than the target:
     `backwardMigration`. Run the stages from the stored version to the target in order. **lightweight** applies the inferred transform to the
     JSON rows. **custom** opens a temporary container for `fromVersion` on the same file, runs `willMigrate(context)`, saves, closes it, applies the
     lightweight transform, opens a temporary container for `toVersion`, runs `didMigrate(context)`, saves. Both run on the same store
     file but outside any open write transaction (DefaultStore commits between steps).
3. Rows are rewritten in one transaction per stage; a failure rolls the stage back and throws.

Entity rename has no `originalName` on `Schema.Entity`; it is a probe (P54). Persisted type changes are never silently converted.

## 9. DefaultStore internals

Layers: `DefaultStore` (protocol surface, one lock) -> `SnapshotTable` (per entity `[Int64 pk: DefaultSnapshot]` and unique-key maps) -> optional `StoreFile`.

**Identifiers.** Store identifier: a UUID text persisted in the file, stable across opens (in-memory: fresh per container). Primary key: `Int64`
per entity from a counter kept in the file; identifier made with `PersistentIdentifier.identifier(for: storeID, entityName:, primaryKey:)`
(key type text is that function's `String(reflecting:)`; P32 asks Apple's key type).

**save(request).**
1. Reject when `configuration.allowsSave == false` with `CocoaError` 513, as macOS through a context (P38).
2. Assign permanent identifiers to inserted snapshots; build `remappedIdentifiers` and rewrite every reference in inserted and updated snapshots
   through `DataStoreSnapshot.copy(persistentIdentifier:remappedIdentifiers:)`.
3. Updates of rows that no longer exist are skipped. Unique constraints (measured, P37 in `PROBES.md`): an updated row that
   takes a value another row keeps is merged into it, and an inserted snapshot that matches a row is an **upsert** of it.
   That row and its identifier stay; the merged or inserted identifier is in `remappedIdentifiers`, and the row and the
   targets whose declared or inferred inverses changed are in `snapshotsToReregister`. An identifier twice in `updated` or in
   `inserted` throws `modelValidationFailure`. nil never matches.
4. Apply deletes; remove references to deleted identifiers from other snapshots (referential cleanup only, and references to rows of this store that do not exist are dropped; the context already applied delete rules and
   sent the neighbours as updates).
5. If a file is configured: under the file's lock, reload the file when another store replaced it, apply the request to a copy
   of the table, write the whole file atomically (9.1), then swap the in-memory table. On failure keep the old table. An empty
   request writes nothing; any other may write although no row differs (an update of a row another store deleted, say).
6. Return `DataStoreSaveChangesResult(for: identifier, remappedIdentifiers:, snapshotsToReregister:)`.

**Other members.** `cachedSnapshots(for:editingState:)` returns committed snapshots for the identifiers that exist. `initializeState` and `invalidateState`
do nothing (the table is shared and holds no per-state data; the defaults from the protocol extension would also do, but `DefaultStore` exports its own
names, so they are empty methods, and P49 asks what Apple keeps there). `erase()` clears the table and rewrites the file without rows, keeping its identifier and counters (P52: whether Apple
removes the file). `delete(_:)` (batch) selects rows as a fetch does, on a copy and so outside the lock, adds what their cascade
rules lead to, refuses (`modelValidationFailure`) when a deny rule leads to any row or a row that stays would lose a required
to-one that has an inverse (P40), and removes all of them as a `save` of deletes does. A save made meanwhile changes the table's
generation, and the rows are selected again, 100 times at most; the 100th failed selection throws `unsupportedFeature`. An empty save changes
nothing. Delete rules follow each deleted row's own values: a store driven without the other side of a
relationship set keeps those rows. `fetch...`: section 5.1.

### 9.1 Persistence: atomic whole-file write versus SQLite

All committed rows are in memory either way, so the file is only a durability copy, not a query engine. Weighed:

| | Atomic whole-file write | SQLite (libsqlite3) |
|---|---|---|
| Code | one `StoreFile` of about 260 lines: encode table to JSON, write temp file, `fsync`, rename | shim module and header, a dozen C calls, schema, transactions, plus R3 header risk |
| Per-save cost | O(store size) | O(changed rows) |
| Crash safety | rename is atomic: old or new file, never partial | transaction rollback, equal |
| Multi-process | `flock` and reload | locking, but no live sync is implemented either way |
| Queries | none (memory) | none used (memory) |
| Future pushdown | would need a new format | already there |

**Decision: atomic whole-file write.** It is a third of the code, removes the header and linking risk, and every SQLite benefit (partial writes,
queries) is unused in phase 3. The cost is per-save work proportional to the store, which is fine for guest-sized stores and recorded in R5; the file
carries a format version so a later SQLite or pushdown format can migrate it. File: `{format: "DarlingSwiftData", version: 1, storeID, schema
(StoredSchema), counters, objects: {entity: [snapshot JSON]}}`, rows in key order; the `.store` extension is kept.

**Opening** (`StoreFile`). Missing parent directories are made. A missing or empty file is a new store, written at once (as on
macOS, where the file appears when the container is made). With `allowsSave == false` nothing is ever created or written: a
missing or empty file fails the open (the empty one is a guess). A symbolic link that leads nowhere is refused, at open and
at a save. Anything that is not a regular file, not this format and version (a SQLite store of a Mac
included), or does not decode is refused and left as it was. Every object is decoded, and checked: each identifier is of this
store, of the entity it is filed under, with a positive key not above the counter, and none twice; each property is in the
schema and holds its kind of value; each reference into this store leads to a row of the destination entity; no two rows share
a unique value. All of these fail the open with `loadIssueModelContainer`. The class of an attribute's value is not checked.
A row may lack a property of the schema and is loaded: a context's snapshots hold every property, but `save` does not
check that of the rows it is given, and refusing one at open would lose a store that saved without error. Of an entity or property
name the schema repeats, the first counts.

**Schema comparison**, until migration (S22): entity and property names, attribute or relationship, value class (`typeKey`),
optionality, relationship destination and arity, and uniqueness constraints must be equal. The version, default texts (a date
or UUID default differs at each launch), original names, delete rules, inverse names, count limits and indices are not compared.
A value class is coarse, so a change within one passes unnoticed until S22: every type without a class of its own (enums,
Codable structs, collections, `UInt64`) is `json`, and the integers up to `Int64` and `UInt32` are all `int`.

**Sharing.** Several stores, in one process or several, may use one file, as on macOS. A store remembers the file it last read
or wrote (device, inode, size, modification time with nanoseconds, mode, owner, group) and keeps it open so that its inode number is not
given to a later file. Before each fetch, `cachedSnapshots`, save, delete and erase it compares, and reads the file again when
it differs; a reload is checked as an open is, must have the same store identifier, and throws `loadIssueModelContainer`
writing nothing when it fails. A writer holds `flock` on the file's directory across compare, reload, apply, write and rename,
so no extra file is needed (a lock on the store file would not survive the rename). The order of locks is the store's own, then
the directory's; no model code runs under either lock of the file. The comparison is made before the file is encoded and again
just before the rename. A program that takes no lock can still write between that second comparison and the rename, and its
write is then replaced. Not tested on its own: the second comparison, the explicit unlock before closing, and keeping another
owner (it needs a second user).

A save replaces whole rows. An update made from a stale snapshot, by a store or context that did not fetch again, therefore
puts back every value that another store changed in that row meanwhile. A reload says only that the file changed, not which
rows did (there is no generation per identifier), so the context steps (S13, S15, S16) must handle this.

**Writing.** A temporary file `.swiftdata-<UUID>` in the same directory, `fsync`, `rename`, then `fsync` of the directory. The
mode, owner and group of an existing file are kept; a save that cannot give the owner or group back fails. Until the data is
written the temporary file of a rewrite has mode 0600. On failure it is removed and the old table and file stay. A crash can
leave it behind, a full copy of the store, which nothing removes. A rename also separates hard links: the other names keep
the file of before the first save. A file that
vanished is not made again: the save throws (`CocoaError` 134030, as macOS; other causes of that code are a guess), and reads
go on with the rows last seen. A read-only file refuses a save (`CocoaError` 513, as macOS).

**Differences from macOS.** A writable file in a read-only directory is saved by macOS; here the save throws, since the rename
needs the directory. The rename also drops access control lists and extended attributes. A group member cannot save a store
that another user owns, since the file could not keep its owner (what macOS does there was not measured). An empty save writes nothing. The `flock` also serialises the saves of other stores in the same directory.

## 10. Task list

Rules: each task is one commit of at most 400 added plus deleted lines including tests; it lands when its test passes in a Darling guest and
`check-exports.py` (on the shipping build) shows only the intended names newly exported and no `EXTRA`. A task exports a member only if that task
has a test or caller for it; classes are declared early, members arrive with their implementation. Test clients are hand-written models. Fixtures:
`overlays/tests/swiftdata_fixtures.swift` (Person, Pet, Tag for many-to-many, Item with `#Unique` and cascade, Note with a Codable struct, an enum,
UUID, Date, URL attributes; **no inheritance**). New tests: `swiftdata_store.swift`, `swiftdata_context.swift`, `swiftdata_actor.swift`,
`swiftdata_migration.swift`, `swiftdata_customstore.swift`; each prints its own `PASS: SWIFTOVL-SWIFTDATA-<hash>`.

### 10.1 How internal layers are tested

**Choice: a test-only `-enable-testing` build of the same sources** (`build-testing.sh`, same module name, own module dir, not installed, staged
for tests), and tests that need internals use `@testable import SwiftData`. `check-exports.py` runs on the shipping build only.
Why not prove the layers through the public path: the container and context arrive in S12 and S13; S4 to S11 (codec, backing data, snapshot,
store, file) would be untested for eight commits, and later a failure through the public path would not say which layer broke. The cost is a second
build of one framework and the chance that `@testable` misbehaves with library evolution; the first step of S4 is to prove that on a two-line
fixture and, if it fails, to fall back to the public path with S12 and S13 pulled forward.

| # | Task | Files (under `overlays/SwiftData`) | Lines | Exports | Test and proof |
|---|---|---|---|---|---|
| S1 | `FetchDescriptor` (with `returnModelsAsFutures`, `triggerObservationChanges`, macOS 26 `Equatable`) and `FetchResultsCollection` | `FetchDescriptor.swift`, `FetchResultsCollection.swift`, cmake | 220 | 70 | defaults, mutation, equality, collection indexing, loader called once per batch, `RandomAccessCollection` laws; check-exports delta |
| S2 | Empty public classes `ModelContext` and `ModelContainer` (no members yet except what the types need), `MigrationStage`, `SchemaMigrationPlan` | `Migration.swift`, `ModelContext.swift`, `ModelContainer.swift` | 110 | about 35 | a `SchemaMigrationPlan` type with lightweight and custom stages compiles and the closures take a `ModelContext`; check-exports. No real cycle: classes first, members later |
| S3 | `DataStore` family: `DataStoreError`, `EditingState`, `DataStoreSnapshot`, `DataStoreSnapshotCodingKey`, `DataStoreFetchRequest/Result`, `DataStoreSaveChangesRequest/Result`, `DataStoreBatchDeleteRequest`, `DataStore` (+ default extension), `DataStoreBatching`, `DataStoreConfiguration` (+ default `validate`) | `DataStore.swift`, `DataStoreTypes.swift` | 300 | about 145 | `swiftdata_customstore.swift`: a 60-line in-memory type conforming to `DataStore` and `DataStoreBatching`, written from the public docs, compiles (its requirement set equals the SDK's); result initialisers; `EditingState` UUID |
| S4 | `-enable-testing` cmake target and `StoredSchema` (encode, decode, compare, classify equal / lightweight / incompatible) | `swiftdata.cmake`, `StoredSchema.swift` | 230 | 0 | `@testable import` works on a fixture; classification table including a type change and a removed optional attribute |
| S5 | `StoredValue` and its codec: scalar fast paths, Decimal text, JSON fallback, Optional, enum, composite | `StoredValue.swift` | 260 | 0 | every row of 4.1 round trips, nil and optional nil; mutation probe: make Decimal pass through Double, the exact-value test must fail |
| S6a | `ModelBackingData<Model>` replaces `TransientBackingData`; `BackingHost`, `SnapshotSource`, `HostedBackingData`; the entity-type registry hook in `Schema.entity(describing:)` | `Model.swift`, `ModelBackingData.swift` | 300 | 0 | `tests/swiftdata.swift` passes unchanged (regression); changed-key tracking, defaults, to-many cast idiom incl. `Optional<[Pet]>`, snapshot of changed versus baseline values |
| S6b | `ApplyingKeyPath` (retroactive on `ReferenceWritableKeyPath`) and the `isApplying` counter on the backing data; the assertion for a non-writable key path | `ApplyingKeyPath.swift`, `ModelBackingData.swift` | 150 | 0 | applying a value through the key path runs a fixture's setter (which counts calls) and registers no change; a read-then-write refresh fires the setter once |
| S7 | `DefaultSnapshot` (init from backing data collecting related backing data, `copy` with remap, Codable via `DataStoreSnapshotCodingKey`) | `DefaultSnapshot.swift` | 220 | 16 | JSON round trip for every attribute kind, `copy` remaps references only, related backing datas collected |
| S8 | `DefaultStore` core (in-memory): init (throws `DataStoreError.unsupportedFeature` for an entity with a superentity or subentities), identifier/name/schema/configuration, snapshot table, `save` (ids, remap, unique upsert, deletes, cleanup), `cachedSnapshots`, empty state methods, `erase` | `DefaultStore.swift`, `SnapshotTable.swift` | 380 | about 14 | store driven directly through internal request initialisers; a configuration with a subentity throws; insert, update, delete, remap, skipped and repeated updates, dropped references, upsert, merge, inverses, erase; `allowsSave == false` throws |
| S9a | `DefaultStore.fetch`: throwaway-model evaluation, sort chain, base order, offset then limit | `DefaultStoreFetch.swift` | 300 | about 3 | predicates written through the `PredicateExpressions.build_*` builders (as `tests/predicate.swift` does): equality, comparison, and/or/not, optional, string `contains`, to-one traversal; mutation probe: swap offset and limit order |
| S9b | `fetchCount`, `fetchIdentifiers`, prefetch `relatedSnapshots`, nil-key-path sort rejection, `includePendingChanges` store semantics | `DefaultStoreFetch.swift` | 150 | about 3 | counts and identifiers agree with `fetch`; prefetch fills `relatedSnapshots` |
| S10 | `DefaultStore.delete(_:)` (batch), `ModelConfiguration: DataStoreConfiguration` conformance and `validate()` | `DefaultStore.swift`, `ModelConfiguration.swift` | 200 | about 8 | batch delete by predicate and none, with delete rules (P40); `validate` limits (P51) |
| S11 | `StoreFile`: atomic write, open, verify, decode, reload under `flock`; reading-shape check on open (`invalidate` is the container's, S12) | `StoreFile.swift`, `DefaultStore.swift` | 520 (3 commits) | 0 | save, reopen: same rows and identifiers; a bad object throws; a stray temp file is ignored; a failed write leaves the old state; two stores and two processes lose no row |
| S12 | `ModelContainer` initialisers (6), validation, store creation and routing, `datastoresByIdentifier`, `mainContext`, `erase`, `deleteAllData`, `invalidate`, `remoteChange`; `ModelContext`'s initializer, `container`, `autosaveEnabled`; related types in `Schema` | `ModelContainer.swift`, `ModelContext.swift`, `Schema.swift`, `StoreFile.swift`, `DefaultStore.swift` | 700 (3 commits) | 54 | `swiftdata_container.swift`: each init form, each configuration error with files unchanged, in-memory and file containers, a custom `DataStore`, `erase`, release |
| S13 | `ModelContext` state: identity map, `insert` (graph), `delete`, `model(for:)`, `registeredModel(for:)`, model arrays, `hasChanges`, `rollback`, `reset` (with applying), `editingState`/`author` | `ModelContext.swift`, `ModelContextState.swift` | 360 | about 24 | insert/delete/rollback/reset on the fixtures; same-instance identity; unattached related model inserted; clean model released (weak reference observed) |
| S14 | `processPendingChanges`: inverse maintenance through applying, delete rules (noAction, nullify, cascade, deny), min/max counts; a deleted unsaved insert is taken out of the relationships that name it, or the save would insert it again | `ModelContextRules.swift` | 340 | 2 | expectations ported from `tests/coredata-delete-rules.m`; both sides of an inverse update and observation fires on the inverse side |
| S15 | `save`, `transaction`, `willSave`/`didSave`, remapping, upsert result handling, related-backing loop | `ModelContextSave.swift` | 330 | about 20 | notification keys; `reset` posts `invalidatedAllIdentifiers` in a `didSave`-style notification (P50, P52); unique upsert re-registers; a failed save leaves pending state; transaction rollback on throw; after an upsert or merge remaps an identifier, two registered objects of one row become one before the next save (the store rejects one identifier twice); inverses are maintained when declared or when each side has one candidate (P35); a skipped update and a reference dropped from an updated row are not in the save result |
| S16 | Cross-context pull refresh: store generation, changed-identifier query (internal protocol), refresh of clean models by applying | `ModelContextRefresh.swift`, `DefaultStore.swift` | 250 | 2 | live contexts are told of an erase; a save leaves stale what it did not set (the saved ones are read back without Observation, others are not touched); two contexts on one container: A's save visible in B at the next fetch; B's dirty object keeps local values; observation fires on refresh; a skipped update and a reference dropped from an updated row are not in the save result |
| S17 | Context fetch path: `fetch`, `fetchCount`, `fetchIdentifiers`, batched forms, `enumerate`, `delete(model:where:includeSubclasses:)`, `delete(model:)` as a batch request to a `DataStoreBatching` store (fetch, delete, save for others), pending overlay with the 5.1.1 order, `preferInMemory...` fallback | `ModelContextFetch.swift` | 380 | about 14 | pending inserts, deletes, edits change results (also through a cross-relationship predicate); offset/limit with pending changes; total order; custom store throwing `preferInMemoryFilter` |
| S18 | `PersistentModel.modelContext`, `hasChanges`, `isDeleted`, `markDirty()`; `_readAttributePathsFor`, `_readRelationshipPathsFor`, `_trackAccessors` | `ModelContextMembers.swift`, `Model.swift` | 150 | 18 | matrix: unattached, inserted, saved, deleted, after context deinit; `markDirty` adds to `changedModelsArray` |
| S19 | Autosave: run-loop coalesced save, application notifications by name, failure logging | `ModelContextAutosave.swift` | 140 | about 8 | one run-loop pass saves without `save()`; disabled flag; two changes, one store save |
| S20 | Undo: edits, inserts, deletes, undo and redo through applying | `ModelContextUndo.swift` | 340 | about 6 | `NSUndoManager` with `groupsByEvent` off: undo and redo of edit, insert, delete, inverse edit in one group; undo never registers itself |
| S21 | `ModelActor` family: `ModelExecutor`, `SerialModelExecutor`, `DefaultSerialModelExecutor`, `ModelActor` extensions | `ModelActor.swift` | 200 | 43 | hand-expanded `@ModelActor` actor: work runs on the executor's queue, `modelContext` identity, subscript lookup, serial order |
| S22a | Lightweight migration: inference from two `StoredSchema` values and the transform of the file's rows (no plan) | `StoreMigration.swift`, `DefaultStore.swift` | 250 | 0 new | V1 to V2 adds an attribute with a default; removes one; renames through `originalName`; a type change throws `loadIssueModelContainer`; data survives reopen |
| S22b | Plan walking and custom stages with temporary containers | `StoreMigration.swift`, `DefaultStore.swift` | 250 | 0 new | custom stage dedupes; unknown version, backward migration errors; `willMigrate` sees the old schema, `didMigrate` the new |
| S23 | `Schema.Attribute.Option.transformable(by: NSValueTransformer.Type)` and transformer-backed codec | `SchemaProperty.swift`, `StoredValue.swift` | 100 | 1 | a registered transformer round trips a custom type through the store |
| S24 | `Schema._coreData...` and the `_SwiftData_CoreData` overlay framework | `SchemaCoreData.swift`, `overlays/_SwiftData_CoreData/*` | 340 | 4 + 4 (second `.tbd`) | typed model for the fixtures: names, attribute types per 4.2, delete rules, uniqueness, inverses; indexes behind a #1836 feature check |
| S25 | Docs: `PLAN.md` (replace the CoreData wrapper design with section 2), `README.md` (counts), `PROBES.md` (P26 onwards) | docs | 80 | 0 | final `check-exports.py` run recorded in `README.md` |

Total new exports about 495 across S1 to S24. Dependency order is the table order; S1, S2 and S5 are independent. S12 needs S8 to S11, S13 needs S6b, S14
needs S13, S15 needs S14, S16 and S17 need S15, S18 to S20 follow S15, S22b follows S12 and S22a.

## 11. Risks and blockers

- **R1: no CoreData blocker for this design, but #1836 is needed for S24 indexes.** The SQLite store cannot hold a SwiftData schema (table in
  2.1); the in-memory store is not persistent. `NSFetchIndexDescription` is only in
  #1836. Persistent history is a stub (phase 5 will not use it either).
- **R2: Foundation.** No blocker. `NSPredicate(Predicate)` is not built and would not map `@Model` key paths anyway. `NSValueTransformer` and
  `NSUndoManager` are used under their Objective-C names. `Predicate.evaluate` reads key paths through the model's getters, so every evaluation
  allocates throwaway models.
- **R3: `-enable-testing` build.** `@testable` against a library-evolution framework is unproven here; S4 proves it first and has a stated fallback.
- **R4: Observation through key paths.** Inverse edits, rollback, refresh and reset go through `ReferenceWritableKeyPath` (6.4) so Observation fires.
  Risks: a non-writable `schemaMetadata` key path asserts (it cannot come from `@Model`); observers can see the new value in
  `willSet`; the opened-existential cast is an `Any` conversion per property. P56 compares with Apple.
- **R5: performance.** All committed rows live in memory, every save rewrites the whole file, every fetch evaluates predicates in Swift on throwaway models, and a context
  hydrates results again. Fine for guest workloads; a large store is slow and large. SQL pushdown and a snapshot-value (not model)
  evaluator are the planned follow-ups, behind the same store surface.
  A shared file is read whole again after each change by another store.
- **R6: unknown Apple semantics.** Fetch errors and defaults, autosave timing, delete(model:where:) semantics, identifier shapes,
  conflict policy and notification payloads are only partly documented. They are isolated behind constants and listed as probes; each
  has a stated default in this document so work does not wait.
- **R7: vtable-exact classes.** `ModelContext` and `ModelContainer` are non-final public classes: public methods must be in the class body and
  the order of declarations affects nothing the `.tbd` checks, but adding a vtable member that is not in the `.tbd` fails `EXTRA`. Helper
  methods go in `internal` extensions only.
- **R8: model inheritance is out of phase 3 and rejected loudly** (`DefaultStore.init` throws `unsupportedFeature` for a superentity or subentities). `Root`, `_superClassBackingData`, `_generateCurrentClassBackingData` and subclass fetching are not
  designed or tested here. The unresolved question is how a key path `\Sub.baseProp` maps to `\Base.baseProp` in `schemaMetadata` and in predicates.
- **R9: macro plugin.** Real `@Model` code cannot be compiled on the Linux host, so tests use hand-written models. The first Xcode in-guest run
  of a macro-using app is the proof of the macro-facing contract (section 6.1) and is outside these tasks.

## 12. Probes for a Mac (continue from P25 in `PROBES.md`)

Each is marked `// probe: Pn` where the default applies. All use public API on macOS 26.

- **P26: fetch defaults and errors.** `FetchDescriptor.includePendingChanges` default; which combinations throw
  `includePendingChangesWithBatchSize` and `sortingPendingChangesWithIdentifiers`; results of `includePendingChanges = false` with unsaved edits.
- **P27: `FetchDescriptor` equality and flags.** Which fields `==` compares (how predicates compare), defaults and effects of
  `returnModelsAsFutures` and `triggerObservationChanges`.
- **P28: autosave.** Default `autosaveEnabled` of `mainContext` and of `ModelContext(container)`; what triggers an autosave (run loop turn, timer,
  resign active, termination); what a failed autosave does; behaviour on a thread with no run loop.
- **P29: undo.** Default `undoManager` of a new and of the main context; which edits register undo; grouping.
- **P30: `modelContext`, `hasChanges`, `isDeleted`.** Values for an unattached model, after insert, after save, after property set,
  after `delete` before and after save, and after the context is released.
- **P31: `markDirty()`.** Effect on `hasChanges`, `changedModelsArray`, observation and save.
- **P32: permanent identifiers.** `primaryKeyType` and `primaryKey` of a saved model's identifier (and `storeIdentifier` format, stability across
  reopen); entity name for a subclass row; whether the same instance's `persistentModelID` changes at save; what `model(for:)` does with the old
  temporary identifier afterwards.
- **P33: `model(for:)` and `registeredModel(for:)`.** Result and first-access behaviour for an unknown or deleted identifier; whether
  `registeredModel` forgets released clean models.
- **P34: delete rules.** Timing of cascade (at `delete`, at `processPendingChanges`, at save), `noAction` dangling reads, the error and
  its type for `deny`, and nullify's effect on the other side's values.
- **P35: inverses.** Inverse inference when `inverse:` is omitted (one candidate, two candidates); ordering of to-many values; whether the
  inverse side updates immediately on assignment; to-many without inverse behaviour.
- **P36: insertion graph.** Whether assigning an unattached model to an inserted model's relationship inserts it; inserting a model that belongs to
  another context; double insert.
- **P37: uniqueness.** Upsert at save versus error, which instance survives when a registered one exists, composite `#Unique`, duplicates
  inside one save, nil in a unique attribute.
- **P38: save errors.** Error types and codes for a violated `minimumModelCount`, a denied delete, a store file that cannot be opened or is corrupt
  (`loadIssueModelContainer` payload), and a save against `allowsSave == false`.
- **P39: `transaction(block:)`.** Whether it saves, what a thrown error rolls back (only the block's changes or everything), nesting, autosave during the block.
- **P40: `delete(model:where:includeSubclasses:)`.** Immediate versus pending, whether delete rules apply, whether it saves, effect on registered
  instances, the nil-predicate case.
- **P41: `enumerate`.** Faulting between batches, what `allowEscapingMutations` changes, behaviour of an escaped model.
- **P42: collections.** `fetch(_:batchSize:)` laziness, element access after the row was deleted by another context, `count`.
- **P43: predicate support.** Which expression nodes and key paths raise `unsupportedPredicate`/`unsupportedKeyPath`, whether at descriptor creation or
  fetch time; which `SortDescriptor` forms raise `unsupportedSortDescriptor`.
- **P44: predicate semantics.** nil versus value comparison, `!=` on nil, `localizedStandardContains`, case and diacritic handling of `==` and `contains`
  on stores written by SQLite (Apple's path).
- **P45: sort semantics.** nil placement, default string collation of `SortDescriptor<String>`, tie order, stability across fetches.
- **P46: `DataStoreError` cases.** Who handles `preferInMemoryFilter`/`preferInMemorySort`/`unsupportedFeature`/`invalidPredicate` and what the context does.
- **P47: snapshot coding.** The Codable shape of `DefaultSnapshot` for each attribute type and relationship; whether decoding needs `userInfo`.
- **P48: `relatedBackingDatas`, `relatedSnapshots`, `snapshotsToReregister`.** Contents in plain inserts, relationship saves, prefetch and upsert.
- **P49: editing state.** When `initializeState`/`invalidateState` are called, what `cachedSnapshots` returns, whether `author` appears anywhere without history.
- **P50: notifications.** `willSave`/`didSave` object, `userInfo` keys and value types (`queryGeneration` type, set versus array of identifiers), delivery
  thread, and when `invalidatedAllIdentifiers` is posted.
- **P51: container validation.** `duplicateConfiguration` rules, the default configuration and URL when none is given, an empty configuration list,
  directory creation, file name limits and forbidden characters, overlapping entities across configurations.
- **P52: `erase`, `deleteAllData`, `invalidate`.** File removal versus emptying, effect on live contexts and models, notification, `invalidate()` meaning.
- **P53: `ModelContainer.==`, `configurations` setter, `datastoresByIdentifier`.** Identity or value equality, effect of mutating either property, key format.
- **P54: migration.** Version detection without a plan, which changes migrate without one, stage pairing, entity rename, which container and schema the custom
  closures receive and whether they may save.
- **P55: `ModelActor`.** Default autosave of an actor context, the executor's queue and QoS, subscript result for a missing identifier, behaviour of a context used off its executor.
- **P56: Observation.** Whether rollback, reset, refresh from another context or inverse edits fire `withObservationTracking` on model properties; whether
  `willSet`-time observers see the old or the new value; what `_trackAccessors` and `triggerObservationChanges` change.
- **P57: concurrency and conflicts.** When a second context sees a first's save, what happens to its clean and dirty registered models, the conflict policy
  for a property edited in both, and behaviour with two processes on one file.
- **P58: detached models.** Reading attributes and relationships after the context is released or the model is deleted and saved.
- **P59: prefetch and partial fetch.** Any observable effect of `propertiesToFetch` and `relationshipKeyPathsForPrefetching`.
- **P60: `FetchResultsCollection` mutation.** Behaviour while the context saves during iteration.
- **P61: CoreData model mapping.** Entity class names, attribute types per Swift type (UUID, URL, Decimal, enums, Codable structs and arrays), transformer
  names, uniqueness constraints, fetch indices, `versionHashModifier`, relationship counts, and what `mergedWith` produces for clashing names.
- **P62: attribute options.** Visible behaviour of `ephemeral`, `externalStorage`, `preserveValueOnDeletion`, and named transformer lookup timing.
- **P63: in-memory stores.** The `url` of `ModelConfiguration(isStoredInMemoryOnly: true)`, whether two containers with the same name share data, and
  what `erase` does to one.

- **P64: Core Data store at a SwiftData URL.** What `ModelContainer(for:configurations: ModelConfiguration(url:))` does with an existing plain Core Data store
  (with and without a compatible model), and the reverse: opening a SwiftData store through `NSPersistentContainer`.

## 13. Not in phase 3

History types and `fetchHistory`/`deleteHistory` (phase 5); `_SwiftData_SwiftUI` and `@Query` (needs OpenSwiftUI); CloudKit and
the `remoteChange` source; Spotlight indexing and external storage (accepted and stored inline); SQL pushdown; cross-process live sync;
model inheritance (all of it, including fetching subclasses) (`Root`, `_superClassBackingData`); the Linux `@Model` macro plugin (phase 7).
