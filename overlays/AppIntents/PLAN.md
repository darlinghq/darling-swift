# AppIntents plan

Goal: Xcode in a Darling guest loads AppIntents and its three sibling frameworks from our own libraries, not from the dyld
shared cache.

Sources: the macOS 26 SDK's `AppIntents.swiftinterface` (arm64e-apple-macos, 13301 lines), `AppIntents.tbd`,
`AppIntentSchemas.tbd`, `IntentsCore.tbd` and Apple's public documentation. Apple binaries: export names only (`nm -gU`).
No Apple-derived file is committed.

## The four frameworks

| Framework | Public interface | SDK `.tbd` names (arm64-macos) | Cache names | Dependencies |
|---|---|---|---|---|
| `AppIntents` | `AppIntents.swiftinterface` | 15908 | 13995 | re-exports RelevanceKit (`.tbd`); imports `CoreLocation`, `CoreSpotlight`, `CoreTransferable`, `ExtensionFoundation`, `UniformTypeIdentifiers` |
| `AppIntentsTypeSupport` | none, and no `.tbd` in the SDK | none | 436 | defines the `IntentValue*` and `*Specification` protocols that `AppIntents` conforms its value types to |
| `AppIntentSchemas` | none (a toolchain copy ships next to the compiler) | 988 | 1849 | no names from any sibling |
| `IntentsCore` | none | 57 | 57 (11 C functions, 23 ObjC classes `INC*`) | no names from any sibling |

Order, from the mangled names (a conformance descriptor names the module of both type and protocol): `AppIntentsTypeSupport`
first, then `AppIntents` (its cache image has four conformance descriptors for `Calendar.RecurrenceRule` against
`IntentValueExpressing`, `IntentValueConvertible`, `IntentValueContainingSelf` and `IntentValueContainerElement`, all
defined in `AppIntentsTypeSupport`; the module interface itself never names `AppIntentsTypeSupport`). `AppIntentSchemas`
and `IntentsCore` stand alone and can land in any order. The `.tbd` and `.swiftinterface` differ from the cache: 13492
names are in both, 2416 only in the `.tbd` (a newer SDK than the cache) and 503 only in the cache.

## The surface of `AppIntents`

Counts are names in the union of `.tbd` and cache (16411), grouped by the first `AppIntents` type each demangles to.

| Group | Names | Declarations |
|---|---|---|
| Wrapper properties | 5652 | `EntityProperty`, `IntentParameter` (hundreds of `init` overloads per value type), `_UpdatableEntityProperty`, `IntentParameterContext`, parameter summaries and dependencies |
| Core protocols and results | 1811 | `AppIntent`, `AppEntity`, `AppEnum`, `AppValue`, `IntentResult` and `IntentResultContainer`, the query family (`EntityQuery`, `EntityPropertyQuery`, `EnumerableEntityQuery`, `EntityStringQuery`, `SystemEntityQuery`), resolvers, `IntentDialog`, `DisplayRepresentation`, `TypeDisplayRepresentation`, errors |
| Entity value types | 1673 | `IntentPerson`, `IntentFile`, `IntentMedia*`, `IntentNote`, `IntentCalendarEvent`, `IntentCurrencyAmount`, ... (system-entity value types) |
| Prototypes | 1067 | `MailMessagePrototype`, `MessageParticipantPrototype`, `VisualSearchPrototype`, `SendMailIntentPrototype`, ... (SPI) |
| Assistant schemas | 516 | `AssistantSchemas` (a `@_marker` protocol per domain, one `@_alwaysEmitIntoClient` property per intent), `_AssistantIntent` |
| App shortcuts and phrases | 241 | `AppShortcut`, `AppShortcutsProvider`, `AppShortcutPhrase`, `SiriVocabulary` |
| Other | 5418 | view annotation, `AppDependencyManager`, `OpenURLIntent`, `IndexedEntity`, executors, NLG representations, enums for UI actions |
| ObjC and C | 33 | 16 classes (`LNClientConnection`, `LNDaemonConnectionListener`, `LNOneShotActionExecutor`, `LNPerformActionOperation`, `LNProcessInstanceRegistryClient`, ... : the XPC client side of the intents service; two are Swift classes with an ObjC name), `_LNProcessInstanceRegistryClientErrorDomain` |

Some thousands of names are `@_spi` or internal members that the public interface does not show (`DisplayRepresentation.Components`,
`.descriptionText`, `IntentDialog._GeneratedDialogContent`, `Image.init(inImage:)`, ...). They have no public
declaration to write from: they stay unexported until a probe or a consumer shows their shape (`PROBES.md` P8).

Macros: 15 `#externalMacro(module: "AppIntentsMacros", ...)` declarations (`@AppIntent`, `@AppEntity`, `@AppEnum`,
`@AssistantIntent`, `@AssistantEntity`, `@AssistantEnum`, `@ComputedProperty`, `@DeferredProperty`, `@UnionValue`). The SDK ships
the plugin as a Mach-O dylib per platform (`Developer/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins/libAppIntentsMacros.dylib`,
290 exported names). Xcode's own compiler in the guest loads it; host cross-compilation of an intent client needs a Linux
plugin, as for SwiftData, and is separate work.

