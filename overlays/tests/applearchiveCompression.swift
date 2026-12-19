// Copyright (C) 2026 Lubos Dolezel
//
// Compression streams of AppleArchive: data written through compressionStream(using:writingTo:...) reads back
// through decompressionStream, compressionStream(appendingTo:) resumes the stream, withFileStream closes its
// stream, and the field key set parses and prints its keys.
import AppleArchive
import Foundation
import System

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

let path = NSTemporaryDirectory() + "applearchive-compression-\(getpid()).aar"
var expected = Data()
func chunk(_ seed: Int, _ count: Int) -> Data { Data((0..<count).map { UInt8(truncatingIfNeeded: ($0 / 5 + seed) & 7) }) }

func writeAll(_ stream: ArchiveByteStream, _ data: Data) throws {
    try data.withUnsafeBytes { raw in
        var done = 0
        while done < raw.count { done += try stream.write(from: UnsafeRawBufferPointer(rebasing: raw[done...])) }
    }
}

func readAll() throws -> Data {
    guard let file = ArchiveByteStream.fileStream(path: FilePath(path), mode: .readOnly, options: [], permissions: FilePermissions(rawValue: 0o600)),
          let stream = ArchiveByteStream.decompressionStream(readingFrom: file) else { return Data() }
    defer { try? stream.close(); try? file.close() }
    var out = Data()
    var buffer = [UInt8](repeating: 0, count: 5000)
    while true {
        let n = try buffer.withUnsafeMutableBytes { try stream.read(into: $0) }
        if n == 0 { break }
        out.append(contentsOf: buffer[0..<n])
    }
    return out
}

do {
    check(ArchiveCompression.lzfse != ArchiveCompression.none && ArchiveCompression.lzfse.rawValue == 0x801, "lzfse algorithm value")
    guard let file = ArchiveByteStream.fileStream(path: FilePath(path), mode: .readWrite, options: [.create, .truncate], permissions: FilePermissions(rawValue: 0o600)),
          let stream = ArchiveByteStream.compressionStream(using: .lzfse, writingTo: file, blockSize: 4096) else {
        print("FAIL: cannot open the compression stream"); exit(1)
    }
    let first = chunk(1, 10000)
    try writeAll(stream, first); expected += first
    try stream.close(); try file.close()
    check(try readAll() == expected, "written data reads back")

    guard let again = ArchiveByteStream.fileStream(path: FilePath(path), mode: .readWrite, options: [], permissions: FilePermissions(rawValue: 0o600)),
          let resumed = ArchiveByteStream.compressionStream(appendingTo: again) else {
        print("FAIL: cannot resume the compression stream"); exit(1)
    }
    let second = chunk(3, 9000)
    try writeAll(resumed, second); expected += second
    try resumed.close(); try again.close()
    check(try readAll() == expected, "data written after resuming reads back after the first")

    check(ArchiveByteStream.compressionStream(using: .zlib, writingTo: ArchiveByteStream.fileStream(path: FilePath(path), mode: .readOnly, options: [], permissions: FilePermissions(rawValue: 0o600))!) == nil, "an unsupported algorithm gives no stream")

    let fd = try FileDescriptor.open(FilePath(path), .readOnly)
    var inside = false
    try ArchiveByteStream.withFileStream(fd: fd, automaticClose: true) { _ in inside = true }
    check(inside, "withFileStream runs its body")
    try FileManager.default.removeItem(atPath: path)

    let keys = ArchiveHeader.FieldKeySet("TYP,PAT,DAT")
    check(keys?.description == "TYP,PAT,DAT", "key set round trip")
    check(ArchiveHeader.FieldKeySet("TYPE") == nil, "a field key has three letters")
    check(ArchiveHeader.FieldKeySet.defaultForArchive.description.hasPrefix("TYP,PAT"), "default key set")
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: applearchiveCompression") }
exit(failures == 0 ? 0 : 1)
