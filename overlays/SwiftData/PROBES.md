# SwiftData probes

Each item is marked `// probe: Pn` in the sources where it applies. A probe calls the public API on macOS 26 and records results.
The logs of runs 51932707094 and 51956343820 were removed because they printed text made by macOS; the answers below stand.

- **P1: `SwiftDataError` as an `NSError`.** The domain, code and `userInfo` of each of the 16 constants when cast with
  `as NSError`, their `localizedDescription` and `debugDescription`, and the text of `_explanation` (the `.tbd` exports
  the getter; it is not exported by Darling until its strings are known).
- **P2: encoded `PersistentIdentifier`.** The JSON and property-list shape of an identifier from `identifier(for:entityName:primaryKey:)`
  and from a saved model (keys, whether the primary key is a string or a typed value, whether the store identifier is present).
- **P3: order of identifiers.** `<` between identifiers of different entities, stores, key types and keys (Darling:
  entity name, store identifier, key type name, key text).
- **P4: `identifier(for:entityName:primaryKey:)` validation.** Whether an empty store or entity name throws, and which error.
- **P5: `description` and `debugDescription`.** What `String(describing:)` and `String(reflecting:)` print for an identifier
  and its `ID`.
- **P6: temporary identifier.** The `PersistentIdentifier` of a model no context has saved: its `storeIdentifier`, `entityName`
  and encoded form, and whether it is stable for the object (Darling: no store, a UUID key made on first read).
- **P7: reading an unset property.** What `getValue(forKey:)` does for a property with no default that was never set
  (Darling traps with a message).
- **P8: encoded value types.** How `Schema.Attribute`, `.Relationship` and `PropertyMetadata` encode `valueType` in JSON
  (Darling: the mangled type name; the readable name of a generic type cannot be read back. A private or local type
  encodes, but decoding it, `Schema.load(from:)` included, throws a `DecodingError` saying "Unknown value type").
- **P8a: `isRelationship`.** The SDK declares no `Schema.Relationship.isRelationship`, so the `SchemaProperty` default answers
  (Darling: true for a relationship).
