# AppIntents probes

Each item is marked `// probe: Pn` in the sources where it applies. A probe calls the public API on macOS 26 and records
results.

- **P1: `IntentModes` raw values.** `rawValue` of `.background`, `.foreground` (documented as `.foreground(.immediate)`), and `.foreground(m)` for `m` in `.immediate`,
  `.deferred`, `.dynamic` (Darling: background 1, foreground 2 plus the mode bits 4, 8 and 16).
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
  does not (`DisplayRepresentation.Components`, `descriptionText`, `sharedIndexedViewData`, `Image.Colorization`,
  `IntentDescription.icon`, `IntentDialog._GeneratedDialogContent`, and the hidden requirement `InstanceDisplayRepresentable.displayRepresentation(with: Components) async`
  with its default implementation, deferred). Dump the module's private interface
  or ask the compiler for the type's members on a Mac.
- **P9: errors without a service.** What `requestValue`, `requestConfirmation` and parameter resolution throw in a process
  whose intents service is not running (Darling: they will throw; the error type is open).
- **P10: `AppIntentsTypeSupport` requirements.** For each protocol (`IntentValueConvertible`, `IntentValueExpressing`,
  `IntentValueContainerElement`, `IntentValueContainingSelf`, `AppEnumSpecification`, `AppEntitySpecification`,
  `PropertySpecification`, ...), its associated types and requirements. The framework has no public interface or `.tbd`; only
  its 436 export names are known.
- **P11: `IntentModes.Current`.** `canContinueInForeground` and `debugDescription` for `.background` and `.foreground`.
- **P12: `IntentCollectionSize` bounds.** Whether `init(min:max:)` traps on `min > max` or a negative value (Darling: traps).
- **P14: `DisplayRepresentation.Image` encoding.** The JSON and property-list shape of the `Codable` conformance for each source kind, `isTemplate` and the display style (Darling: `source`, `isTemplate`, `isCircular`; the nested JSON of `source` is the synthesized `Codable` shape of Darling's own enum).
- **P15: `AppIntentError` text.** `description` and `localizedStringResource` of each error (Darling: `AppIntentError.<name>`), and what the system's callers see for an error thrown with no intents service (P9), and whether `location(precise: true)` equals `location(precise: false)` (Darling: they differ).
- **P16: `ConfirmationActionName` labels.** The accept and deny labels and alternatives of each named action (Darling: the verb, and "Cancel"), and whether any named action is destructive (Darling: none).
- **P17: `ConfirmationConditions.lowConfidenceSource`.** Its raw value (Darling: 1). The `.tbd` also exports `notRecentlyConfirmed` (`...V20notRecentlyConfirmedACvgZ`, `...ACvpZMV`), which the public interface does not declare (SPI, not exported); the two may share the bit.

**Guest run required before ready.** The host run of the error and confirmation checks used a stub `LocalizedStringResource`. It cannot cover `Mirror` over a resilient struct, `String(describing:)` inside the dylib, or Foundation's real `.key`; only a guest run does.
- **P18: default resolver specifications.** The resolvers each standard type's `defaultResolverSpecification` holds (`Bool`, `Int`,
  `Double`, `String`, `URL`, `Date`, `DateComponents`, `AttributedString`, `Measurement`, `Set`). Darling's are empty. The
  interface returns an opaque specification for them, and the resolvers below exist, so Apple's probably are not.
- **P19: `BoolFromStringResolver` input.** The words and locales it accepts (Darling: true, yes, 1 and false, no, 0, any case, else nil).
- **P20: text for numbers.** What `StringFromIntResolver` and `StringFromDoubleResolver` write for negative numbers, large
  numbers and doubles (Darling: the plain description).
- **P21: resolver `Output` and `Sendable`.** The interface passes `IntentParameterContext<Output>` (whose `Value` is
  `Sendable`) with an `Output` that is only `_IntentValue`, and `AnyIntentValue.Value` is `Sendable`. Darling declares exactly
  that. If the compiler rejects it, the fix stays inside the implementation, and this probe asks how Apple's runtime
  satisfies it (a marker-protocol requirement it does not enforce in the interface, or a conditional constraint).
- **P22: `URLFromStringResolver` input.** What Apple accepts: text with no scheme, spaces, characters that need percent-encoding,
  empty text (Darling: whatever `URL(string:)` accepts, so the result follows the Foundation version).
- **P23: `AppEnum` default resolvers.** The resolvers an enumeration's default specification holds (Darling: none).
- **P24: dependency caching.** Whether Apple calls a registered provider once and keeps its value (Darling: once per registration).
- **P25: dependency error text.** `errorDescription` of the three `AppDependencyManager.Error` cases.
- **P26: unregistered dependency.** What reading `AppDependency.wrappedValue` does when nothing is registered and there is no default
  (Darling: it stops with the error's description; the interface's getter does not throw).
- **P27: synchronous read of a suspending dependency.** What `AppDependency.wrappedValue` does when the registered provider is
  `async` (Darling: it blocks the reading thread until the provider finishes; an immediate provider or a loaded value never blocks).
- **P28: assigning `wrappedValue`.** Whether Apple's setter also replaces the registration in the manager (Darling: it overrides
  only that wrapper instance).
- **P29: a registered provider that throws.** Whether Apple then uses the `default:` value (Darling: it stops with
  `failedToLoadDependency`; the default is only for an unregistered key). A failed load is retried on the next read.
