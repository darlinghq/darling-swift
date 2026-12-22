# RelevanceKit probes

Each item is marked `// probe: Pn` in `RelevantContext.swift` where it applies. A probe calls the exported API of the
macOS library in a guest or on a Mac and records results only.

- **P1: members of the classes.** The `.tbd` names `RKRelevantContext`, `LNRelevantContext` and eight subclasses of each.
  Which properties, initializers and protocol conformances (`NSSecureCoding`, `NSCopying`) do they have, and what does
  `-description` print? Darling gives them a `fields` dictionary and `NSCopying`.
- **P2: which subclass per context.** For each `RelevantContext` factory, the class of `rkContext` and `lnContext`.
  Darling's guess: a date for the date factories; a location for `location(_:)`; a location category for
  `location(category:)` and `location(rawCategory:)`; a daily routine for inferred location, sleep, fitness,
  headphones, home, solar and ambient audio; a fallback, a group, a regulatory domain and a nearby audio device for their
  own factories. Also: does `lnContext` differ from `rkContext` for the same value?
- **P3: a reversed date pair.** `date(from:to:)` with `to` before `from`: Darling orders the pair. Does macOS trap, order
  it, or keep it?
- **P4: `RelevantContext.Priority`.** The case names and raw values (Darling: `low` 0, `medium` 1, `high` 2) and
  whether the enum has more cases. Also whether `date(_:priority:)` and `date(from:to:priority:)` keep the priority
  next to the date kind.
- **P5: location categories.** The raw string behind `.cafe`, `.beach` and `.foodMarket` (Darling: MapKit's
  `MKPOICategory...` strings), whether `location(rawCategory:)` validates its argument, and the full list of categories.
- **P6: date kinds.** What `date(_:)` and `date(from:to:)` use as the kind (Darling: `default`), and whether the
  date kind is part of equality of the underlying classes.
- **P7: nil in `NearbyAudioDeviceCondition`.** Whether a nil identifier or nil `isPlaying` is left out of the context
  or stored as null, and whether `isPlaying: false` differs from nil.
- **P8: regulatory domains.** Whether the domains are stored as given, upper-cased, de-duplicated or sorted.
