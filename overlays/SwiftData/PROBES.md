# SwiftData probes

Each item is marked `// probe: Pn` in the sources where it applies. A probe calls the public API on macOS 26 and records results.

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
- **P10: encoded schema.** The JSON keys and shapes of `Schema`, `Schema.Entity`, `.Attribute`, `.Relationship`, `.Index` and `.Unique`
  as written by `Schema.save(to:)` and `JSONEncoder`.
- **P11: descriptions.** `debugDescription` of `Schema`, `Entity`, `Attribute`, `Relationship`, their options, `Index`, `Unique`
  and `ModelConfiguration`.
- **P12: encoded options.** How `Schema.Attribute.Option` (including `transformable`) and `Schema.Relationship.Option` encode.
- **P13: unnamed key paths.** What `Index` and `Unique` do with a key path that is not a stored property of the model
  (Darling traps).
- **P14: setting `superentity`.** Whether it fills `inheritedProperties`, the superentity's `subentities` and `superentityName`
  (Darling sets `superentityName` only).
- **P15: `Schema.schemaEncodingVersion`.** The value (Darling: 1.0.0).
- **P16: `Schema.save(to:)` format.** JSON, a property list or other, and the file's keys.
- **P17: entity names.** `Schema.entityName(for:)` for nested, generic and module-qualified types (Darling: `String(describing:)`).
- **P18: `Schema.createSchema(versionedSchema:)`.** What it throws (Darling never throws).
- **P19: `Schema.Entity.cachedEntityNamesChain(for:)`.** The chain for a model with a superclass.
- **P23: name from a URL.** The `name` of `ModelConfiguration(url:)` (Darling: the file name without its extension).
- **P24: configuration equality.** Which fields `==` and `hash(into:)` use.
- **P25: `_isDocumentSource`.** What the flag changes; Darling stores it.
- **P26: group container store directory.** The directory macOS gives a `.identifier(group)` store (Darling:
  `~/Library/Group Containers/<group>/Library/Application Support`).
- **P66: composite equality.** Whether `!=`, `Set` and `Dictionary` see a composite attribute's parts, and whether a
  composite can equal a plain attribute (Darling: parts count, and it cannot).

Closed without a probe: `CloudKitDatabase.automatic` and `GroupContainer.automatic` mean the entitlement's container and
give no identifier without one (documented in the `ModelConfiguration` initializer reference), which is what Darling does.
- **P65: equality of contexts and containers.** Whether `ModelContext ==` and `ModelContainer ==` compare identity, as Darling does.