- **P9: transformer type versus name.** Whether `transformable(by: SomeTransformer.self)` equals `transformable(by: "SomeTransformer")`
  (not implemented for the type: Darling's Foundation has no `ValueTransformer`).
- **P10: encoded schema (open).** The JSON keys and shapes of `Schema`, `Schema.Entity`, `.Attribute` and `.Relationship`
  as written by `Schema.save(to:)` and `JSONEncoder`. Answered: the options (P12), and in run 51932707094
  `{"indices":[["binary","count"]]}` for an `Index` and `{"constraints":[["name"]]}` for a `Unique`; an rtree index is open.
- **P11: descriptions (partly answered).** `debugDescription` of `Schema`, `Entity`, `Attribute`, `Relationship` and
  `ModelConfiguration` is open. Run 51956343820: an attribute option prints its case name, a transformable one
  names its transformer as well (Darling uses its own words), the relationship option its case name; `Index` and `Unique` are in P67.
- **P12: encoded options (answered, run 51956343820).** `Schema.Attribute.Option` is an object with `_isUnique`,
  `_storeExternally`, `_allowsCloudEncryption`, `_tombstone`, `_spotlight`, `_isTransformable` and `_tranformableName`
  (null without a name). `ephemeral` is not encoded, and the decoded option still equals the original.
  `Schema.Relationship.Option.unique` is `{"_isUnique":true}`.
- **P13: unnamed key paths.** What `Index` and `Unique` do with a key path that is not a stored property of the model
  (Darling traps).
- **P14: setting `superentity`.** Whether it fills `inheritedProperties`, the superentity's `subentities` and `superentityName`
  (Darling sets `superentityName` only).
- **P15: `Schema.schemaEncodingVersion`.** The value (Darling: 1.0.0).
- **P16: `Schema.save(to:)` format.** JSON, a property list or other, and the file's keys.
- **P17: entity names.** `Schema.entityName(for:)` for nested, generic and module-qualified types (Darling: `String(describing:)`).
- **P18: `Schema.createSchema(versionedSchema:)`.** What it throws (Darling never throws).
- **P19: `Schema.Entity.cachedEntityNamesChain(for:)`.** The chain for a model with a superclass.
- **P23: name from a URL (answered, macOS 26.7.3, run 52116917828).** The `name` of `ModelConfiguration(url:)` is `default`,
  not anything taken from the file name. Darling does the same.
- **P24: configuration equality.** Which fields `==` and `hash(into:)` use.
- **P25: `_isDocumentSource`.** What the flag changes; Darling stores it.
- **P26: group container store directory.** The directory macOS gives a `.identifier(group)` store (Darling:
  `~/Library/Group Containers/<group>/Library/Application Support`).
- **P33: lookup and delete (open).** What `model(for:)` gives for an identifier nothing is stored under, and when it fails
  (Darling: a model that traps when a property is read or set); what `registeredModel(for:)` gives after a delete before the
  save (Darling: the model); whether `delete` of a model no context holds does nothing (Darling) or fails; whether `insert`
  after `delete` undoes it (Darling does).
- **P34: delete rules on a context (open).** When macOS applies each rule (Darling: at `processPendingChanges`), what `nullify`
  leaves on the deleted model and the others (Darling: empties both sides of a relationship with an inverse, nothing without one),
  what `noAction` leaves (Darling: both sides), whether `deny` counts destinations that are deleted too (Darling: no, as Core
  Data; the batch delete of P40 counts them), whether a cascade reaches unsaved inserts (Darling: yes) and whether a cascade from a
  deleted unsaved insert reaches saved models (Darling: yes).
- **P38: what a save refuses (open).** The error and its code for each. Whether a nil Optional to-many is counted against `minimumModelCount` (Darling: as
  empty), whether deleted destinations count (Darling: no), whether an untouched to-many of a changed model is checked (Darling:
  no), whether `maximumModelCount` 0 is no limit (Darling: yes), and what emptying a required to-one does and reads (Darling: the
  property keeps its value, the model is in `changedModelsArray`, the save will fail).
- **P36: insertion graph (open).** Which related models `insert` takes, and whether assigning one to a held model's
  relationship inserts it (Darling: yes to both); what a model of another context does (Darling traps); what inserting a
  saved model left by `reset` or a released context does (Darling traps); whether an inserted model that is edited is also in
  `changedModelsArray` (Darling: no); the order of the three arrays (Darling: none).
- **P49: editing state (open).** When `initializeState` and `invalidateState` are called (Darling: when the context is made
  and released, with the state of its making; a released container ends its main context's first), and what a context does with a custom store whose `cachedSnapshots` returns
  nothing or another type than `DefaultSnapshot` (Darling: the missing model of P33, or a trap).
- **P39: transaction (open).** Whether it saves (Darling does), what a thrown error rolls back (Darling: every pending change), and
  whether an error of the save does too (Darling: no).
- **P50: notifications (open).** The names' texts, the object (Darling: the context), whether `willSave` has a `userInfo` (Darling:
  none), the keys (Darling: the case names) and their values (Darling: arrays of identifiers), and what `reset` posts (Darling:
  `didSave` with the forgotten identifiers under `invalidatedAllIdentifiers`).
- **P56: rollback and reset (open).** Whether observers of a reverted property fire (Darling: its setter runs once), what a
  model registered before `reset` reads afterwards (Darling: its stored values, and empty relationships), and whether
  `rollback` keeps the values of a discarded insert (Darling does).
- **P66: composite equality.** Whether `!=`, `Set` and `Dictionary` see a composite attribute's parts, and whether a
  composite can equal a plain attribute (Darling: parts count, and it cannot).

Closed without a probe: `CloudKitDatabase.automatic` and `GroupContainer.automatic` mean the entitlement's container and
give no identifier without one (documented in the `ModelConfiguration` initializer reference), which is what Darling does.
- **P37: uniqueness (answered, macOS 26; runs 52063370562, 52063488564, 52065867052, 52066022016, 52066156899, 52066709466,
  52066897070, 52067034743, 52070963074 and 52071419343).** An insert that matches a stored row keeps that row and its identifier, overwrites plain
  values and to-ones (nil included) and adds its to-many members, each once. Two inserts with one value in a save make one
  row with the later values. An update that makes a duplicate does not throw: the row that had the value stays (of two
  rows moving to one new value, the smaller primary key) and takes from the other the plain values the update set, its nil
  values, its to-ones (nil included, set or not) and its to-many members; references move to it. A value the
  holder's own update set stays, whatever the merged row set (run 52071419343). Single-attribute constraints apply in name
  order, then compound ones (runs 52070963074, cases A and F; the order among compound ones is guessed), so a merge can
  cascade into a further row: an update matching two rows, or two rows taking each other's values, leaves one (case B). A
  row that moves onto the value of an already merged row hands its to-many members to where that row went (case C). The
  inverses of overwritten to-ones follow, one-to-one partners included. Rows may swap values of one constraint. An insert
  with the value of a row deleted in the same save is a new row. A single nil never matches.
  Darling differs on purpose: (1) macOS gives the inserted object another identifier than the stored row and loses its
  later changes; Darling remaps it to the stored row. (2) An insert matching two rows leaves one row on macOS; Darling
  throws. (3) macOS merges two inserts of one save whose compound constraint holds a nil, but not across saves; Darling
  keeps both rows. Guessed: to-many values of two inserts merge, a nil to-many adds nothing, and a merge that still leaves
  two rows with one value throws.
- **P57: conflicts (partly answered, run 52066022016).** A save that updates a row deleted since skips it, and a
  reference to a deleted row is saved as empty (macOS crashed when the relationship had no inverse). The refresh of
  registered models is open. A save of a changed model writes its row over the row the store has at that moment, so only the
  properties it set win (guess: macOS may report a conflict).
- **P35: inverses (partly answered, run 52070963074, case D).** With a to-one on one entity, a to-many on the other and no
  `inverse:`, macOS infers the pair and keeps it up to date. Darling does the same; with several candidates, or within one
  entity, it infers nothing (guess). That case had an optional to-one; the batch deletes of P40 suggest that macOS infers
  nothing for a required one. Open. On a context also open: whether the other side changes at assignment (Darling: yes, and
  at `insert`), which of two contradicting values of unattached models wins at `insert` (Darling: the one linked last), and
  what delete then insert before `processPendingChanges` keeps of a dropped insert's relationships (Darling: its own
  values, so it takes back a model that has moved to another since).
