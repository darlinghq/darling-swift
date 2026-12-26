// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

// Archive creation. Darling's C library only reads archives, so the AA01 record stream is written here: each entry
// is its encoded header followed by the contents of its blob fields, in field order.

/// The blobs a header announced, in order, and how much of the current one is still to be written.
private struct BlobQueue {
    private var blobs: [(key: ArchiveHeader.FieldKey, size: UInt64)] = []
    private var written: UInt64 = 0

    var isComplete: Bool { blobs.isEmpty }

    init() {}

    init(_ header: ArchiveHeader) {
        for field in header {
            if case .blob(let key, let size, _) = field, size > 0 { blobs.append((key, size)) }
        }
    }

    /// Accounts for `count` bytes of the blob `key`; false when it is not the current blob or is too long.
    mutating func consume(_ key: ArchiveHeader.FieldKey, _ count: Int) -> Bool {
        guard let current = blobs.first, current.key == key, UInt64(count) <= current.size - written else { return false }
        written += UInt64(count)
        if written == current.size {
            blobs.removeFirst()
            written = 0
        }
        return true
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private func decide(_ filter: ArchiveHeader.EntryFilter?, _ message: ArchiveHeader.EntryMessage, _ path: FilePath,
                    _ data: ArchiveHeader.EntryFilterData? = nil) throws -> Bool {
    switch filter?(message, path, data) ?? .ok {
    case .cancel: throw ArchiveError.ioError
    case .ok: return true
    default: return false
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private final class EncodeArchiveStream: ArchiveStreamProtocol {
    let output: ArchiveByteStream
    let filter: ArchiveHeader.EntryFilter?
    private var queue = BlobQueue()

    init(output: ArchiveByteStream, filter: ArchiveHeader.EntryFilter?) {
        self.output = output
        self.filter = filter
    }

    private func writeAll(_ buffer: UnsafeRawBufferPointer) throws {
        var done = 0
        while done < buffer.count {
            done += try output.write(from: UnsafeRawBufferPointer(rebasing: buffer[done...]))
        }
    }

    func writeHeader(_ header: ArchiveHeader) throws {
        guard queue.isComplete else { throw ArchiveError.invalidValue }
        _ = try decide(filter, .encodeWriting, header.entryPath ?? FilePath(""))
        try header.withAAEncodedData { try writeAll(UnsafeRawBufferPointer($0)) }
        queue = BlobQueue(header)
    }

    func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws {
        guard queue.consume(key, buffer.count) else { throw ArchiveError.invalidValue }
        try writeAll(buffer)
    }

    func readHeader() throws -> ArchiveHeader? { throw ArchiveError.invalidValue }
    func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws { throw ArchiveError.invalidValue }

    func cancel() {
        output.cancel()
    }

    /// The byte stream stays open: its owner closes it after this stream.
    func close() throws {
        guard queue.isComplete else { throw ArchiveError.ioError }
    }
}

/// Copies entries to another archive stream without the fields of `removeKeys`; `exclude` entries are dropped.
@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private final class ConvertArchiveStream: ArchiveStreamProtocol {
    let output: ArchiveStream
    let removeKeys: ArchiveHeader.FieldKeySet
    let filter: ArchiveHeader.EntryFilter?
    private var queue = BlobQueue()
    private var dropped: Set<ArchiveHeader.FieldKey> = []
    private var excluded = false

    init(output: ArchiveStream, removeKeys: ArchiveHeader.FieldKeySet, filter: ArchiveHeader.EntryFilter?) {
        self.output = output
        self.removeKeys = removeKeys
        self.filter = filter
    }

    func writeHeader(_ header: ArchiveHeader) throws {
        guard queue.isComplete else { throw ArchiveError.invalidValue }
        let path = header.entryPath ?? FilePath("")
        excluded = try !decide(filter, .convertExclude, path, .header(ArchiveHeader(copying: header)))
        queue = BlobQueue(header)
        if excluded { return }
        let kept = ArchiveHeader()
        for field in header where !removeKeys.contains(field.key) { kept.append(field) }
        dropped = Set(header.compactMap { field -> ArchiveHeader.FieldKey? in
            if case .blob = field, removeKeys.contains(field.key) { return field.key }
            return nil
        })
        try output.writeHeader(kept)
    }

    func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws {
        guard queue.consume(key, buffer.count) else { throw ArchiveError.invalidValue }
        if !excluded && !dropped.contains(key) { try output.writeBlob(key: key, from: buffer) }
    }

    func readHeader() throws -> ArchiveHeader? { throw ArchiveError.invalidValue }
    func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws { throw ArchiveError.invalidValue }

    func cancel() {
        output.cancel()
    }

    func close() throws {
        guard queue.isComplete else { throw ArchiveError.ioError }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveStream {
    /// An archive written to `stream`, which stays open and is closed by its owner after this stream.
    public static func encodeStream(
        writingTo stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard stream.openHandle != nil else { return nil }
        let result = customStream(instance: EncodeArchiveStream(output: stream, filter: filter))
        result?.source = stream
        return result
    }

    /// Entries are copied to `stream` without the fields in `removeKeySet`. Inserting fields would need their values
    /// computed from the data (hashes, sizes): a non-empty `insertKeySet` gives nil.
    public static func convertStream(
        writingTo stream: ArchiveStream,
        insertKeySet: ArchiveHeader.FieldKeySet,
        removeKeySet: ArchiveHeader.FieldKeySet,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard insertKeySet.isEmpty, stream.aaObject != nil else { return nil }
        let result = customStream(instance: ConvertArchiveStream(output: stream, removeKeys: removeKeySet, filter: filter))
        result?.sourceArchive = stream
        return result
    }

    /// Writes the entries of the directory tree `directory`/`path` (`directory` itself, as the entry with the empty
    /// path, when `path` is nil; each directory before its entries, names in byte order) with the fields of `keySet`; regular files add their
    /// DAT blob and entries with extended attributes their XAT blob. The filter gets `searchExclude` for each entry
    /// (skip drops it) and `searchPruneDirectory` for each directory (skip does not descend). Paths in the headers
    /// are relative to `directory`.
    public final func writeDirectoryContents(
        archiveFrom directory: FilePath,
        path: FilePath? = nil,
        keySet: ArchiveHeader.FieldKeySet,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) throws {
        func archive(_ entry: FilePath) throws {
            guard try decide(filter, .searchExclude, entry) else { return }
            guard let header = ArchiveHeader(keySet: keySet, directory: directory, path: entry, flags: flags) else {
                throw ArchiveError.ioError
            }
            if keySet.contains(ArchiveHeader.FieldKey("DAT")), header.entryType == .regularFile {
                // The size is read now and the data later: a file that changes in between fails the entry partway.
                var info = stat()
                guard directory.appending(entry.components).withPlatformString({ lstat($0, &info) }) == 0 else { throw ArchiveError.ioError }
                header.append(.blob(key: ArchiveHeader.FieldKey("DAT"), size: UInt64(info.st_size)))
            }
            try writeHeader(header)
            for field in header {
                guard case .blob(let key, let size, _) = field else { continue }
                try writeBlob(of: key, size: size, directory: directory, path: entry)
            }
            if header.entryType == .directory, try decide(filter, .searchPruneDirectory, entry) {
                try children(of: directory.appending(entry.components)).forEach { try archive(entry.appending($0)) }
            }
        }
        if let path {
            try archive(path)
        } else {
            try archive(FilePath(""))
        }
    }

    private func writeBlob(of key: ArchiveHeader.FieldKey, size: UInt64, directory: FilePath, path: FilePath) throws {
        if key.description == "XAT" {
            guard let xat = ArchiveHeader.EntryXATBlob(directory: directory, path: path, flags: []) else { throw ArchiveError.ioError }
            try xat.withAAEncodedData { try writeBlob(key: key, from: UnsafeRawBufferPointer($0)) }
            return
        }
        guard key.description == "DAT" else { throw ArchiveError.invalidValue }
        let file = try FileDescriptor.open(directory.appending(path.components), .readOnly)
        defer { try? file.close() }
        var remaining = size
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        while remaining > 0 {
            let count = try buffer.withUnsafeMutableBytes {
                try file.read(into: UnsafeMutableRawBufferPointer(rebasing: $0[..<Int(min(UInt64($0.count), remaining))]))
            }
            guard count > 0 else { throw ArchiveError.ioError }
            try buffer.withUnsafeBytes { try writeBlob(key: key, from: UnsafeRawBufferPointer(rebasing: $0[..<count])) }
            remaining -= UInt64(count)
        }
    }

    private func children(of directory: FilePath) throws -> [FilePath.Component] {
        guard let dir = directory.withPlatformString({ opendir($0) }) else { throw ArchiveError.ioError }
        defer { closedir(dir) }
        var names: [[UInt8]] = []
        while let entry = readdir(dir) {
            let name = withUnsafeBytes(of: entry.pointee.d_name) { Array($0.prefix { $0 != 0 }) }
            if name != Array(".".utf8) && name != Array("..".utf8) { names.append(name) }
        }
        return names.sorted { $0.lexicographicallyPrecedes($1) }.map {
            FilePath.Component(platformString: $0.map { CChar(bitPattern: $0) } + [0])!
        }
    }
}
