# ExtensionFoundation probes

Each item is marked `// probe: Pn` in the sources where it applies. A probe calls the public API on macOS 26 and records
results. The plan is `~/.claude/projects/darling-swift/plans/extensionfoundation.md`.

`AppExtension` and `AppExtensionConfiguration` are protocols with no behaviour, so nothing in them depends on a probe. The open
probes belong to the members that read Apple's extension data or its service, which later tasks add:

- **P4: discovery locations.** Whether an app's extensions are found only under `Contents/Extensions`, or also `Contents/PlugIns`,
  and whether `EXAppExtensionAttributes.EXExtensionPointIdentifier` in the extension's Info.plist is the only key used.
- **P5: `AppExtensionIdentity.id`.** Its format, and where `localizedName` comes from.
- **P6: `AppExtensionIdentity` `==` and `hash`.** Which fields take part.
- **P7: approval state.** Whether a newly installed third-party extension is enabled, disabled or unapproved.
- **P8: `matching(appExtensionPointIDs:)`.** When the first element arrives, whether it is `[]` when none is approved, what an unknown
  point identifier yields, and what makes the sequence emit again.
- **P9: `Availability`.** The `description` text, and the first value of `availabilityUpdates`.
- **P12: `AppExtensionProcess(configuration:)`.** The error it throws for an unapproved or missing extension.
