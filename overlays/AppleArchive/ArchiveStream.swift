// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, *)
public class ArchiveHeader {
    let handle: AAHeader

    init(_ handle: AAHeader) {
        self.handle = handle
    }

    deinit {
        AAHeaderDestroy(handle)
    }

    public func withAAEncodedData<Result>(_ body: (UnsafeBufferPointer<UInt8>) throws -> Result) rethrows -> Result {
        try body(UnsafeBufferPointer(start: AAHeaderGetEncodedData(handle), count: AAHeaderGetEncodedSize(handle)))
    }

    public struct FieldKey: Hashable, CustomStringConvertible {
        public let description: String

        public init(_ key: String) {
            precondition(key.utf8.count == 3 && !key.utf8.contains(0), "Archive field keys are three nonzero bytes")
            description = key
        }

        var cKey: AAFieldKey {
            var value: UInt32 = 0
            for (index, byte) in description.utf8.enumerated() {
                value |= UInt32(byte) << (index * 8)
            }
            return AAFieldKey(ikey: value.littleEndian)
        }
    }

    public struct EntryMessage: Hashable, RawRepresentable, CustomStringConvertible {
        public var rawValue: UInt32
        public static let processExclude = EntryMessage(rawValue: UInt32(AA_ENTRY_MESSAGE_PROCESS_EXCLUDE))

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            self == .processExclude ? "processExclude" : String(rawValue)
        }
    }

    public struct EntryMessageStatus: Hashable, RawRepresentable, CustomStringConvertible {
        public var rawValue: Int32
        public static let ok = EntryMessageStatus(rawValue: 0)
        public static let skip = EntryMessageStatus(rawValue: 1)
        public static let cancel = EntryMessageStatus(rawValue: -1)

        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .ok: return "ok"
            case .skip: return "skip"
            case .cancel: return "cancel"
            default: return String(rawValue)
            }
        }
    }

    public enum EntryFilterData {
        case header(ArchiveHeader)
    }

    public typealias EntryFilter = (EntryMessage, FilePath, EntryFilterData?) -> EntryMessageStatus

    /// An ordered set of the three-letter field keys that an archive entry records (for example "TYP,PAT,DAT").
    public class FieldKeySet: CustomStringConvertible {
        public private(set) var keys: [FieldKey]

        /// Parses a comma-separated list of field keys; nil when an element is not a field key.
        public init?(_ string: String) {
            var keys: [FieldKey] = []
            for element in string.split(separator: ",", omittingEmptySubsequences: true) {
                guard element.utf8.count == 3, !element.utf8.contains(0) else { return nil }
                let key = FieldKey(String(element))
                if !keys.contains(key) { keys.append(key) }
            }
            self.keys = keys
        }

        /// The keys of an entry written by an archive-creating tool by default: type, path, link target, device,
        /// data, owner, group, mode, flags and the modification, birth and change times. (The original's default
        /// set is not documented in terms of keys; this is the usual set for a file tree.)
        public static var defaultForArchive: FieldKeySet {
            FieldKeySet("TYP,PAT,LNK,DEV,DAT,UID,GID,MOD,FLG,MTM,BTM,CTM")!
        }

        public var description: String { keys.map(\.description).joined(separator: ",") }
    }
}

@available(macOS 11.0, *)
private final class EntryFilterContext {
    let filter: ArchiveHeader.EntryFilter

    init(_ filter: @escaping ArchiveHeader.EntryFilter) {
        self.filter = filter
    }

    var pointer: UnsafeMutableRawPointer {
        Unmanaged.passUnretained(self).toOpaque()
    }

    static let invoke: AAEntryMessageProc = { context, message, path, data in
        guard let context, let path else { return ArchiveHeader.EntryMessageStatus.cancel.rawValue }
        let filter = Unmanaged<EntryFilterContext>.fromOpaque(context).takeUnretainedValue().filter
        let message = ArchiveHeader.EntryMessage(rawValue: message)
        var details: ArchiveHeader.EntryFilterData?
        if message == .processExclude, let data {
            let header = OpaquePointer(data)
            guard let copy = AAHeaderCreateWithEncodedData(AAHeaderGetEncodedSize(header), AAHeaderGetEncodedData(header)) else {
                return ArchiveHeader.EntryMessageStatus.cancel.rawValue
            }
            details = .header(ArchiveHeader(copy))
        }
        return filter(message, FilePath(platformString: path), details).rawValue
    }
}

