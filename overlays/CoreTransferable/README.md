# CoreTransferable (clean-room overlay)

`Transferable`, `TransferRepresentation` and its builder, `DataRepresentation`, `FileRepresentation`, `ProxyRepresentation`,
`CodableRepresentation`, `SentTransferredFile`, `ReceivedTransferredFile`, `TransferRepresentationVisibility`, the
`Transferable` import and export API and the `NSItemProvider` bridge, plus the conformances of `Data`, `String`, `URL`
and `AttributedString`.

Sources: the public declarations of the module's Swift interface in the iOS simulator SDK (declarations only; no
inlinable body was copied), the export NAMES of the SDK's public `.tbd` (to measure parity), and Apple's public
documentation. No Apple binary, disassembly, private header or strings table was read.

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

Against the SDK's `CoreTransferable.tbd` (iOS simulator): 143 of 287 names match; 1 extra
(`TransferRepresentation<>.body` property descriptor of the default body); 144 missing:

- SPI the interface does not declare, whose signatures are not derivable from names: `_decomposedTransferRepresentation`,
  `_TransferRepresentationInputs/Outputs/Value`, `ResolvedTransferRepresentation`, `DataTransferRepresentation`,
  `FileTransferRepresentation`, `ProxyTransferRepresentation`, `CodableTransferRepresentation`, `TransferableError`,
  `TransferableCurrency` (and the conformances of `Data`, `SentTransferredFile`, `ReceivedTransferredFile` to it),
  `readableContentTypes`, `writableContentTypes`, `exportedDataContentTypes`, `exportedFileContentTypes`, `data(contentType:)`,
  `init(data:contentType:)`, `file(contentType:fileHandler:)`, `NSItemProvider.registerTransferable`, `CoreTransferableVersionNumber`.
- Protocol witness tables (`WP`) of the representation structs: the compiler emits them only for some conformance shapes.
- `$ld$previous$` entries (iOS-simulator SwiftUI move; this build emits `$ld$hide$` for macOS).

## Probe data needed

Behaviour that public documentation does not fix; the overlay picks the plain choice and each needs a Mac probe:

1. `exportedContentTypes(visibility:)`: an entry is listed when it is at least as widely visible as requested.
2. Export content type match: the first exporting entry whose type conforms to the requested one; no request: the first.
3. Import match: the first importing entry whose type the given type conforms to; no type: the first importer.
4. Does `exported(as:)` / `withExportedFile` honour visibility? Here it does not.
5. Errors thrown when nothing matches (`TransferableError` cases and payloads; here an internal error).
6. Nested modifiers: outer `visibility` and `suggestedFileName` win; conditions combine with AND.
7. `export(to:)` file naming (suggestion, else "Untitled", extension from the type) and collision rule (here " 2", " 3").
8. `SentTransferredFile` with `allowAccessingOriginalFile: false` hands the receiver a copy.
9. Built-in representations: `String` (utf8PlainText only), `URL` (`.url` text only; file URLs not special-cased),
   `AttributedString` (plain text only; attributes, RTF and RTFD not covered), `Data` (`.data`).
10. `CoreTransferableVersionNumber` value; `TransferRepresentationVisibility` team/group mapping to
    `NSItemProviderRepresentationVisibility`.
11. Proxy over an async exporter: nested conditions and file names of the proxy's own representations are ignored.

Dependencies: the Foundation overlay's `URL` is not `Sendable` (the compiler synthesizes the conformance here, with a
warning). `Never.body` is declared as originally defined in SwiftUI, as the interface does; a SwiftUI build that
also defines it needs one of them to drop it.
