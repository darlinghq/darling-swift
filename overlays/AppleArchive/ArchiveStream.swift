// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol ArchiveStreamProtocol {
    func writeHeader(_ header: ArchiveHeader) throws
    func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws
    func readHeader() throws -> ArchiveHeader?
    func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws
    func cancel()
    func close() throws
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class ArchiveStream: _AAOptionalObjectWrapperWithFilter<_AAArchiveStreamTraits>, ArchiveStreamProtocol {
    /// The byte stream this one decodes from or encodes to; it must stay open while this one is.
    var source: ArchiveByteStream?
    /// The archive stream a convert stream writes to.
    var sourceArchive: ArchiveStream?
    var customInstance: (any ArchiveStreamProtocol)?

    override public init(object aaObject: OpaquePointer?, owned aaObjectOwned: Bool, messageProc filter: ArchiveHeader._EntryFilterWrapper? = nil) {
        super.init(object: aaObject, owned: aaObjectOwned, messageProc: filter)
    }

    convenience init(_ handle: OpaquePointer, source: ArchiveByteStream? = nil, filter: ArchiveHeader._EntryFilterWrapper? = nil) {
        self.init(object: handle, owned: true, messageProc: filter)
        self.source = source
    }

    /// Closes the C stream before the streams it uses are released.
    deinit {
        if aaObjectOwned, let handle = aaObject {
            _ = AAArchiveStreamClose(handle)
            aaObject = nil
        }
    }

    func requireHandle() throws -> OpaquePointer {
        if let source, source.openHandle == nil { throw ArchiveError.invalidValue }
        if let sourceArchive, sourceArchive.aaObject == nil { throw ArchiveError.invalidValue }
        guard let handle = aaObject else { throw ArchiveError.invalidValue }
        return handle
    }

    public func readHeader() throws -> ArchiveHeader? {
        let stream = try requireHandle()
        var header: OpaquePointer?
        let result = AAArchiveStreamReadHeader(stream, &header)
        if result == 0 { return nil }
        guard result > 0, let header else { throw ArchiveError.ioError }
        return ArchiveHeader(object: header, owned: true)
    }

    public func readBlob(key: ArchiveHeader.FieldKey, into buffer: UnsafeMutableRawBufferPointer) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamReadBlob(stream, key.cKey, buffer.baseAddress, buffer.count) == 0 else {
            throw ArchiveError.ioError
        }
    }

    public func writeHeader(_ header: ArchiveHeader) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamWriteHeader(stream, header.aaObject) == 0 else { throw ArchiveError.ioError }
    }

    public func writeBlob(key: ArchiveHeader.FieldKey, from buffer: UnsafeRawBufferPointer) throws {
        let stream = try requireHandle()
        guard AAArchiveStreamWriteBlob(stream, key.cKey, buffer.baseAddress, buffer.count) == 0 else {
            throw ArchiveError.ioError
        }
    }

    public func cancel() {
        if let aaObject {
            AAArchiveStreamCancel(aaObject)
        }
        customInstance?.cancel()
    }

    public func close() throws {
        guard let handle = aaObject else { return }
        aaObject = nil
        let status = aaObjectOwned ? AAArchiveStreamClose(handle) : 0
        source = nil
        sourceArchive = nil
        filter = nil
        customInstance = nil
        guard status == 0 else { throw ArchiveError.ioError }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveStream {
    public static func decodeStream(
        readingFrom stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard let input = stream.openHandle, let threads = CInt(exactly: threadCount) else { return nil }
        let callback = filter.map(ArchiveHeader._EntryFilterWrapper.init)
        guard let result = AADecodeArchiveInputStreamOpen(
            input, callback?.pointer, callback == nil ? nil : ArchiveHeader._EntryFilterWrapper.invoke, flags.rawValue, threads
        ) else { return nil }
        return ArchiveStream(result, source: stream, filter: callback)
    }

    public static func extractStream(
        extractingTo directory: FilePath,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveStream? {
        guard let threads = CInt(exactly: threadCount) else { return nil }
        let callback = filter.map(ArchiveHeader._EntryFilterWrapper.init)
        return directory.withPlatformString { path in
            AAExtractArchiveOutputStreamOpen(
                path, callback?.pointer, callback == nil ? nil : ArchiveHeader._EntryFilterWrapper.invoke, flags.rawValue, threads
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
        let callback = filter.map(ArchiveHeader._EntryFilterWrapper.init)
        return try withExtendedLifetime((input, output, callback)) {
            let count = AAArchiveStreamProcess(
                inputHandle, outputHandle, callback?.pointer, callback == nil ? nil : ArchiveHeader._EntryFilterWrapper.invoke,
                flags.rawValue, threads
            )
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    /// Runs `body` with `stream`, then closes it: an error of `body` wins over one of the close.
    private static func scoped<E>(_ stream: ArchiveStream?, _ body: (ArchiveStream) throws -> E) throws -> E {
        guard let stream else { throw ArchiveError.ioError }
        let result: E
        do {
            result = try body(stream)
        } catch {
            try? stream.close()
            throw error
        }
        try stream.close()
        return result
    }

    public static func withEncodeStream<E>(
        writingTo stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveStream) throws -> E
    ) throws -> E {
        try scoped(encodeStream(writingTo: stream, selectUsing: filter, flags: flags, threadCount: threadCount), body)
    }

    public static func withDecodeStream<E>(
        readingFrom stream: ArchiveByteStream,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveStream) throws -> E
    ) throws -> E {
        try scoped(decodeStream(readingFrom: stream, selectUsing: filter, flags: flags, threadCount: threadCount), body)
    }

    public static func withExtractStream<E>(
        extractingTo directory: FilePath,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveStream) throws -> E
    ) throws -> E {
        try scoped(extractStream(extractingTo: directory, selectUsing: filter, flags: flags, threadCount: threadCount), body)
    }

    public static func withConvertStream<E>(
        writingTo stream: ArchiveStream,
        insertKeySet: ArchiveHeader.FieldKeySet,
        removeKeySet: ArchiveHeader.FieldKeySet,
        selectUsing filter: ArchiveHeader.EntryFilter? = nil,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveStream) throws -> E
    ) throws -> E {
        try scoped(convertStream(writingTo: stream, insertKeySet: insertKeySet, removeKeySet: removeKeySet,
                                 selectUsing: filter, flags: flags, threadCount: threadCount), body)
    }

    public static func withStream<C, E>(
        wrapping instance: C,
        _ body: (ArchiveStream) throws -> E
    ) throws -> E where C: AnyObject, C: ArchiveStreamProtocol {
        try scoped(customStream(instance: instance), body)
    }
}