- **P65: equality and lifetime of contexts and containers (answered in part, macOS 26.7.3, run 52159086757).** A container equals
  itself only, also beside another on the same file. `mainContext` is one object and autosaves, as does `ModelContext(container)`
  (P28). A context made with `ModelContext(container)` keeps the container alive and is not kept by it. The container keeps its main
  context, and the main context does not keep the container. Open: `ModelContext ==`.
- **P67: `Index` and `Unique` objects (answered, macOS 26.7.3).** `name` and `originalName` are "Schema.Index" or
  "Schema.Unique", `valueType` is the type of the stored list, and assigning them has no effect. `Entity.indices` starts a
  binary index's list with "binary" (an rtree index in `Entity.indices` was not measured; Darling writes "rtree"),
  `uniquenessConstraints` does not, and `debugDescription` prints the stored list.
  A hand-made `Entity(_:properties:)` with two `Index`es and a `Unique` as properties ends in a fatal error on macOS (run
  51956343820); Darling accepts it.
- **P70: `isToOneRelationship` (answered, run 51956343820; Darling differs).** True for an optional model property of a model,
  false for an array, and still false after assigning `valueType` on a bare relationship. Darling derives it from
  `valueType`, so it answers true there for a type that is not a collection.
- **P43: predicate and sort support (answered in part, macOS 26.7.3, run 52077254699).** `persistentModelID` works in a predicate
  and as a sort key. A predicate or sort over a `@Transient` or a computed property ends the process, as does a sort by
  `name.count`; a predicate on `name.count` answers no row. A force unwrap fails the fetch with `unsupportedPredicate`
  (also with no nil row present, P69). The `#Predicate` macro itself rejects `lowercased()`. Darling evaluates all of these, and a force unwrap fails only on
  nil, with Foundation's error. Open: which forms give `unsupportedKeyPath` or `unsupportedSortDescriptor`.
