// CoreTransferable through the libswiftCoreTransferable overlay: representation order, content type selection,
// conditions, visibility, file names, data and file conversion, and the proxy and Codable representations.
// A check labelled "guard:" held before the macOS measurements were applied.
// Marker: SWIFTOVL-CORETRANSFERABLE-4C7A.
import Foundation
@_spi(CoreTransferable) import CoreTransferable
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

struct Suggested: Transferable {
    var name: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { _ in Data("x".utf8) }.suggestedFileName { $0.name }
    }
}

/// Its file name comes through a proxy.
struct Relayed: Transferable {
    var name: String
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (value: Relayed) in Named(name: value.name) }
    }
}

struct Named: Transferable {
    var name: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { _ in Data("new".utf8) }.suggestedFileName { $0.name }
    }
}

struct Mixed: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .json, exporting: { _ in Data() }, importing: { _ in Mixed() }).visibility(.ownProcess)
        DataRepresentation(contentType: .utf8PlainText, exporting: { _ in Data() }, importing: { _ in Mixed() }).visibility(.group)
        DataRepresentation(contentType: .png, exporting: { _ in Data() }, importing: { _ in Mixed() })
    }
}

struct Refused: Error {}
struct Failing: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .utf8PlainText) { _ -> Failing in throw Refused() }
    }
}

struct Unread: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .utf8PlainText) { _ in Unread() }
    }
}

struct BadExport: Transferable {
    var cancel: Bool
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { value -> Data in
            if value.cancel { throw CancellationError() }
            throw Refused()
        }
    }
}

struct Nested: Transferable {
    var value: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { Data($0.value.utf8) }
            .visibility(.ownProcess)
            .visibility(.group)
            .suggestedFileName("b")
            .suggestedFileName("a")
            .exportingCondition { $0.value.contains("A") }
            .exportingCondition { $0.value.contains("B") }
    }
}

struct Inner: Transferable {
    var allowed: Bool
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { _ in Data("in".utf8) }
            .exportingCondition { $0.allowed }
            .suggestedFileName("InnerName")
    }
}

struct Outer: Transferable {
    var outer: Bool, inner: Bool
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (value: Outer) in Inner(allowed: value.inner) }
            .exportingCondition { $0.outer }
            .suggestedFileName("OuterName")
    }
}

struct Bare: Transferable {
    var inner: Bool
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (value: Bare) in Inner(allowed: value.inner) }
    }
}

/// The first representation is barred, the second is not.
struct Two: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { _ in Data() }.exportingCondition { _ in false }.suggestedFileName("one")
        DataRepresentation(exportedContentType: .utf8PlainText) { _ in Data() }.suggestedFileName("two")
    }
}

final class Seen: @unchecked Sendable { var path = "" }
let seen = Seen()

struct Kept: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .pdf) { seen.path = $0.file.path; return Kept() }
    }
}

/// Sends a file of a fixed name, and records what it was given on import.
struct Fixed: Transferable {
    var source: URL
    var original = false
    var receivedOriginal = false
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .pdf, exporting: { SentTransferredFile($0.source, allowAccessingOriginalFile: $0.original) },
            importing: { Fixed(source: $0.file, receivedOriginal: $0.isOriginalFile) })
            .suggestedFileName("Foo")
    }
}

struct Bytes: Transferable {
    var named: Bool
    var text: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { Data($0.text.utf8) }
            .suggestedFileName { $0.named ? "DataFoo" : nil }
    }
}

/// "<base>-<UUID>.<extension>"
func isUniqued(_ name: String, _ base: String, _ ext: String) -> Bool {
    guard name.hasPrefix(base + "-"), name.hasSuffix("." + ext) else { return false }
    return UUID(uuidString: String(name.dropFirst(base.count + 1).dropLast(ext.count + 1))) != nil
}

final class Box<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value?
    func set(_ new: Value) { lock.lock(); value = new; lock.unlock() }
    func get() -> Value? { lock.lock(); defer { lock.unlock() }; return value }
}

