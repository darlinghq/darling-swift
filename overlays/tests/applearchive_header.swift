// ArchiveHeader fields, field key sets, extended attribute blobs, the value types, and the streams that Darling's C
// library lacks (encode, convert, custom, shared buffer pipe), under Darling. Marker: SWIFTOVL-APPLEARCHIVE-9e52.
import AppleArchive
import Foundation
import System

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

typealias Header = ArchiveHeader
let typ = Header.FieldKey("TYP"), pat = Header.FieldKey("PAT"), dat = Header.FieldKey("DAT"), mtm = Header.FieldKey("MTM")

do {
    // value types
    check(ArchiveHash.sha256.size == 32 && ArchiveHash.maxSize == 64 && ArchiveHash.crc32.size == 4, "hash sizes")
    check(ArchiveFlags.verbosity(level: 2).rawValue == 2 << 62 && ArchiveFlags.verbosity(level: 9).rawValue == 3 << 62, "verbosity flags")
    check(ArchiveCompression(algo: .lzfse) == .lzfse && ArchiveCompression(algo: .lz4) == .lz4, "compression from Algorithm")
    check(Header.EntryType.regularFile.rawValue == 0x46 && Header.FieldType.blob.rawValue == 5, "entry and field type values")
    check(Header.EntryMessage.processExclude.rawValue == 50 && Header.EntryMessageStatus.skip.rawValue == 1, "message values")
    // Mac probe X120: descriptions are the case names, unknown values (and processExclude) are "???", zlib is 0x505
    check(String(describing: Header.EntryType.regularFile) == "regularFile" && String(describing: Header.FieldType.timespec) == "timespec"
          && String(describing: Header.EntryMessage.extractXAT) == "extractXAT" && String(describing: ArchiveCompression.lzbitmap) == "lzbitmap"
          && String(describing: ArchiveHash.sha384) == "sha384" && String(describing: ArchiveEncryptionContext.Profile.hkdf_sha256_aesctr_hmac__scrypt__none) == "hkdf_sha256_aesctr_hmac__scrypt__none"
          && String(describing: ArchiveEncryptionContext.EncryptionMode.ecdhe_p256) == "ecdhe_p256", "descriptions are case names")
    check(Header.EntryMessage.processExclude.description == "???" && Header.EntryType(rawValue: 0x7777).description == "???"
          && ArchiveCompression(rawValue: 0x7777).description == "???" && ArchiveHash(rawValue: 0x7777).description == "???"
          && Header.FieldType(rawValue: 0x7777).description == "???" && ArchiveEncryptionContext.ChecksumMode(rawValue: 0x7777).description == "???", "unknown values describe as ???")
    check(ArchiveCompression.zlib.rawValue == 0x505, "zlib is 0x505")
    check(Header.FieldKeySet.defaultForArchive.description == "CLC,HLC,GID,UID,MOD,FLG,LNK,BTM,CTM,MTM,TYP,DAT,PAT,DEV", "defaultForArchive")
    check(Header.FieldKeySet.defaultForManifest.description == "SH1,CLC,HLC,GID,UID,MOD,FLG,LNK,BTM,CTM,MTM,TYP,CKS,PAT,DEV,SIZ,DUZ", "defaultForManifest")
    let context = ArchiveEncryptionContext(profile: .hkdf_sha256_aesctr_hmac__symmetric__none, compressionAlgorithm: .lzfse)
    check(context.checksumMode.rawValue == 2 && context.paddingSize == 1, "context defaults: sha256 checksum, padding 1")
    var bodyRan = false
    do {
        try ArchiveByteStream.withFileStream(path: FilePath("/nonexistent-applearchive-dir/x"), mode: .writeOnly, options: [.create], permissions: FilePermissions(rawValue: 0o600)) { _ in bodyRan = true }
        check(false, "withFileStream of an unopenable path throws")
    } catch {
        check((error as? ArchiveError) == .ioError && !bodyRan, "a failed withFileStream open throws ioError without running the body")
    }
    check(Header.FieldKey("TYP") == typ && Header.FieldKey("TYP").description == "TYP" && typ != pat, "field keys")

    // header fields: append, read back, replace, remove, copy
    let header = Header()
    header.append(.uint(key: typ, value: UInt64(Header.EntryType.regularFile.rawValue)))
    header.append(.string(key: pat, value: "dir/file.txt"))
    header.append(.timespec(key: mtm, value: timespec(tv_sec: 1_700_000_000, tv_nsec: 5)))
    header.append(.hash(key: Header.FieldKey("SH2"), hashFunction: .sha256, value: ContiguousArray(repeating: 7, count: 32)))
    header.append(.blob(key: dat, size: 70_000))
    header.append(.flag(key: Header.FieldKey("FLG")))
    check(header.count == 6 && header.fieldKey.map(\.description) == ["TYP", "PAT", "MTM", "SH2", "DAT", "FLG"], "six fields in order")
    check(header.fieldType.map(\.rawValue) == [1, 2, 4, 3, 5, 0], "field types")
    check(header.entryType == .regularFile && header.entryPath == FilePath("dir/file.txt"), "entry type and path")
    if case .timespec(_, let t)? = header.field(forKey: mtm) { check(t.tv_sec == 1_700_000_000 && t.tv_nsec == 5, "timespec round trip") } else { check(false, "timespec field") }
    if case .blob(_, let size, let offset)? = header.field(forKey: dat) { check(size == 70_000 && offset == 0, "blob size") } else { check(false, "blob field") }
    if case .hash(_, let function, let value)? = Optional(header[3]) { check(function == .sha256 && value.count == 32, "hash field") } else { check(false, "hash field") }
    header[1] = .string(key: pat, value: "renamed")
    check(header.entryPath == FilePath("renamed"), "subscript set")
    check(header.remove(at: 5).key.description == "FLG" && header.count == 5, "remove(at:)")
    let copy = Header(copying: header)
    header.removeAll()
    check(header.isEmpty && copy.count == 5, "removeAll leaves the copy")
    let decoded = copy.withAAEncodedData { Header(withAAEncodedData: $0) }
    check(decoded?.count == 5 && decoded?.entryPath == FilePath("renamed"), "encoded data round trip")
    check(copy.withAAEncodedData { $0.count } > 6 && copy.withAAEncodedData { Array($0.prefix(4)) } == Array("AA01".utf8), "AA01 record")

    // field key sets
    let keys = Header.FieldKeySet("TYP,PAT")!
    keys.insert(dat)
    check(keys.description == "TYP,PAT,DAT" && keys.contains(dat) && keys.count == 3, "key set insert")
    let other = Header.FieldKeySet("PAT,MTM")!
    check(keys.union(other).description == "TYP,PAT,DAT,MTM" && keys.intersection(other).description == "PAT", "key set union and intersection")
    check(keys.symmetricDifference(other).description == "TYP,DAT,MTM" && keys.remove(typ) == typ && keys == Header.FieldKeySet("PAT,DAT")!, "key set difference and remove")
    check(Header.FieldKeySet.defaultForManifest.contains(pat) && Header.FieldKeySet("TY") == nil, "default manifest set; short key rejected")

    // extended attribute blob
    let xat = Header.EntryXATBlob()
    xat.append(.init(key: "user.a", data: ContiguousArray([1, 2, 3])))
    xat.append(.init(key: "user.b", data: []))
    let xatCopy = xat.withAAEncodedData { Header.EntryXATBlob(withAAEncodedData: $0) }
    check(xatCopy?.count == 2 && xatCopy?[0] == xat[0] && xatCopy?[1].description.hasPrefix("user.b") == true, "xat encode round trip")
    check(xat.withAAEncodedData { $0.count } == (4 + 7 + 3) + (4 + 7), "xat record sizes")

    // a header from a regular file: macOS's field set and order, narrowest widths, no DAT/SIZ/BTM
    let probeDir = NSTemporaryDirectory() + "applearchive-hdr-\(getpid())"
    try FileManager.default.createDirectory(atPath: probeDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(atPath: probeDir) }
    try Data("abc".utf8).write(to: URL(fileURLWithPath: probeDir + "/a"))
    let fromPath = Header(keySet: .defaultForArchive, directory: FilePath(probeDir), path: FilePath("a"), flags: [])
    check(fromPath?.fieldKey.map(\.description) == ["TYP", "PAT", "UID", "GID", "MOD", "FLG", "CTM", "MTM"], "header from a file: \(String(describing: fromPath?.fieldKey.map(\.description)))")
    let widths = Header()
    widths.append(.uint(key: Header.FieldKey("UID"), value: 501)); widths.append(.uint(key: Header.FieldKey("GID"), value: 20)); widths.append(.uint(key: Header.FieldKey("MOD"), value: 384))
    check(widths.withAAEncodedData { Array($0) } == Array("AA01".utf8) + [0x17, 0] + Array("UID2".utf8) + [0xf5, 1] + Array("GID1".utf8) + [20] + Array("MOD2".utf8) + [0x80, 1], "narrowest uint widths")

    // encode, then decode
    let dir = NSTemporaryDirectory() + "applearchive-header-\(getpid())"
    try FileManager.default.createDirectory(atPath: dir + "/sub", withIntermediateDirectories: true)
    let payload = Data((0..<100_000).map { UInt8(truncatingIfNeeded: $0 / 7) })
    try payload.write(to: URL(fileURLWithPath: dir + "/sub/file.bin"))
    try Data("small".utf8).write(to: URL(fileURLWithPath: dir + "/top.txt"))
    defer { try? FileManager.default.removeItem(atPath: dir) }

    var archive: Data?
    try ArchiveByteStream.withTemporaryFileStream { file in
        try ArchiveStream.withEncodeStream(writingTo: file) { encoder in
            try encoder.writeDirectoryContents(archiveFrom: FilePath(dir), keySet: Header.FieldKeySet("TYP,PAT,MOD,DAT,MTM")!)
        }
        _ = try file.seek(toOffset: 0, relativeTo: .start)
        var all = Data()
        var buffer = [UInt8](repeating: 0, count: 8192)
        while true {
            let n = try buffer.withUnsafeMutableBytes { try file.read(into: $0) }
            if n == 0 { break }
            all.append(contentsOf: buffer[0..<n])
        }
        archive = all
    }
    check(archive != nil && archive!.starts(with: Array("AA01".utf8)), "encoded archive starts with an AA01 record")

    final class MemoryStream: ArchiveByteStreamProtocol {
        var data: Data
        var position = 0
        var closed = false
        init(_ data: Data) { self.data = data }
        func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
            let n = min(buffer.count, data.count - position)
            data.copyBytes(to: buffer.bindMemory(to: UInt8.self), from: position..<position + n)
            position += n
            return n
        }
        func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
        func write(from buffer: UnsafeRawBufferPointer) throws -> Int { throw ArchiveError.invalidValue }
        func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
        func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { throw ArchiveError.invalidValue }
        func cancel() {}
        func close() throws { closed = true }
    }

    func listing(_ bytes: Data, removing: Header.FieldKeySet? = nil) throws -> [(String, Int, Data)] {
        let memory = MemoryStream(bytes)
        guard let source = ArchiveByteStream.customStream(instance: memory) else { check(false, "custom stream"); return [] }
        var entries: [(String, Int, Data)] = []
        try ArchiveStream.withDecodeStream(readingFrom: source) { decoder in
            while let entry = try decoder.readHeader() {
                var content = Data()
                if case .blob(_, let size, _)? = entry.field(forKey: dat), size > 0 {
                    var blob = [UInt8](repeating: 0, count: Int(size))
                    try blob.withUnsafeMutableBytes { try decoder.readBlob(key: dat, into: $0) }
                    content = Data(blob)
                }
                entries.append((entry.entryPath?.string ?? "", entry.count, content))
            }
        }
        // AADecodeArchiveInputStreamOpen: the decoder is closed before its input, which stays open.
        check(!memory.closed, "closing a decode stream leaves its source open")
        try source.close()
        check(memory.closed, "closing a custom stream closes its instance")
        return entries
    }

    let entries = try listing(archive ?? Data())
    check(entries.map(\.0) == ["", "sub", "sub/file.bin", "top.txt"], "archived paths (root first, directories before their entries, byte order): \(entries.map(\.0))")
    check(entries.first { $0.0 == "sub/file.bin" }?.2 == payload && entries.first { $0.0 == "top.txt" }?.2 == Data("small".utf8), "file contents round trip")
    check(entries.first { $0.0 == "sub" }?.1 == 4, "a directory has TYP PAT MOD MTM")

    // convert: drop the DAT and MTM fields
    var converted: Data?
    try ArchiveByteStream.withTemporaryFileStream { file in
        try ArchiveStream.withEncodeStream(writingTo: file) { encoder in
            try ArchiveStream.withConvertStream(writingTo: encoder, insertKeySet: Header.FieldKeySet(), removeKeySet: Header.FieldKeySet("DAT,MTM")!) { convert in
                let source = ArchiveByteStream.customStream(instance: MemoryStream(archive ?? Data()))!
                try ArchiveStream.withDecodeStream(readingFrom: source) { decoder in
                    _ = try ArchiveStream.process(readingFrom: decoder, writingTo: convert)
                }
                try? source.close()
            }
        }
        _ = try file.seek(toOffset: 0, relativeTo: .start)
        var all = Data()
        var buffer = [UInt8](repeating: 0, count: 8192)
        while true {
            let n = try buffer.withUnsafeMutableBytes { try file.read(into: $0) }
            if n == 0 { break }
            all.append(contentsOf: buffer[0..<n])
        }
        converted = all
    }
    let stripped = try listing(converted ?? Data())
    check(stripped.map(\.0) == ["", "sub", "sub/file.bin", "top.txt"] && stripped.allSatisfy { $0.1 == 3 && $0.2.isEmpty }, "convert removes fields and their blobs")
    check(ArchiveStream.convertStream(writingTo: ArchiveStream.encodeStream(writingTo: ArchiveByteStream.temporaryFileStream()!)!,
                                      insertKeySet: Header.FieldKeySet("SH2")!, removeKeySet: Header.FieldKeySet()) == nil, "inserting fields is not supported")

    // processing from a custom archive stream: the C process loop hands the previous header back each entry
    final class TwoEntries: ArchiveStreamProtocol {
        var next = 0
        func readHeader() throws -> ArchiveHeader? {
            guard next < 3 else { return nil }
            next += 1
            let h = ArchiveHeader()
            h.append(.uint(key: typ, value: 68)); h.append(.string(key: pat, value: "e\(next)"))
            return h
        }
        func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws {}
        func writeHeader(_ header: ArchiveHeader) throws { throw ArchiveError.invalidValue }
        func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws { throw ArchiveError.invalidValue }
        func cancel() {}
        func close() throws {}
    }
    try ArchiveByteStream.withTemporaryFileStream { file in
        try ArchiveStream.withEncodeStream(writingTo: file) { encoder in
            try ArchiveStream.withStream(wrapping: TwoEntries()) { source in
                check(try ArchiveStream.process(readingFrom: source, writingTo: encoder) == 3, "process from a custom stream handles every entry")
            }
        }
    }
    check(Header.FieldKeySet("ty1") == nil && Header.FieldKeySet("T-1") == nil, "field keys are A-Z and 0-9")

    // custom streams close their instance exactly once and release it
    final class Lifecycle {
        var closes = 0
        var releases = 0
    }
    final class Counted: ArchiveByteStreamProtocol, ArchiveStreamProtocol {
        let log: Lifecycle
        let failsToClose: Bool
        init(_ log: Lifecycle, failsToClose: Bool) { self.log = log; self.failsToClose = failsToClose }
        deinit { log.releases += 1 }
        func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int { 0 }
        func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { 0 }
        func write(from buffer: UnsafeRawBufferPointer) throws -> Int { buffer.count }
        func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { buffer.count }
        func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { 0 }
        func writeHeader(_ header: ArchiveHeader) throws {}
        func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws {}
        func readHeader() throws -> ArchiveHeader? { nil }
        func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws {}
        func cancel() {}
        func close() throws {
            log.closes += 1
            if failsToClose { throw ArchiveError.invalidValue }
        }
    }

    func throwsError(_ expected: ArchiveError, _ body: () throws -> Void) -> Bool {
        do { try body() } catch { return (error as? ArchiveError) == expected }
        return false
    }

    func closeCases<Stream: AnyObject>(
        _ kind: String, make: (Counted) -> Stream?, close: (Stream) throws -> Void, use: (Stream) throws -> Void,
        scoped: (Counted) throws -> Void
    ) throws {
        for fails in [false, true] {
            let name = fails ? "\(kind), throwing close" : kind

            let explicit = Lifecycle()
            do {
                let stream = make(Counted(explicit, failsToClose: fails))!
                check(explicit.closes == 0 && explicit.releases == 0, "\(name): the open stream keeps its instance")
                if fails {
                    check(throwsError(.ioError) { try close(stream) }, "\(name): close throws ioError")
                } else {
                    try close(stream)
                }
                check(explicit.closes == 1 && explicit.releases == 1, "\(name): close closes and releases the instance")
                try close(stream)
                check(throwsError(.invalidValue) { try use(stream) }, "\(name): a closed stream rejects operations")
            }
            check(explicit.closes == 1 && explicit.releases == 1, "\(name): closing twice then releasing closes once")

            let dropped = Lifecycle()
            do {
                let stream = make(Counted(dropped, failsToClose: fails))!
                withExtendedLifetime(stream) { check(dropped.closes == 0, "\(name): not closed while referenced") }
            }
            check(dropped.closes == 1 && dropped.releases == 1, "\(name): releasing without close closes once")

            let wrapped = Lifecycle()
            let threw = throwsError(.ioError) { try scoped(Counted(wrapped, failsToClose: fails)) }
            check(threw == fails && wrapped.closes == 1 && wrapped.releases == 1, "\(name): withStream closes once")
        }
    }

    try closeCases("byte stream", make: { ArchiveByteStream.customStream(instance: $0) }, close: { try $0.close() },
                   use: { _ = try $0.read(into: UnsafeMutableRawBufferPointer(start: nil, count: 0)) },
                   scoped: { try ArchiveByteStream.withStream(wrapping: $0) { _ in } })
    try closeCases("archive stream", make: { ArchiveStream.customStream(instance: $0) }, close: { try $0.close() },
                   use: { _ = try $0.readHeader() },
                   scoped: { try ArchiveStream.withStream(wrapping: $0) { _ in } })

    // shared buffer pipe: a writer thread feeds a reader through a buffer smaller than the data
    let (output, input) = ArchiveByteStream.sharedBufferPipe(capacity: 64)!
    let writer = Thread {
        var chunk = [UInt8](repeating: 0x5a, count: 1000)
        for i in 0..<10 {
            chunk[0] = UInt8(i)
            var done = 0
            while done < chunk.count { done += (try? chunk.withUnsafeBytes { try output.write(from: UnsafeRawBufferPointer(rebasing: $0[done...])) }) ?? chunk.count }
        }
        try? output.close()
    }
    writer!.start()
    var received = 0
    var buffer = [UInt8](repeating: 0, count: 100)
    while true {
        let n = try buffer.withUnsafeMutableBytes { try input.read(into: $0) }
        if n == 0 { break }
        received += n
    }
    check(received == 10_000, "shared buffer pipe delivers every byte, then ends: \(received)")
    try input.close()
} catch {
    check(false, "no error expected: \(error)")
}
print("SWIFTOVL-APPLEARCHIVE-9e52", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
