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
