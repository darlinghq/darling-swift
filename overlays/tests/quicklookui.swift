// Copyright (C) 2026 Lubos Dolezel
//
// libswiftQuickLookUI: QLPreviewReply's Swift initializers and stringEncoding. Build it against the overlay module and
// link libswiftQuickLookUI, QuickLookUI (with the QLPreviewReply of this Darling checkout), PDFKit and
// UniformTypeIdentifiers; it prints one line per check and PASS when all hold. The module map and API notes of
// overlays/QuickLookUI have to be given to the compiler (quicklookui.cmake). It uses the DarlingHost category of
// QLPreviewReply.h to run the blocks that the initializers store, which macOS has no equivalent of.
import CoreGraphics
import Foundation
import QuickLookUI
import UniformTypeIdentifiers

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

struct Failure: Error {}

func makeContext() -> CGContext {
    CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

// stringEncoding: UTF-8 until set, a String.Encoding both ways, and the Objective-C property underneath.
let defaults = QLPreviewReply(contextSize: CGSize(width: 1, height: 1), isBitmap: true) { _, _ in }
check("stringEncoding defaults to utf8", defaults.stringEncoding == .utf8)
defaults.stringEncoding = .utf16
check("stringEncoding stores the encoding", defaults.stringEncoding == .utf16)
check("stringEncoding is the NSStringEncoding property",
      (defaults.value(forKey: "stringEncoding") as? UInt) == String.Encoding.utf16.rawValue)
check("title defaults to the empty string", defaults.title == "")
check("attachments default to empty", defaults.attachments.isEmpty)

// Drawing: the closure gets the context and the reply, and a throw becomes the NSError of the block.
var drawnReply: QLPreviewReply?
let size = CGSize(width: 20, height: 10)
let drawing = QLPreviewReply(contextSize: size, isBitmap: false) { context, reply in
    drawnReply = reply
    context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
}
check("drawing records the kind", drawing.kind == .drawing && drawing.contentSize == size && !drawing.isBitmap)
check("drawing runs the closure", (try? drawing.draw(into: makeContext())) != nil)
check("drawing passes the reply itself", drawnReply === drawing)

let failing = QLPreviewReply(contextSize: size, isBitmap: true) { _, _ in throw CocoaError(.fileReadNoSuchFile) }
var drawError: NSError?
do { try failing.draw(into: makeContext()) } catch { drawError = error as NSError }
check("a throw from the drawing closure is the NSError",
      drawError?.domain == NSCocoaErrorDomain && drawError?.code == CocoaError.fileReadNoSuchFile.rawValue)
check("drawing keeps isBitmap", failing.isBitmap)

// Data: the content type reaches the reply, and the closure's Data comes back.
let payload = Data("hello".utf8)
let dataReply = QLPreviewReply(dataOfContentType: .plainText, contentSize: size) { reply in
    reply.title = "made"
    return payload
}
check("data records the kind and type",
      dataReply.kind == .data && dataReply.contentSize == size && dataReply.contentType?.identifier == UTType.plainText.identifier)
check("data returns the closure's Data", (try? dataReply.createData()) == payload)
check("data closure may update the reply", dataReply.title == "made")

let dataFailure = QLPreviewReply(dataOfContentType: .html, contentSize: .zero) { _ in throw Failure() }
var dataError: NSError?
do { _ = try dataFailure.createData() } catch { dataError = error as NSError }
check("a throw from the data closure is an NSError", dataError != nil)

// PDF: the closure's document comes back unchanged; a throw becomes the NSError. PDFKit's own class makes the
// document, through the runtime.
let documentClass = NSClassFromString("PDFDocument") as! NSObject.Type
let document = unsafeBitCast(documentClass.init(), to: PDFDocument.self)
let pdf = QLPreviewReply(forPDFWithPageSize: CGSize(width: 612, height: 792)) { _ in document }
check("pdf records the kind and page size", pdf.kind == .pdf && pdf.contentSize == CGSize(width: 612, height: 792))
check("pdf returns the closure's document", (try? pdf.createDocument()) === document)
let pdfFailure = QLPreviewReply(forPDFWithPageSize: .zero) { _ in throw Failure() }
check("a throw from the pdf closure is an NSError", (try? pdfFailure.createDocument()) == nil)

// A reply of another kind refuses the other blocks.
var wrongKind: NSError?
do { _ = try drawing.createData() } catch { wrongKind = error as NSError }
check("data of a drawing reply fails with featureUnsupported", wrongKind?.code == CocoaError.featureUnsupported.rawValue)

print(failures == 0 ? "PASS" : "FAIL: \(failures)")
exit(failures == 0 ? 0 : 1)
