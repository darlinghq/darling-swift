# AppIntents probes

Each item is marked `// probe: Pn` in the sources where it applies. A probe calls the public API on macOS 26 and records
results.

- **P1: `IntentModes` raw values.** `rawValue` of `.background`, `.foreground`, and `.foreground(m)` for `m` in `.immediate`,
  `.deferred`, `.dynamic` (Darling: background 1, foreground 2, the three modes the bits 4, 8 and 16 set beside the
  foreground bit).
- **P2: plain `.foreground`.** Whether it equals `.foreground(.dynamic)` or carries no mode (Darling: no mode).
- **P3: `IntentDialog` parts.** What the system uses when only `full` is given, and whether `systemImageName` without
  supporting text is kept (Darling stores the three values and reads none).
- **P4: `DisplayRepresentation.==`.** Which fields it compares (Darling: title, subtitle, image, synonyms) and whether a
  resource's bundle takes part.
- **P5: `DisplayRepresentation.Image.==`.** Whether `isTemplate` nil equals false, whether the display style takes part, and
  whether `init(url:)` equals `init(url:width:height:)` of the same URL (Darling: every field takes part, nil is not false).
- **P6: case without a representation.** The `localizedStringResource` of a `CaseDisplayRepresentable` case that
  `caseDisplayRepresentations` omits (Darling: its `String(describing:)`).
- **P7: `PersistentlyIdentifiable.persistentIdentifier`.** The default value for a struct, a class, a nested type and a generic
  type (Darling: the module-qualified type name).
- **P8: SPI members.** The shape and behaviour of the `@_spi` and internal names the `.tbd` lists and the public interface
  does not (`DisplayRepresentation.Components`, `descriptionText`, `sharedIndexedViewData`, `Image: Codable`, `Image.Colorization`,
  `IntentDescription.icon`, `IntentModes.Current`, `IntentDialog._GeneratedDialogContent`). Dump the module's private interface
  or ask the compiler for the type's members on a Mac.
- **P9: errors without a service.** What `requestValue`, `requestConfirmation` and parameter resolution throw in a process
  whose intents service is not running (Darling: they will throw; the error type is open).
- **P10: `AppIntentsTypeSupport` requirements.** For each protocol (`IntentValueConvertible`, `IntentValueExpressing`,
  `IntentValueContainerElement`, `IntentValueContainingSelf`, `AppEnumSpecification`, `AppEntitySpecification`,
  `PropertySpecification`, ...), its associated types and requirements. The framework has no public interface or `.tbd`; only
  its 436 export names are known.
- **P11: `IntentModes.Current`.** `canContinueInForeground` and `debugDescription` for `.background` and `.foreground`.
- **P12: `IntentCollectionSize` bounds.** Whether `init(min:max:)` traps on `min > max` or a negative value (Darling: traps).
- **P13: interpolation in `IntentDialog`.** `String.LocalizationValue.StringInterpolation` in Darling's Foundation has no
  `appendInterpolation` for `Int`, so `"\(3)"` does not compile there. A probe of Apple's Foundation shows which overloads exist; this
  is a Foundation gap, not an AppIntents one.