- **P44: predicate semantics (answered, run 52077254699).** macOS gives nil no answer, as SQL does: `!=` a value, `!(x == a)`,
  a chained `!=` and `flatMap(...) != true` leave nil rows out; `== nil`, `!= nil` and `??` work. Darling differs on purpose and
  follows Swift, which keeps those rows. `==`, `<`, `contains` and `starts(with:)` are case sensitive; macOS compares `==` by
  bytes, so of two canonically equal strings one matches (Darling: both). `localizedStandardContains` ignores case and accents,
  and an empty argument matches nothing in either `contains` (Darling: Swift's `contains("")` matches every row). `contains(where:)`, `allSatisfy`, `isEmpty` and `count` work over a
  to-many; counting a to-many through a to-one inside `flatMap` ends the process on macOS.
- **P45: sort semantics (answered, run 52077254699).** nil is first forward and last in reverse, also through a to-one. The
  default string comparator orders as `localizedStandard`. Ties, and a fetch without a sort, keep the order of the saves, in
  reverse sorts too; rows of one save come in no fixed order (Darling: the order of the request).
- **P68: fetch window and errors (answered, runs 52077254699 and 52077624580).** The offset applies before the limit, to
  `fetch`, `fetchCount` and `fetchIdentifiers` alike. A limit of zero or less is no limit. A negative offset fails with an error
  that is neither `SwiftDataError` nor `DataStoreError` (Darling: `unsupportedFeature`). `fetchCount` with a positive offset and
  no limit, or with a negative offset, ends the process on macOS (Darling counts, or fails). On a context:
  `fetchIdentifiers` with a sort throws `sortingPendingChangesWithIdentifiers` while `includePendingChanges` is true, pending
  changes or not; a batched fetch with it true throws `includePendingChangesWithBatchSize`. With it false, unsaved inserts are
  absent, deleted rows are present and edits move nothing; the objects returned showed the committed value of an edited
  property (not understood; measure again before the context fetch).
- **P48: prefetching (open).** `DefaultStore` could not be asked on macOS: making one from a store of our own ends the process
  (run 52077778282). Guesses: `relatedSnapshots` holds the direct targets of the listed relationships, and a key path that is
  not a relationship throws `unsupportedKeyPath`.
- **P69: references that lead nowhere (answered, macOS 26.7.3, the same in memory and on disk, run 52112563311).** A reference to
  an object of another store ends the process before the save returns (Darling: a fetch that follows one traps). Deleting
  the target of a required to-one saves. A predicate through the emptied relationship then matches nothing, a sort through it
  returns the row, and reading the relationship ends the process. Darling traps on the read too; a predicate or sort that names
  the relationship, or a longer sort path of a type that leads to its entity, fails with `modelValidationFailure`.
- **P40: batch delete on a context (answered in part, macOS 26.7.3, in memory and mostly on disk too, runs 52116132562 and
  52128681770).** `delete(model:where:)` deletes at once: a second context sees it and `hasChanges` stays false. Cascade takes
  the related rows and nullify empties an optional to-one. Refused, with nothing deleted, by an error that is not a
  `SwiftDataError`: a deny rule that leads to a row, also a row of the same delete; and a nullify that would empty a required
  to-one with a declared inverse. Without an inverse that delete goes ahead and reading the relationship ends the process.
  `DefaultStore.delete` does the same and throws `modelValidationFailure` (guess). Two differences on purpose. Darling
  refuses as well when it only infers the inverse of a required to-one (P35), where macOS deletes and leaves a row that ends
  the process when read. And macOS refuses to delete the members of a to-many (the to-one side) that is not optional, with a
  nullify or cascade rule on it, except when its owner cascades to them, or when the to-one is required and no inverse is
  declared; Darling deletes them. Open: an optional to-many, deny reached through cascade (Darling:
  refused), `noAction` onto a required to-one (Darling: refused), rules when the other side was never set, `includeSubclasses`,
  registered instances, and what Apple's store does when asked directly.
- **P51: validate() and container configurations (answered in part, macOS 26.7.3, runs 52116132562, 52116449187 and
  52128681770).** `validate()` looks only at the name, also for an in-memory configuration: over 255 is
  `configurationFileNameTooLong` (checked first), counted in Characters (255 of five scalars each pass), and any of
  `" * / : < > ? \ |` is `configurationFileNameContainsInvalidCharacters`; empty, `.`, `..`, NUL and control characters pass.
  The URL is not looked at: a missing or unwritable directory, a directory, a junk file, a missing read-only file, group or
  CloudKit identifiers without entitlements and an https URL all pass. A container takes two configurations with disjoint
  schemas that have the same name (two unnamed URL ones too) or the same URL without an error, and crashes by the end of the first save;
  with different names and URLs it saves. Containers (run 52159086757, `ModelContainer(for:configurations:)`): two unnamed in-memory configurations with disjoint schemas
  open and crash at the first save, as do two with one name; with distinct names both entities are saved. An entity in two
  configurations is accepted, in memory and on disk, and one insert saves one row. An empty list, like no configuration, is one
  configuration named `default`, on disk at `Application Support/default.store`, with the container's schema. A schema that is not a
  subset is `configurationSchemaNotFoundInContainerSchema`; identical names with identical schemas are `duplicateConfiguration`.
  When several things are wrong: duplicate, then subset, then name, then opening. A junk second file fails with
  `loadIssueModelContainer` after the first file was made. A container with an entity that no configuration has opens, and crashes
  at the insert of that entity. `configurations` returns the given ones, with the container's schema where none was given.
  A type reached only through a relationship is part of `Schema([types])` and of `ModelContainer(for:)`.
  Which store keeps an entity of two configurations (run 52172348931): the one with both entities rather than the one with that entity
  alone, with the order of the list reversed and with the names swapped. Open: two of equal size.
- **P52: erase and deleteAllData (answered in part, macOS 26.7.3, run 52172348931).** `erase()` and `deleteAllData()` keep the file,
  which reopens with no rows, also in a container whose configuration has `allowsSave: false`. After `erase()` a new context of the same
  container counts no rows and crashes when it saves an insert; after `deleteAllData()` it crashes at the count. In memory the same.

## Store files (answered in part, macOS 26.7.3, runs 52132577051 and 52133500875; P38, P57)

Through `ModelContainer` and `ModelContext` with a configuration that has a URL.

| Case | macOS |
|---|---|
| Missing parent directories | made, the file is there when the container is; with `allowsSave: false` `loadIssueModelContainer`, nothing made |
| A parent that is a file; a file of 7 or 8192 junk bytes; a new file in a read-only directory | `loadIssueModelContainer`; junk bytes unchanged |
| An existing empty file | opens as a new store |
| A read-only file | opens; save throws code 513 |
| A writable file in a read-only directory | opens and saves |
| `allowsSave: false` | a missing file: `loadIssueModelContainer`, nothing made; an existing one: reads, save throws code 513 |
| When the file appears | when the container is made |
| The store file removed while open, then save | save returns, a new open shows one row |
| Every file of the directory removed, then save | save throws code 134030, no file made |
| Two containers on one file, saving in turn | every save returns, each sees all rows |
| Identifiers | equal between contexts of one container; after a second open in the same process they did not compare equal (encoded forms differ) and `model(for:)` with an old one ended the process. Across processes not measured |

Darling keeps identifiers across opens, and differs where DESIGN-phase3.md section 9.1 says so. A save, erase or batch delete of a
store that does not allow saving throws code 513, also in memory (macOS was measured on a file, through a context).
