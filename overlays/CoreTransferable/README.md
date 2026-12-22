# CoreTransferable (clean-room overlay)

`Transferable`, `TransferRepresentation` and its builder, `DataRepresentation`, `FileRepresentation`, `ProxyRepresentation`,
`CodableRepresentation`, `SentTransferredFile`, `ReceivedTransferredFile`, `TransferRepresentationVisibility`, the
`Transferable` import and export API and the `NSItemProvider` bridge, plus the conformances of `Data`, `String`, `URL`
and `AttributedString`.

Sources: the public declarations of the module's Swift interface (macOS SDK), Apple's public documentation, and the
export NAMES of the macOS cache library (names only, demangled, to fix the shapes of the SPI the interface omits and to
measure parity). No Apple binary, disassembly, private header or strings table was read.

Provenance of the code: everything is written for Darling. The result builder bodies in `Transferable.swift` (the
`@_alwaysEmitIntoClient` `buildBlock` overloads) are the trivial bodies the public interface prints for them; the ABI
fixes them, so they mirror it. No other body of the interface was copied.

## Layout

- `Transferable.swift`: protocols, result builder, visibility, `Never` conformances.
- `Representations.swift`: the representation structs and the modifiers.
- `Engine.swift`: a representation tree is flattened to ordered entries (content type, direction, visibility,
  condition, file name, exporter, importer); data and file payloads convert into each other through scratch files.
- `TransferableAPI.swift`, `Conformances.swift`, `NSItemProvider+Transferable.swift`.

## Build and test

`overlays/tests/coretransferable.swift` (marker SWIFTOVL-CORETRANSFERABLE-4C7A) covers selection, order, conditions,
visibility, names, data/file conversion, Codable, proxy and the item provider round trip. The non-provider part was run
on Linux against stand-in `UniformTypeIdentifiers` and `Combine` modules (PASS); the provider part and the real `UTType`
need a guest run (pending).

## Export parity (names only)

Measured against the 282 export names of the macOS cache library (count refreshed on each build; see the PR body).
The earlier measure used the iOS simulator `.tbd`, which lacks the SPI that 71 cache images (AppKit, SwiftUI, SwiftUICore,
AppIntents, WebKit, LinkPresentation and others) link. Implemented from the names: the hidden
`TransferRepresentation._decomposedTransferRepresentation(_:inputs:)` requirement (dispatch thunk and method descriptor
follow from it being a requirement), `ResolvedTransferRepresentation`, `TransferableCurrency`, `TransferableError` (its two `noConformingContentTypes*` cases carry a labeled payload; the label spelling is probe data),
`_TransferRepresentationInputs/Outputs/Value`, `DataTransferRepresentation`, `FileTransferRepresentation`,
`ProxyTransferRepresentation`, `CodableTransferRepresentation`, `data(contentType:)`, `init(data:contentType:)`,
`file(contentType:fileHandler:)`, `readableContentTypes`, `writableContentTypes`, `exportedData/FileContentTypes(visibility:)`,
`NSItemProvider.registerTransferable(_:)` and the two `CTAttributedString*` classes (class shape only).

Not implemented, with the reason:

- `__callVisitTransferRepresentationType1`, `__transferRepresentationDescriptor`: the names carry no type or signature.
- `_CoreTransferableVersionString`, `_CoreTransferableVersionNumber`: the values cannot be derived; a placeholder would be a guess.
- `$ld$previous$` entries (SwiftUI move on older systems; this build emits `$ld$hide$` for macOS).
- Extra exports: names this build exports that the cache does not (reported per build in the PR body).

The `body` witness of the Never-bodied representations is `@_spi(CoreTransferable) @_alwaysEmitIntoClient`: the public
interface declares none. Its property descriptor is exported; nothing else is. The module builds with it at -O2. Whether a separate client module sees
it as satisfying the requirement is checked by the guest run; the fallback is a public per-struct `body`.

## Probe data needed

Behaviour that public documentation does not fix; the overlay picks the plain choice and each needs a Mac probe:

1. `exportedContentTypes(visibility:)`: an entry is listed when it is at least as widely visible as requested.
2. Export content type match: the first exporting entry whose type conforms to the requested one; no request: the first.
3. Import match: the first importing entry whose type the given type conforms to; no type: the first importer.
3a. `TransferableError` case thrown per failure (here: no match for a requested type throws `noConformingContentTypes` /
    `noConformingContentTypesForExport`, otherwise `importFailed` / `exportFailed`; `coordinatedFileReadingFailed` is never
    thrown) and its description strings.
4. Does `exported(as:)` / `withExportedFile` honour visibility? Here it does not.
6. Nested modifiers: outer `visibility` and `suggestedFileName` win; conditions combine with AND.
7. `export(to:)` file naming (suggestion, else "Untitled", extension from the type) and collision rule (here " 2", " 3").
8. `SentTransferredFile` with `allowAccessingOriginalFile: false` hands the receiver a copy.
9. Built-in representations: `String` (utf8PlainText only), `URL` (`.url` text only; file URLs not special-cased),
   `AttributedString` (plain text only; attributes, RTF and RTFD not covered), `Data` (`.data`).
10. `TransferRepresentationVisibility` team/group mapping to
    `NSItemProviderRepresentationVisibility`.
11. Proxy over an async exporter: nested conditions and file names of the proxy's own representations are ignored.
12. `SentTransferredFile.init(_:isTemporary:)` sets `allowAccessingOriginalFile = isTemporary` (a guess; the symbol exists).
13. `NSItemProvider.init(transferable:)` registers as `register(_:)` does (a guess; the symbol exists).
14. A file entry passes `allowAccessingOriginalFile` as the provider's `coordinated` flag.
15. `suggestedFileName` is ignored when the original file is handed over (`allowAccessingOriginalFile` or temporary).
16. `representationType` of a file representation: here `SentTransferredFile`; its importer is given `ReceivedTransferredFile`.
17. A throwing `exportingCondition` counts as false; `suggestedFileName` setter stores a static name, its getter is nil
    for a dynamic one.
18. `readableContentTypes` = imported types, `writableContentTypes` = exported types at `.all`; `data(contentType:)` =
    `exported(as:)`; `file(contentType:fileHandler:)` = `withExportedFile`; `exportedDataContentTypes` and
    `exportedFileContentTypes` split the exported types by data or file.
19. `registerTransferable` exports eagerly (its autoclosure is declared `@escaping`, as the cache mangling `yYbXA` shows, but is evaluated before the first suspension) and registers the results; a temporary sent
    file is not removed there (it answers every load), and `register(_:)` removes it after the load completion returns
    (does the provider copy the file before then?).
20. `_TransferRepresentationInputs` members, `TransferableCurrency` requirements and the members of `CTAttributedStringWrapper`
    and `CTAttributedStringConstant`: none is derivable from the names, so none exists here.
21. Version string and number values (`_CoreTransferableVersionString/Number`).

Dependencies: the Foundation overlay's `URL` is not `Sendable` (the compiler synthesizes the conformance here, with a
warning). `Never.body` is declared as originally defined in SwiftUI, as the interface does; a SwiftUI build that
also defines it needs one of them to drop it.
