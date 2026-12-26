// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol ArchiveByteStreamProtocol {
    func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int
    func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int
    func write(from buffer: UnsafeRawBufferPointer) throws -> Int
    func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int
    func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64
    func cancel()
    func close() throws
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public class ArchiveByteStream: _AAOptionalObjectWrapper<_AAByteStreamTraits>, ArchiveByteStreamProtocol {
    /// The stream this one reads from or writes to: it must stay open while this one is, and is not closed by it.
    var source: ArchiveByteStream?
    /// The Swift object behind a custom stream (cancel is forwarded to it).
    var customInstance: (any ArchiveByteStreamProtocol)?

    override public init(object aaObject: OpaquePointer?, owned aaObjectOwned: Bool) {
        super.init(object: aaObject, owned: aaObjectOwned)
    }

    convenience init(_ handle: OpaquePointer, source: ArchiveByteStream? = nil) {
        self.init(object: handle, owned: true)
        self.source = source
    }

    /// Closes the C stream before `source` is released: it writes to or reads from the source when it closes.
    deinit {
        if aaObjectOwned, let handle = aaObject {
            _ = AAByteStreamClose(handle)
            aaObject = nil
        }
    }

    var openHandle: OpaquePointer? {
        if let source, source.openHandle == nil { return nil }
        return aaObject
    }

    private func withHandle<Result>(_ body: (OpaquePointer) throws -> Result) throws -> Result {
        guard let handle = openHandle else { throw ArchiveError.invalidValue }
        return try body(handle)
    }

    public func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
        try withHandle { stream in
            let count = AAByteStreamRead(stream, buffer.baseAddress, buffer.count)
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    public func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int {
        try withHandle { stream in
            let count = AAByteStreamPRead(stream, buffer.baseAddress, buffer.count, offset)
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    public func write(from buffer: UnsafeRawBufferPointer) throws -> Int {
        try withHandle { stream in
            let count = AAByteStreamWrite(stream, buffer.baseAddress, buffer.count)
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    public func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int {
        try withHandle { stream in
            let count = AAByteStreamPWrite(stream, buffer.baseAddress, buffer.count, offset)
            guard count >= 0 else { throw ArchiveError.ioError }
            return count
        }
    }

    public func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 {
        try withHandle { stream in
            let position = AAByteStreamSeek(stream, offset, origin.rawValue)
            guard position >= 0 else { throw ArchiveError.ioError }
            return position
        }
    }

    public func cancel() {
        if let aaObject {
            AAByteStreamCancel(aaObject)
        }
        customInstance?.cancel()
    }

    public func close() throws {
        guard let handle = aaObject else { return }
        aaObject = nil
        let result = aaObjectOwned ? AAByteStreamClose(handle) : 0
        source = nil
        customInstance = nil
        guard result == 0 else { throw ArchiveError.ioError }
    }

    /// Copies `input` to `output` until the end of `input`; returns the number of bytes copied.
    public static func process(
        readingFrom input: ArchiveByteStream, writingTo output: ArchiveByteStream
    ) throws -> Int64 {
        guard let reader = input.openHandle, let writer = output.openHandle else {
            throw ArchiveError.invalidValue
        }

        let capacity = 64 * 1024
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: capacity, alignment: 16)
        defer { buffer.deallocate() }
        var copied: Int64 = 0

        while true {
            errno = 0
            let count = AAByteStreamRead(reader, buffer, capacity)
            if count == 0 { return copied }
            if count < 0 && errno == EINTR { continue }
            guard count > 0 else {
                // Native Apple Archive cancels the destination after a read failure.
                AAByteStreamCancel(writer)
                throw ArchiveError.ioError
            }

            var written = 0
            while written < count {
                errno = 0
                let step = AAByteStreamWrite(writer, buffer.advanced(by: written), count - written)
                if step < 0 && errno == EINTR { continue }
                guard step > 0 else {
                    // Native Apple Archive cancels the source after a write failure.
                    AAByteStreamCancel(reader)
                    throw ArchiveError.ioError
                }
                written += step
            }

            let (total, overflow) = copied.addingReportingOverflow(Int64(count))
            guard !overflow else { throw ArchiveError.ioError }
            copied = total
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveByteStream {
    public static func fileStream(
        path: FilePath,
        mode: FileDescriptor.AccessMode,
        options: FileDescriptor.OpenOptions,
        permissions: FilePermissions
    ) -> ArchiveByteStream? {
        let flags = mode.rawValue | options.rawValue
        return path.withPlatformString { path in
            AAFileStreamOpenWithPath(path, flags, permissions.rawValue).map { ArchiveByteStream($0) }
        }
    }

    public static func fileStream(fd: FileDescriptor, automaticClose: Bool = true) -> ArchiveByteStream? {
        AAFileStreamOpenWithFD(fd.rawValue, automaticClose ? 1 : 0).map { ArchiveByteStream($0) }
    }

    /// A read-write stream over an anonymous file in the temporary directory, which is gone when it is closed.
    public static func temporaryFileStream() -> ArchiveByteStream? {
        let directory = getenv("TMPDIR").map { String(cString: $0) } ?? "/tmp"
        var template = Array((directory + "/AppleArchive.XXXXXX").utf8CString)
        let fd = mkstemp(&template)
        guard fd >= 0 else { return nil }
        unlink(template)
        guard let stream = AAFileStreamOpenWithFD(fd, 1) else {
            Darwin.close(fd)
            return nil
        }
        return ArchiveByteStream(stream)
    }

    /// Writes a compressed stream: blocks of `blockSize` bytes, each compressed with the algorithm and stored as
    /// they are when that does not make them smaller. The destination stays open and is closed by the caller
    /// after this stream, which writes the last block when it is closed. Only lzfse is supported (the others
    /// make this return nil).
    public static func compressionStream(
        using compressionAlgorithm: ArchiveCompression,
        writingTo compressedStream: ArchiveByteStream,
        blockSize: Int = 1 << 20,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let destination = compressedStream.openHandle,
              let threads = CInt(exactly: threadCount),
              blockSize >= 0,
              let stream = AACompressionOutputStreamOpen(destination, compressionAlgorithm.rawValue, blockSize, flags.rawValue, threads) else {
            return nil
        }
        return ArchiveByteStream(stream, source: compressedStream)
    }

    /// Resumes writing to a compressed stream that an earlier compression stream wrote to the same destination.
    public static func compressionStream(
        appendingTo compressedStream: ArchiveByteStream,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let destination = compressedStream.openHandle,
              let threads = CInt(exactly: threadCount),
              let stream = AACompressionOutputStreamOpenExisting(destination, flags.rawValue, threads) else {
            return nil
        }
        return ArchiveByteStream(stream, source: compressedStream)
    }

    public static func decompressionStream(
        readingFrom compressedStream: ArchiveByteStream,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let source = compressedStream.openHandle,
              let threads = CInt(exactly: threadCount),
              let stream = AADecompressionInputStreamOpen(source, flags.rawValue, threads) else {
            return nil
        }
        return ArchiveByteStream(stream, source: compressedStream)
    }

    /// Not implemented: Darling's decompression streams are sequential, so there is no random-access stream and
    /// this returns nil.
    public static func randomAccessDecompressionStream(
        readingFrom compressedStream: ArchiveByteStream,
        allocationLimit: Int = Int.max,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveByteStream? {
        nil
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveByteStream {
    /// Runs `body` with `stream`, then closes it: an error of `body` wins over one of the close.
    private static func scoped<E>(_ stream: ArchiveByteStream?, _ body: (ArchiveByteStream) throws -> E) throws -> E {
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

    public static func withFileStream<E>(
        path: FilePath,
        mode: FileDescriptor.AccessMode,
        options: FileDescriptor.OpenOptions,
        permissions: FilePermissions,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(fileStream(path: path, mode: mode, options: options, permissions: permissions), body)
    }

    public static func withFileStream<E>(
        fd: FileDescriptor,
        automaticClose: Bool = true,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(fileStream(fd: fd, automaticClose: automaticClose), body)
    }

    public static func withTemporaryFileStream<E>(_ body: (ArchiveByteStream) throws -> E) throws -> E {
        try scoped(temporaryFileStream(), body)
    }

    public static func withCompressionStream<E>(
        using compressionAlgorithm: ArchiveCompression,
        writingTo compressedStream: ArchiveByteStream,
        blockSize: Int = 1 << 20,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(compressionStream(using: compressionAlgorithm, writingTo: compressedStream, blockSize: blockSize,
                                     flags: flags, threadCount: threadCount), body)
    }

    public static func withCompressionStream<E>(
        appendingTo compressedStream: ArchiveByteStream,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(compressionStream(appendingTo: compressedStream, flags: flags, threadCount: threadCount), body)
    }

    public static func withDecompressionStream<E>(
        readingFrom compressedStream: ArchiveByteStream,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(decompressionStream(readingFrom: compressedStream, flags: flags, threadCount: threadCount), body)
    }

    public static func withRandomAccessDecompressionStream<E>(
        readingFrom compressedStream: ArchiveByteStream,
        allocationLimit: Int = Int.max,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E {
        try scoped(randomAccessDecompressionStream(readingFrom: compressedStream, allocationLimit: allocationLimit,
                                                   flags: flags, threadCount: threadCount), body)
    }

    public static func withStream<C, E>(
        wrapping instance: C,
        _ body: (ArchiveByteStream) throws -> E
    ) throws -> E where C: AnyObject, C: ArchiveByteStreamProtocol {
        try scoped(customStream(instance: instance), body)
    }
}