@available(macOS 11.0, *)
public class ArchiveStream {
    private var handle: AAArchiveStream?
    private var source: ArchiveByteStream?
    private var filterContext: EntryFilterContext?

    private init(_ handle: AAArchiveStream, source: ArchiveByteStream? = nil, filter: EntryFilterContext?) {
        self.handle = handle
        self.source = source
        filterContext = filter
    }

    deinit {
        if let handle {
            _ = AAArchiveStreamClose(handle)
        }
    }

    public static func decodeStream(
        readingFrom stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard let input = stream.openHandle, let threads = CInt(exactly: threadCount) else { return nil }
        let callback = filter.map(EntryFilterContext.init)
        guard let result = AADecodeArchiveInputStreamOpen(
            input, callback?.pointer, callback == nil ? nil : EntryFilterContext.invoke, flags.rawValue, threads
        ) else { return nil }
        return ArchiveStream(result, source: stream, filter: callback)
    }

    /// Not implemented: Darling cannot create archives yet, so this returns nil, as when the original cannot open
    /// the stream. Reading (decodeStream), extraction and processing work.
    public static func encodeStream(
        writingTo stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        nil
    }

    /// Not implemented, see encodeStream: always throws.
    public final func writeDirectoryContents(
        archiveFrom directory: FilePath,
        path: FilePath? = nil,
        keySet: ArchiveHeader.FieldKeySet,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) throws {
        throw ArchiveError.invalidValue
    }

    public static func extractStream(
        extractingTo directory: FilePath,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard let threads = CInt(exactly: threadCount) else { return nil }
        let callback = filter.map(EntryFilterContext.init)
        return directory.withPlatformString { path in
            AAExtractArchiveOutputStreamOpen(
                path, callback?.pointer, callback == nil ? nil : EntryFilterContext.invoke, flags.rawValue, threads
            ).map { ArchiveStream($0, filter: callback) }
        }
    }

    public static func process(
        readingFrom input: ArchiveStream,
        writingTo output: ArchiveStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) throws -> Int {
        let inputHandle = try input.requireHandle()
        let outputHandle = try output.requireHandle()
        guard let threads = CInt(exactly: threadCount) else { throw ArchiveError.invalidValue }
        let callback = filter.map(EntryFilterContext.init)
        return try withExtendedLifetime((input, output, callback)) {
            let count = AAArchiveStreamProcess(
                inputHandle, outputHandle, callback?.pointer, callback == nil ? nil : EntryFilterContext.invoke,
                flags.rawValue, threads
            )
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    private func requireHandle() throws -> AAArchiveStream {
        if let source, source.openHandle == nil { throw ArchiveError.invalidValue }
        guard let handle else { throw ArchiveError.invalidValue }
        return handle
    }

    public func readHeader() throws -> ArchiveHeader? {
        let stream = try requireHandle()
        var header: AAHeader?
        let result = AAArchiveStreamReadHeader(stream, &header)
        if result == 0 { return nil }
        guard result > 0, let header else { throw ArchiveError.ioError }
        return ArchiveHeader(header)
    }

    public func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamReadBlob(stream, key.cKey, buffer.baseAddress, buffer.count) == 0 else {
            throw ArchiveError.ioError
        }
    }

    public func writeHeader(_ header: ArchiveHeader) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamWriteHeader(stream, header.handle) == 0 else { throw ArchiveError.ioError }
    }

    public func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamWriteBlob(stream, key.cKey, buffer.baseAddress, buffer.count) == 0 else {
            throw ArchiveError.ioError
        }
    }

    public func cancel() {
        if let handle {
            AAArchiveStreamCancel(handle)
        }
    }

    public func close() throws {
        guard let handle else { return }
        self.handle = nil
        let status = AAArchiveStreamClose(handle)
        source = nil
        filterContext = nil
        guard status == 0 else { throw ArchiveError.ioError }
    }
}