struct NoCompletion: Error {}

/// What `start` hands to its completion. One that does not arrive in five seconds is a failure, not a hang.
func arrival<Value>(_ start: (@escaping @Sendable (Value) -> Void) -> Void) async throws -> Value {
    let box = Box<Value>()
    start { box.set($0) }
    for _ in 0..<500 {
        if let value = box.get() { return value }
        try await Task.sleep(nanoseconds: 10_000_000)
    }
    throw NoCompletion()
}

struct Tally: Transferable {
    let runs: Counter
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .utf8PlainText) { $0.runs.count += 1; return Data("t".utf8) }
    }
}

/// Sends `source`, and records what a load gives its importer.
struct Wrapped: Transferable {
    var source: URL
    var allow = false
    var isOriginal = false
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .utf8PlainText) { SentTransferredFile($0.source, allowAccessingOriginalFile: $0.allow) }
            importing: { Wrapped(source: $0.file, isOriginal: $0.isOriginalFile) }
    }
}

struct WrappedInPlace: Transferable {
    var source: URL
    var allow = false
    var isOriginal = false
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .utf8PlainText, shouldAttemptToOpenInPlace: true) { SentTransferredFile($0.source, allowAccessingOriginalFile: $0.allow) }
            importing: { WrappedInPlace(source: $0.file, isOriginal: $0.isOriginalFile) }
    }
}

final class Counter: @unchecked Sendable { var count = 0 }

