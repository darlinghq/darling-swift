# QuickLookUI probes

Each item is marked `// probe: Pn` where it applies: in `QuickLookUI.swift`, or in `QLPreviewReply.m` of Darling's
QuickLookUI framework. A probe calls the public API of the macOS framework in a guest or on a Mac and records results
only.

- **P1: defaults of a new reply.** For a reply made by each of the four initializers: `stringEncoding` (documented as
  UTF-8), `title` (documented as empty by "if left as the empty string") and `attachments` (Darling: an empty
  dictionary; macOS may give nil or an empty dictionary).
- **P2: copy semantics.** Set `title` and `attachments` to mutable values, change the originals, and read them back
  (the header says `copy`). Same for `QLPreviewReplyAttachment`'s `data` and `contentType`.
- **P3: bare `-init` and `+new`.** Whether `QLPreviewReply` and `QLPreviewReplyAttachment` allow them or raise, and what
  the `-description` of a reply made by each initializer prints.
- **P4: nil arguments.** `initWithFileURL:` with a non-file URL, `initWithDataOfContentType:` with a nil block, and
  `QLPreviewReplyAttachment initWithData:contentType:` with a nil type: accepted, ignored or an exception. Darling
  accepts all of them and stores what it is given.
- **P5: protocol conformances.** Whether the two classes conform to `NSSecureCoding` or `NSCopying`, and their
  superclass and instance size.
