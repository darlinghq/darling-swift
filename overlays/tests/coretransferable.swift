// CoreTransferable through the libswiftCoreTransferable overlay: representation order, content type selection,
// conditions, visibility, file names, data and file conversion, and the proxy and Codable representations.
// Marker: SWIFTOVL-CORETRANSFERABLE-4C7A.
import Foundation
import CoreTransferable
import UniformTypeIdentifiers

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func fails<T>(_ label: String, _ body: () async throws -> T) async {
    do { _ = try await body(); check(false, label + " throws") } catch { check(true, label + " throws") }
}

struct Note: Codable, Equatable, Transferable {
    var title: String
    var body: String

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
        DataRepresentation(exportedContentType: .utf8PlainText) { Data(($0.title + "\n" + $0.body).utf8) }
            .exportingCondition { !$0.body.isEmpty }
            .suggestedFileName("note")
        ProxyRepresentation(exporting: { $0.title }, importing: { Note(title: $0, body: "") })
    }
}

struct Secret: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .data, exporting: { _ in Data() }, importing: { _ in Secret() })
        DataRepresentation(exportedContentType: .pdf) { _ in Data() }.visibility(.ownProcess)
    }
}

struct Report: Equatable, Transferable {
    var text: String
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .pdf, exporting: { report in
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("report-\(UUID().uuidString).pdf")
            try Data(report.text.utf8).write(to: file)
            return SentTransferredFile(file, allowAccessingOriginalFile: false)
        }, importing: { received in
            Report(text: String(decoding: try Data(contentsOf: received.file), as: UTF8.self))
        })
        .suggestedFileName { "report-" + String($0.text.prefix(3)) }
    }
}

// Run in an async context.
func run() async throws {
    // built-in conformances
    check(try await "héllo".exported(as: .utf8PlainText) == Data("héllo".utf8), "String exports UTF-8 plain text")
    check(try await String(importing: Data("abc".utf8), contentType: .utf8PlainText) == "abc", "String imports UTF-8 plain text")
    check(try await Data(importing: Data([1, 2, 3]), contentType: .data) == Data([1, 2, 3]), "Data imports as data")
    check(try await Data([9, 8]).exported(as: .data) == Data([9, 8]), "Data exports as data")
    let url = URL(string: "https://example.com/a?b=c")!
    check(try await URL(importing: url.exported(as: .url), contentType: .url) == url, "URL round-trips as .url")
    check(String.exportedContentTypes() == [.utf8PlainText], "String exports exactly utf8PlainText")
    check(Data.importedContentTypes() == [.data], "Data imports exactly data")
    await fails("a type nothing exports") { try await "x".exported(as: .pdf) }
    await fails("a type nothing imports") { try await String(importing: Data(), contentType: .pdf) }

    // order and visibility
    let note = Note(title: "T", body: "B")
    check(Note.exportedContentTypes() == [.json, .utf8PlainText], "Note exports json then plain text, in declaration order")
    check(Secret.exportedContentTypes() == [.data], "the default visibility lists only what everyone sees")
    check(Secret.exportedContentTypes(visibility: .ownProcess) == [.data, .pdf], "ownProcess lists every representation")
    check(Note.importedContentTypes() == [.json, .utf8PlainText], "Note imports json and the proxy's plain text")

    // conditions and file names
    check(note.exportedContentTypes() == [.json, .utf8PlainText], "the condition holds for a note with a body")
    check(note.suggestedFilename == nil, "the first exporting representation (json) has no suggested name")
    check(try await Note(title: "T", body: "").exported(as: .utf8PlainText) == Data("T".utf8), "with the condition false, export falls through to the proxy")

    // codable, proxy, data
    let json = try await note.exported(as: .json)
    check(try await Note(importing: json, contentType: .json) == note, "Codable round trip")
    check(try await note.exported(as: .utf8PlainText) == Data("T\nB".utf8), "the data representation exports title and body")
    check(try await Note(importing: Data("only title".utf8), contentType: .utf8PlainText) == Note(title: "only title", body: ""), "the proxy imports through String")
    check(try await note.exported(as: .plainText) == Data("T\nB".utf8), "a request for a supertype takes a conforming representation")

    // files
    let report = Report(text: "quarterly")
    check(Report.exportedContentTypes() == [.pdf], "Report exports pdf")
    check(report.suggestedFilename == "report-qua", "a dynamic suggested file name sees the item")
    check(try await report.exported(as: .pdf) == Data("quarterly".utf8), "a file representation exports as data too")
    let name = try await report.withExportedFile(contentType: .pdf) { file -> String in
        check(FileManager.default.fileExists(atPath: file.path), "the exported file exists inside the handler")
        check(file.pathExtension == "pdf", "the exported file keeps the type's extension")
        return file.lastPathComponent
    }
    check(name == "report-qua.pdf", "the exported file is named by the suggestion (\(name))")
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("ct-test-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let exported = try await report.export(to: directory, contentType: .pdf)
    check(exported.deletingLastPathComponent().path == directory.path || exported.deletingLastPathComponent().path + "/" == directory.path + "/", "export(to:) writes into the directory")
    check(exported.lastPathComponent == "report-qua.pdf", "export(to:) names the file by the suggestion (\(exported.lastPathComponent))")
    check(try Data(contentsOf: exported) == Data("quarterly".utf8), "export(to:) writes the content")
    let again = try await report.export(to: directory, contentType: .pdf)
    check(again != exported && FileManager.default.fileExists(atPath: exported.path), "export(to:) does not overwrite a file already there")
    check(try await Report(importing: exported, contentType: .pdf) == report, "a file imports through a file representation")
    check(try await Report(importing: Data("viaData".utf8), contentType: .pdf) == Report(text: "viaData"), "bytes import through a file representation")

#if canImport(ObjectiveC)
    // item providers
    let provider = NSItemProvider()
    provider.register(Note(title: "P", body: "Q"))
    check(provider.hasItemConforming(toTypeIdentifier: UTType.json.identifier), "register adds the json representation")
    check(provider.hasItemConforming(toTypeIdentifier: UTType.utf8PlainText.identifier), "register adds the plain text representation")
    let loaded: Result<Note, Error> = await withCheckedContinuation { continuation in
        _ = provider.loadTransferable(type: Note.self) { continuation.resume(returning: $0) }
    }
    check((try? loaded.get()) == Note(title: "P", body: "Q"), "loadTransferable returns the registered item")
    let reportProvider = NSItemProvider()
    reportProvider.register(Report(text: "viaProvider"))
    let loadedReport: Result<Report, Error> = await withCheckedContinuation { continuation in
        _ = reportProvider.loadTransferable(type: Report.self) { continuation.resume(returning: $0) }
    }
    check((try? loadedReport.get()) == Report(text: "viaProvider"), "a file representation loads through the provider")
#endif
}

do {
    try await run()
} catch {
    check(false, "unexpected error \(error)")
}
print("SWIFTOVL-CORETRANSFERABLE-4C7A", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