func decompose<R: TransferRepresentation>(_ representation: R) -> [ResolvedTransferRepresentation] {
    R._decomposedTransferRepresentation(_TransferRepresentationValue(representation), inputs: _TransferRepresentationInputs()).storage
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
    check(name.hasPrefix("report-") && name != "report-qua.pdf", "a sent file keeps its own name, not the suggestion (\(name))")
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("ct-test-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let exported = try await report.export(to: directory, contentType: .pdf)
    check(exported.deletingLastPathComponent().path == directory.path || exported.deletingLastPathComponent().path + "/" == directory.path + "/", "export(to:) writes into the directory")
    check(exported.lastPathComponent != "report-qua.pdf", "export(to:) keeps a sent file's name (\(exported.lastPathComponent))")
    check(try Data(contentsOf: exported) == Data("quarterly".utf8), "export(to:) writes the content")
    let again = try await report.export(to: directory, contentType: .pdf)
    check(again != exported && FileManager.default.fileExists(atPath: exported.path), "guard: export(to:) does not overwrite a sent file already there")
    check(try await Report(importing: exported, contentType: .pdf) == report, "a file imports through a file representation")
    check(try await Report(importing: Data("viaData".utf8), contentType: .pdf) == Report(text: "viaData"), "bytes import through a file representation")

    for (suggestion, expected) in [("plain", "plain.txt"), ("dot.name", "dot.name.txt"), ("x.txt", "x.txt"), ("x.md", "x.md.txt"), ("x.jpg", "x.jpg.txt")] {
        let got = try await Suggested(name: suggestion).withExportedFile(contentType: nil) { $0.lastPathComponent }
        check(got == expected, (suggestion == "x.txt" ? "guard: " : "") + "'\(suggestion)' as UTF-8 text is named \(expected) (\(got))")
    }
    for (suggestion, expected) in [("../x", "x.txt"), ("a/b", "b.txt"), ("/abs", "abs.txt"), ("..", nil), (".", nil), ("", nil), ("///", nil), ("../\u{301}victim.txt", "\u{301}victim.txt")] as [(String, String?)] {
        let got = try? await Named(name: suggestion).withExportedFile(contentType: nil) { file in
            (file.lastPathComponent, file.deletingLastPathComponent().lastPathComponent)
        }
        let fits = got.map { name, folder in folder.hasPrefix("CoreTransferable-") && (expected.map { $0 == name } ?? (!name.hasPrefix(".") && name.hasSuffix(".txt"))) }
        let guarded = ["/abs", ""].contains(suggestion)
        check(fits == true, (guarded ? "guard: " : "") + "the name '\(suggestion)' stays a file inside its folder (\(got?.0 ?? "threw"))")
    }
    let outside = FileManager.default.temporaryDirectory.appendingPathComponent("ct-safe-\(UUID().uuidString)")
    let inside = outside.appendingPathComponent("dest")
    try FileManager.default.createDirectory(at: inside, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: outside) }
    let victim = outside.appendingPathComponent("victim.txt")
    try Data("precious".utf8).write(to: victim)
    let written = try await Named(name: "../victim.txt").export(to: inside, contentType: nil)
    let survived = try Data(contentsOf: victim)
    check(survived == Data("precious".utf8) && written.deletingLastPathComponent().lastPathComponent == "dest", "guard: export(to:) cannot be named out of its folder")
    // A "/" with a combining mark on it is one Character.
    let marked = outside.appendingPathComponent("\u{301}victim.txt")
    try Data("precious".utf8).write(to: marked)
    _ = try await Named(name: "../\u{301}victim.txt").export(to: inside, contentType: nil)
    let direct = try Data(contentsOf: marked)
    check(direct == Data("precious".utf8), "a marked separator does not leave the folder")
    _ = try await Relayed(name: "../\u{301}victim.txt").export(to: inside, contentType: nil)
    let relayed = try Data(contentsOf: marked)
    check(relayed == Data("precious".utf8), "a marked separator does not leave the folder through a proxy")
    do { _ = try await Failing(importing: Data(), contentType: .utf8PlainText); check(false, "guard: a failing importer throws") } catch {
        check((error as? TransferableError) == .importFailed, "a failing importer's error reaches the caller as importFailed")
    }
    _ = try await Unread(importing: URL(fileURLWithPath: "/nonexistent/missing.txt"), contentType: .utf8PlainText)
    check(true, "guard: a file importer that reads nothing accepts a missing file")
    check(Mixed.exportedContentTypes() == [.png], "guard: .all lists only the entries everyone sees")
    check(Mixed.exportedContentTypes(visibility: .group) == [.utf8PlainText, .png], "guard: .group lists group and wider, in declaration order")
    check(Mixed.exportedContentTypes(visibility: .ownProcess) == [.json, .utf8PlainText, .png], "guard: .ownProcess lists everything")
    check(Mixed.importedContentTypes() == [.json, .utf8PlainText, .png], "guard: imports ignore visibility")
    let untyped = try await note.exported(as: nil)
    check(try await Note(importing: untyped, contentType: .json) == note, "guard: no requested type takes the first exporter")
    for cancel in [false, true] {
        do { _ = try await BadExport(cancel: cancel).exported(as: .utf8PlainText); check(false, "guard: a failing exporter throws") } catch {
            let matches = (error as? TransferableError) == .exportFailed && error._code == 4 && "\(error)" == "[CoreTransferble] Exporting the item failed for an unknown reason."
            check(matches, "an exporter's \(cancel ? "cancellation" : "error") arrives as exportFailed, code 4")
        }
    }
    let bySupertype = try? await String(importing: Data("g".utf8), contentType: .plainText)
    check(bySupertype == "g", "an import by a supertype takes the representation")
    let untyped2 = try? await String(importing: Data("g".utf8), contentType: nil)
    check(untyped2 == "g", "guard: an import without a type takes the first importer")
    do { _ = try await String(importing: Data("g".utf8), contentType: .utf8TabSeparatedText); check(false, "an import by a subtype fails") } catch {
        check((error as? TransferableError) == .importFailed, "an import by a subtype throws importFailed")
    }
    check(Nested(value: "AB").exportedContentTypes(.group) == [.utf8PlainText] && Nested(value: "AB").exportedContentTypes() == [], "guard: the outer visibility wins")
    check(Nested(value: "A").exportedContentTypes(.ownProcess) == [] && Nested(value: "B").exportedContentTypes(.ownProcess) == [], "guard: both conditions must hold")
    check(Nested(value: "AB").suggestedFilename == "a", "guard: the outer file name wins")
    check(Nested(value: "").suggestedFilename == "a", "a file name survives a false condition")
    check(Outer(outer: true, inner: false).exportedContentTypes() == [] && Outer(outer: false, inner: true).exportedContentTypes() == [], "guard: a proxy applies its own and the outer condition")
    check(Outer(outer: true, inner: true).suggestedFilename == "OuterName", "guard: the outer name of a proxy wins")
    check(Bare(inner: true).suggestedFilename == "InnerName", "a proxy keeps the static name of its representation")
    let source = directory.appendingPathComponent("original.bin")
    try Data("o".utf8).write(to: source)
    let out = directory.appendingPathComponent("out")
    try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let first = try await Fixed(source: source).export(to: out, contentType: nil)
    let second = try await Fixed(source: source).export(to: out, contentType: nil)
    check(first.lastPathComponent == "original.bin", "a sent file keeps its name (\(first.lastPathComponent))")
    check(isUniqued(second.lastPathComponent, "original", "bin"), "a collision adds a UUID (\(second.lastPathComponent))")
    let handedOver = try await Fixed(source: source, original: true).withExportedFile(contentType: nil) { $0.path }
    check(handedOver != source.path && handedOver.hasSuffix("/original.bin"), "withExportedFile copies even a file whose original may be accessed")
    check(FileManager.default.fileExists(atPath: source.path), "guard: the original file stays")
    let received = try await Fixed(importing: source, contentType: .pdf)
    check(received.source.path == source.path && received.receivedOriginal, "guard: init(importing:) hands the importer the original file")
    let once = try await Bytes(named: true, text: "1").export(to: out, contentType: nil)
    let twice = try await Bytes(named: true, text: "2").export(to: out, contentType: nil)
    check(once.lastPathComponent == "DataFoo.txt", "guard: bytes take the suggested name")
    let kept = try Data(contentsOf: twice)
    check(twice.lastPathComponent == "DataFoo.txt" && kept == Data("2".utf8), "bytes overwrite a file of the same name (\(twice.lastPathComponent))")
    let unnamed = try await Bytes(named: false, text: "u").export(to: out, contentType: nil).lastPathComponent
    check(unnamed.hasSuffix(".txt") && UUID(uuidString: String(unnamed.dropLast(4))) != nil, "unnamed bytes get a UUID (\(unnamed))")
    check(Bytes(named: false, text: "").suggestedFilename == nil, "guard: a name closure may return none")
    func failsAsExport(_ what: String, _ body: () async throws -> Void) async {
        do { try await body(); check(false, what) } catch { check((error as? TransferableError) == .exportFailed, "\(what) is exportFailed (\(error))") }
    }
    let absent = directory.appendingPathComponent("absent")
    await failsAsExport("bytes into a missing folder") { _ = try await Bytes(named: true, text: "m").export(to: absent, contentType: nil) }
    await failsAsExport("an overlong name") { _ = try await Named(name: String(repeating: "n", count: 300)).export(to: out, contentType: nil) }
    await failsAsExport("a sent file into a missing folder") { _ = try await Fixed(source: source).export(to: absent, contentType: nil) }
    await failsAsExport("export(to:) of a missing sent file") { _ = try await Fixed(source: absent).export(to: out, contentType: nil) }
    await failsAsExport("withExportedFile of a missing sent file") { _ = try await Fixed(source: absent).withExportedFile(contentType: nil) { $0 } }
    await failsAsExport("exported(as:) of a missing sent file") { _ = try await Fixed(source: absent).exported(as: nil) }
    let handler = try? await Bytes(named: true, text: "h").withExportedFile(contentType: nil) { _ -> String in
        do { _ = try await Bytes(named: true, text: "h").withExportedFile(contentType: nil) { _ in throw CocoaError(.featureUnsupported) } }
        catch { return (error as? CocoaError)?.code == .featureUnsupported ? "own" : "\(error)" }
        return "none"
    }
    check(handler == "own", "guard: an error of the handler stays as it is (\(handler ?? "threw"))")
    check(try await Secret().exported(as: .pdf) == Data(), "guard: export ignores visibility")
    let barred = try? await Outer(outer: false, inner: false).withExportedFile(contentType: nil) { $0.lastPathComponent }
    check(barred == "OuterName.txt", "with no type asked for, a file is exported despite false conditions (\(barred ?? "threw"))")
    await fails("guard: a requested type whose conditions are all false") { try await Outer(outer: false, inner: false).withExportedFile(contentType: .utf8PlainText) { $0 } }
    let passing = try await Two().withExportedFile(contentType: nil) { $0.lastPathComponent }
    check(passing == "one.json", "with no type asked for, the first representation is used although barred (\(passing))")
    let barredExport = try await Two().export(to: out, contentType: nil).lastPathComponent
    check(barredExport == "one.json", "export(to:) without a type uses the first representation too (\(barredExport))")
    let gone = try await Bytes(named: true, text: "g").withExportedFile(contentType: nil) { $0 }
    check(!FileManager.default.fileExists(atPath: gone.path), "guard: the exported file is removed after the handler")
    _ = try await Kept(importing: Data("k".utf8), contentType: .pdf)
    check(!seen.path.isEmpty && !FileManager.default.fileExists(atPath: seen.path), "guard: the scratch file made for an importer is removed")
    let target = directory.appendingPathComponent("target.txt")
    try Data("untouched".utf8).write(to: target)
    let linked = directory.appendingPathComponent("linked")
    try FileManager.default.createDirectory(at: linked, withIntermediateDirectories: true)
    try FileManager.default.createSymbolicLink(at: linked.appendingPathComponent("DataFoo.txt"), withDestinationURL: target)
    _ = try await Bytes(named: true, text: "atomic").export(to: linked, contentType: nil)
    let spared = try Data(contentsOf: target)
    check(spared == Data("untouched".utf8), "guard: bytes replace a link instead of writing through it")
    try FileManager.default.createSymbolicLink(at: linked.appendingPathComponent("original.bin"), withDestinationURL: directory.appendingPathComponent("nowhere"))
    let around = try? await Fixed(source: source).export(to: linked, contentType: nil).lastPathComponent
    check(around.map { isUniqued($0, "original", "bin") } == true, "a dangling link counts as a taken name (\(around ?? "threw"))")
    var failed = 0
    for round in 0..<200 {
        let target = directory.appendingPathComponent("race-\(round)")
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        failed += await withTaskGroup(of: Int.self) { group in
            for _ in 0..<4 {
                group.addTask { (try? await Fixed(source: source).export(to: target, contentType: nil)) == nil ? 1 : 0 }
            }
            return await group.reduce(0, +)
        }
    }
    check(failed == 0, "concurrent exports of one name all succeed (\(failed) failed)")
    let file = URL(fileURLWithPath: "/tmp/example.txt")
    check(url.exportedContentTypes() == [.url], "guard: a web URL exports as a URL only")
    check(file.exportedContentTypes() == [.url, .fileURL], "a file URL exports as a URL and as a file URL")
    check(URL.importedContentTypes() == [.url, .fileURL], "URL imports URLs and file URLs")
    let fileBytes = try? await file.exported(as: .fileURL)
    check(fileBytes == Data(file.absoluteString.utf8), "a file URL's bytes are its text")
    check(AttributedString("hi").exportedContentTypes().last == .utf8PlainText, "guard: AttributedString exports plain text")
#if canImport(Darwin)
    let defaults = UnsafeMutableRawPointer(bitPattern: -2)   // RTLD_DEFAULT
    let number = dlsym(defaults, "CoreTransferableVersionNumber")?.load(as: Double.self)
    check(number == 1, "CoreTransferableVersionNumber is 1")
    let string = dlsym(defaults, "CoreTransferableVersionString").map { String(cString: $0.assumingMemoryBound(to: CChar.self)) }
    check(string == "@(#)PROGRAM:CoreTransferable  PROJECT:CoreTransferable-1\n", "CoreTransferableVersionString")
#endif
    // names-derived API and the decomposition requirement
    check(Note.readableContentTypes == Note.importedContentTypes(), "readableContentTypes lists the imported types")
    check(Note.writableContentTypes == Note.exportedContentTypes(), "writableContentTypes lists the exported types")
    check(Report.exportedFileContentTypes(visibility: .all) == [.pdf] && Report.exportedDataContentTypes(visibility: .all).isEmpty, "a file representation is listed as a file type only")
    check(String.exportedDataContentTypes(visibility: .all) == [.utf8PlainText] && String.exportedFileContentTypes(visibility: .all).isEmpty, "a data representation is listed as a data type only")
    check(try await Note(importing: note.data(contentType: .json), contentType: .json) == note, "data(contentType:) exports bytes that import back")
    check(try await Note(data: json, contentType: .json) == note, "init(data:contentType:) imports bytes")
    var handled = ""
    try await report.file(contentType: .pdf) { handled = $0.lastPathComponent }
    check(handled.hasPrefix("report-") && handled != "report-qua.pdf", "file(contentType:fileHandler:) runs the handler on the exported file")
    do { _ = try await "x".exported(as: .pdf); check(false, "export of .pdf throws") } catch {
        check((error as? TransferableError) == .noConformingContentTypesForExport(type: .pdf), "guard: export with no match throws noConformingContentTypesForExport")
        check("\(error)" == "[CoreTransferable] No content types conforming to com.adobe.pdf found.", "export failure description")
        check(error._code == 0, "export failure has code 0")
    }
    do { _ = try await String(importing: Data(), contentType: .pdf); check(false, "import of .pdf throws") } catch {
        check((error as? TransferableError) == .importFailed, "import with no match throws importFailed")
        check("\(error)" == "[CoreTransferble] Importing the item failed for an unknown reason.", "import failure description, misspelled as on macOS")
        check(error._code == 3, "import failure has code 3")
    }
    let resolved = decompose(Note.transferRepresentation)
    check(resolved.map(\.contentType) == [.json, .utf8PlainText, .utf8PlainText], "decomposition lists the representations in order, the proxy's after")
    check(resolved[1].suggestedFileName == "note" && resolved[0].suggestedFileName == nil, "decomposition carries the static suggested name")
    check(resolved[1].exportingCondition != nil && resolved[0].exportingCondition == nil, "decomposition carries the exporting condition")
    check(resolved[0].representationType == Data.self, "a data representation's currency is Data")
    check(resolved.map(\.visibility).allSatisfy { $0 == .all }, "visibility defaults to all")
    let ownProcess = decompose(Secret.transferRepresentation)
    check(ownProcess.map(\.visibility) == [.all, .ownProcess], "visibility modifier reaches the resolved representation")
    let fileResolved = decompose(Report.transferRepresentation)
    check(fileResolved.count == 1 && fileResolved[0].representationType == SentTransferredFile.self && fileResolved[0].shouldAttemptToOpenInPlace == false, "a file representation's currency is SentTransferredFile")

#if canImport(ObjectiveC)
    // item providers
    let provider = NSItemProvider()
    provider.register(Note(title: "P", body: "Q"))
    check(provider.hasItemConforming(toTypeIdentifier: UTType.json.identifier), "register adds the json representation")
    check(provider.hasItemConforming(toTypeIdentifier: UTType.utf8PlainText.identifier), "register adds the plain text representation")
    let loaded: Result<Note, Error> = try await arrival { done in _ = provider.loadTransferable(type: Note.self) { done($0) } }
    check((try? loaded.get()) == Note(title: "P", body: "Q"), "loadTransferable returns the registered item")
    let taken = Counter()
    let lazy = NSItemProvider()
    lazy.register({ () -> Note in taken.count += 1; return Note(title: "L", body: "") }())
    check(taken.count == 1, "register takes the item at once")
    check(lazy.registeredTypeIdentifiers == [UTType.json.identifier, UTType.utf8PlainText.identifier], "an entry whose condition fails is not registered")

    let runs = Counter()
    let tallied = NSItemProvider()
    tallied.register(Tally(runs: runs))
    check(runs.count == 0, "guard: register does not run the exporter")
    let talliedData: Data? = try await arrival { done in _ = tallied.loadDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier) { data, _ in done(data) } }
    check(talliedData == Data("t".utf8) && runs.count == 1, "guard: loading runs the exporter")

    let text = NSItemProvider()
    text.register("x")
    let refused: Result<Failing, Error> = try await arrival { done in _ = text.loadTransferable(type: Failing.self) { done($0) } }
    if case .failure(let error) = refused {
        check((error as? TransferableError) == .importFailed, "a provider load reports an importer's error as importFailed")
    } else {
        check(false, "guard: a provider load with a failing importer fails")
    }

    // Visibility itself has no public getter; every registration is offered in this process and loads.
    let mixed = NSItemProvider()
    mixed.register(Mixed())
    let offered = [UTType.json.identifier, UTType.utf8PlainText.identifier, UTType.png.identifier]
    check(mixed.registeredTypeIdentifiers == offered, "guard: entries of every visibility are offered")
    for type in offered {
        let data: Data? = try await arrival { done in _ = mixed.loadDataRepresentation(forTypeIdentifier: type) { data, _ in done(data) } }
        check(data != nil, "guard: \(type) loads")
    }

    let sent = FileManager.default.temporaryDirectory.appendingPathComponent("ct-wrapped-\(UUID().uuidString).txt")
    try Data("w".utf8).write(to: sent)
    defer { try? FileManager.default.removeItem(at: sent) }
    for allow in [false, true] {
        let copying = NSItemProvider()
        copying.register(Wrapped(source: sent, allow: allow))
        let copied: Result<Wrapped, Error> = try await arrival { done in _ = copying.loadTransferable(type: Wrapped.self) { done($0) } }
        let copy = try? copied.get()
        check(copy?.isOriginal == false && copy?.source.path != sent.path, "guard: a normal file entry loads as a copy (allow original \(allow))")
        check(copy.map { FileManager.default.fileExists(atPath: $0.source.path) } == true, "a received file is there after the completion")
        try await Task.sleep(nanoseconds: 2_000_000_000)
        check(copy.map { !FileManager.default.fileExists(atPath: $0.source.path) } == true, "guard: a received file is gone two seconds later")
        let opening = NSItemProvider()
        opening.register(WrappedInPlace(source: sent, allow: allow))
        let opened: Result<WrappedInPlace, Error> = try await arrival { done in _ = opening.loadTransferable(type: WrappedInPlace.self) { done($0) } }
        let original = try? opened.get()
        check(original?.isOriginal == true && original?.source.path == sent.path, "guard: an open-in-place entry loads the original (allow original \(allow))")
    }
    let reportProvider = NSItemProvider()
    reportProvider.register(Report(text: "viaProvider"))
    let loadedReport: Result<Report, Error> = try await arrival { done in _ = reportProvider.loadTransferable(type: Report.self) { done($0) } }
    check((try? loadedReport.get()) == Report(text: "viaProvider"), "a file representation loads through the provider")
    let eager = NSItemProvider()
    await eager.registerTransferable(Note(title: "E", body: "F"))
    check(eager.hasItemConforming(toTypeIdentifier: UTType.json.identifier), "registerTransferable adds the json representation")
    let loadedEager: Result<Note, Error> = try await arrival { done in _ = eager.loadTransferable(type: Note.self) { done($0) } }
    check((try? loadedEager.get()) == Note(title: "E", body: "F"), "registerTransferable's items load back")
#endif
}

do {
    try await run()
} catch {
    check(false, "unexpected error \(error)")
}
print("SWIFTOVL-CORETRANSFERABLE-4C7A", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
