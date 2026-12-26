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
visibility, names, data/file conversion, Codable, proxy, the version symbols and the item provider round trip. A check
labelled `guard:` held before the macOS measurements were applied. The part that needs neither `NSItemProvider` nor
Objective-C was run on Linux against stand-in `UniformTypeIdentifiers` and `Combine` modules (PASS); the rest and the
real `UTType` need a guest run (pending).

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
- `$ld$previous$` entries (SwiftUI move on older systems; this build emits `$ld$hide$` for macOS).
- Extra exports: names this build exports that the cache does not (reported per build in the PR body).

The `body` witness of the Never-bodied representations is `@_spi(CoreTransferable) @_alwaysEmitIntoClient`: the public
interface declares none. Its property descriptor is exported; nothing else is. The module builds with it at -O2. Whether a separate client module sees
it as satisfying the requirement is checked by the guest run; the fallback is a public per-struct `body`.

## Measured on macOS 26.1 and 26.7.3

Public API probes.

- Visibility: a content type is listed when its entry is at least as widely visible as requested, in declaration order.
  `importedContentTypes`, `exported(as:)`, `withExportedFile` and `export(to:)` ignore visibility. `NSItemProvider`
  registers every visibility; `.all`, `.group` and `.ownProcess` have the raw values 0, 2 and 3.
- Selection: an export takes the first entry whose type conforms to the requested one. With no type, `withExportedFile`
  and `export(to:)` take the first entry even when its condition is false. An import takes the first entry whose type
  is the requested one or conforms to it, so a supertype works and a subtype fails; with no type, the first importer.
- Errors: a type nothing exports throws "[CoreTransferable] No content types conforming to <type> found." (code 0). A
  type nothing imports and a throwing or cancelled importer give "[CoreTransferble] Importing the item failed for an
  unknown reason." (code 3). A throwing or cancelled exporter gives the same with "Exporting" (code 4). The
  misspelling is Apple's. A write that fails in
  `export(to:)` is exportFailed too; here so is a sent file that cannot be read.
- Modifiers: the outer `visibility` and `suggestedFileName` win, conditions combine with AND, and `suggestedFilename`
  does not depend on conditions. A proxy applies its representation's conditions and keeps its static name unless an
  outer one is set.
- File names: a file representation keeps the sent file's name and adds "-<UUID>" on a collision; `withExportedFile`
  hands over a copy even with `allowAccessingOriginalFile`. Bytes take the suggestion, else a UUID, get the extension
  `URL.appendingPathComponent(_:conformingTo:)` gives, and overwrite.
- Import: `init(importing:)` passes the original file. From an item provider it is a copy, there after the completion
  and gone two seconds later, unless the representation opens in place.
- Built-ins: `String` is utf8PlainText. `Data` is `.data`. `URL` imports `.url` and `.fileURL` and exports a file URL
  as both. `NSAttributedString`, `Int` and `Bool` do not conform.
- `NSItemProvider.register` takes the item at once, leaves out entries whose condition is false, and runs an exporter
  only when its type is loaded.
- Version symbols: number 1, string "@(#)PROGRAM:CoreTransferable  PROJECT:CoreTransferable-1" and a newline.

## Still different from macOS

- Suggested names: macOS writes "../x.txt" outside the destination folder, writes "", "." and ".." beside it, and fails
  for "a/b.txt". Only the last path component is used here ("x.txt", "b.txt"), and a UUID stands in for "", "." and
  "..": a suggested name often comes from a document's content, and must not choose where a file lands.
- `AttributedString` is plain text only. macOS exports flat RTFD, RTF and plain text and also imports HTML; writing
  those needs AppKit's document writers, which this framework does not link.
- Scratch and received files are in the temporary directory, not `Library/Caches/com.apple.CoreTransferable`.
- A file loaded through an item provider keeps the source's name on macOS; Darling's Foundation names it "item".
- Darling's Foundation treats every registration visibility as `.all` and has no public getter for it, so the value a
  registration passes is not tested. It also matches a provider's type identifiers exactly, without conformance.

## Probe data needed

The overlay picks the plain choice for these.

1. The other `TransferableError` cases, their descriptions, and which payload case macOS numbers 0.
2. `exported(as:)` with a type when no condition holds (here it throws), and `exported(as: nil)` (here it takes the
   first entry, as the file calls do).
3. Proxy over an async exporter: its representation's conditions and computed file names are ignored here.
4. `SentTransferredFile.init(_:isTemporary:)` sets `allowAccessingOriginalFile = isTemporary` (a guess; not public).
5. `NSItemProvider.init(transferable:)` registers as `register(_:)` does, and `registerTransferable` exports at once,
   keeping a temporary file because it answers every load.
6. A file entry passes `allowAccessingOriginalFile` as the provider's `coordinated` flag.
7. `representationType` of a file representation: here `SentTransferredFile`; its importer is given `ReceivedTransferredFile`.
8. The SPI accessors (`readableContentTypes`, `data(contentType:)` and the like) map to the public calls; the
   `suggestedFileName` getter of a resolved representation is nil for a computed name.
9. `_TransferRepresentationInputs` members, `TransferableCurrency` requirements and the members of
   `CTAttributedStringWrapper` and `CTAttributedStringConstant`: none is derivable from the names, so none exists here.

Dependencies: the Foundation overlay's `URL` is not `Sendable` (the compiler synthesizes the conformance here, with a
warning). `Never.body` is declared as originally defined in SwiftUI, as the interface does; a SwiftUI build that
also defines it needs one of them to drop it.