## Runtime model

AppIntents mostly declares protocols, metadata and parameter types. Apps do not call a library to run an intent: the build
extracts metadata (`appintentsmetadataprocessor`, which ships in the Xcode toolchain, reads the `_const` parameters and
conformance metadata, hence `_const` in the `.tbd` manglings), the system's intents service (`linkd`, `appintentsd`) reads
that metadata and starts the app through XPC to call `perform()`.

What Xcode needs on Darling is the linking surface: the images that bind AppIntents names must find every name (the
inventory ran Xcode with the four images missing from our tree, so any bind to them is satisfied only by the cache today), and the value types must behave: a
`DisplayRepresentation` compares and carries its parts, `IntentModes` is an option set, an entity identifier round trips
through a string. Nothing here needs the service when the code only declares and inspects. Anything that asks the service
(the `LN*` connection classes, `requestValue`, `requestConfirmation`, `requestDisambiguation`, `IntentParameter` resolution through the system, donation,
`AppShortcutsProvider.updateAppShortcutParameters`) has no counterpart on Darling: those members throw an error instead of
hanging. Which `AppIntentError` or `CocoaError` Apple's throws in a process the service does not know is P9.

## Approach

Layout follows the SwiftData and RelevanceKit overlays: `overlays/AppIntents/*.swift`, `appintents.cmake` (a framework built
with library evolution and `-enable-experimental-feature CompileTimeValues`, module `AppIntents`, installed as
`AppIntents.framework/Versions/A/AppIntents`), `check-exports.py` (done, missing and extra against the `.tbd`), a test in
`overlays/tests/appintents.swift`, `PROBES.md`. Every export is a real implementation; names that need data only a Mac can
give are not exported yet and are listed.

Foundation follow-up (separate fix): the SDK's `String.LocalizationValue.StringInterpolation` has `appendInterpolation<T>(_:)`,
`<T: _FormatSpecifiable>` and `<Subject: NSObject>`; Darling's `overlays/Foundation/LocalizedStringResource.swift` lacks them, so an
`IntentDialog` or `LocalizedStringResource` literal with an interpolated `Int` does not compile there.

Blockers outside this tree: `AppIntents` imports `CoreTransferable` (`IntentFile`, `Transferable` conformances),
`CoreSpotlight` (`IndexedEntity`, `CSSearchableIndex`), `ExtensionFoundation` (`AppExtension` conformances; inventory package
6) and re-exports RelevanceKit (its own branch). None has a Swift module in Darling today. The groups below that need one
wait for it; the rest compiles against Foundation alone.

## Phases

1. (done here) Scaffolding, `check-exports.py`, the small types (`IntentAuthenticationPolicy`, `IntentCollectionSize`,
   `EntityQueryComparatorMode`, `IntentModes`), the display value types (`TypeDisplayRepresentation`,
   `DisplayRepresentation` and `.Image`, `IntentDescription`, `IntentDialog` without its generated content), the protocols
   `InstanceDisplayRepresentable`, `CaseDisplayRepresentable`, `TypeDisplayRepresentable`, `DisplayRepresentable`,
   `StaticDisplayRepresentable`, `PersistentlyIdentifiable`, `EntityIdentifierConvertible` and its four conformances.
2. `AppIntentsTypeSupport`: needs the protocol requirements, which neither the SDK nor the public documentation give (P10).
   Probe first, then `IntentValueConvertible` and its family with the Foundation and `Measurement` conformances.
3. (started) `_IntentValue`, `Resolver`, `ResolverSpecification`, `IntentParameterContext`, the standard resolvers and the standard types' conformances. Not yet: `ResolverSpecificationBuilder` (parameter packs), `RangeCheckingResolver.checkParameterRangeContains` (needs the parameter's range, which comes with `IntentParameter`), `ResultsCollection`. Known gap: the generic witness table patterns of `StringFromIntResolver` and `EmptyResolverSpecification` (Swift 6.3.3 vs Apple's compiler). Next: `AppValue`, `AppEnum`, `AppEntity`, `EntityIdentifier`, `IntentResult` and the result protocols, the
   resolver and `ResolverSpecification` machinery, `IntentParameter` and `EntityProperty` (the 5652-name group: one generic
   type, its `Value`-constrained initializers).
4. `AppIntent`, `ParameterSummary`, queries, `IntentDialog` generated content, `AppDependencyManager`, errors, executors
   (the service-facing members throw).
5. System entity value types and prototypes.
6. `AppShortcuts`, `AssistantSchemas`.
7. `AppIntentSchemas` (from its `.tbd`; no interface, so its shape needs probes) and `IntentsCore` (23 ObjC classes: darling).
8. Linux macro plugin for host builds.

## Mac probes

`PROBES.md`. Each probe is marked `// probe: Pn` in the source where it applies and is answered by calling the exported API
on a Mac.
