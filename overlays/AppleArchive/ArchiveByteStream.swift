// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

@available(macOS 11.0, *)
public enum ArchiveError: Hashable, Error {
    case ioError
    case invalidValue
}

@available(macOS 11.0, *)
public struct ArchiveFlags: OptionSet {
    public static let ignoreOperationNotPermitted = ArchiveFlags(rawValue: 1 << 0)
    public static let archiveDeduplicateData = ArchiveFlags(rawValue: 1 << 1)
    public static let replaceAttributes = ArchiveFlags(rawValue: 1 << 3)
    public static let extractNoAutoDeduplicate = ArchiveFlags(rawValue: 1 << 4)
    public static let extractNoAutoSparse = ArchiveFlags(rawValue: 1 << 5)

    public var rawValue: UInt64

    public init() {
        rawValue = 0
    }

    public init(rawValue: UInt64) {
        self.rawValue = rawValue
    }
}

@available(macOS 11.0, *)
public struct ArchiveCompression: Hashable, RawRepresentable {
    public var rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static var none: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_NONE)) }
    public static var lz4: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZ4)) }
    public static var zlib: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_ZLIB)) }
    public static var lzbitmap: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZBITMAP)) }
    public static var lzma: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZMA)) }
    /// The only algorithm the compression streams write (the others make them return nil).
    public static var lzfse: ArchiveCompression { ArchiveCompression(rawValue: UInt32(AA_COMPRESSION_ALGORITHM_LZFSE)) }
}

@available(macOS 11.0, *)
public class ArchiveByteStream {
    private var handle: AAByteStream?
    private var source: ArchiveByteStream?

    init(_ handle: AAByteStream, source: ArchiveByteStream? = nil) {
        self.handle = handle
        self.source = source
    }

    deinit {
        if let handle {
            _ = AAByteStreamClose(handle)
        }
    }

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

    public static func fileStream(
        fd: FileDescriptor,
        automaticClose: Bool = true
    ) -> ArchiveByteStream? {
        AAFileStreamOpenWithFD(fd.rawValue, automaticClose ? 1 : 0).map { ArchiveByteStream($0) }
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

    public static func withFileStream<Result>(
        fd: FileDescriptor,
        automaticClose: Bool = true,
        _ body: (ArchiveByteStream) throws -> Result
    ) throws -> Result {
        guard let stream = fileStream(fd: fd, automaticClose: automaticClose) else { throw ArchiveError.ioError }
        defer { try? stream.close() }
        return try body(stream)
    }

    public static func withFileStream<Result>(
        path: FilePath,
        mode: FileDescriptor.AccessMode,
        options: FileDescriptor.OpenOptions,
        permissions: FilePermissions,
        _ body: (ArchiveByteStream) throws -> Result
    ) throws -> Result {
        guard let stream = fileStream(path: path, mode: mode, options: options, permissions: permissions) else {
            throw ArchiveError.ioError
        }
        return try closing(stream, body)
    }

    public static func withDecompressionStream<Result>(
        readingFrom compressedStream: ArchiveByteStream,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> Result
    ) throws -> Result {
        guard let stream = decompressionStream(readingFrom: compressedStream, flags: flags, threadCount: threadCount) else {
            throw ArchiveError.ioError
        }
        return try closing(stream, body)
    }

    public static func withCompressionStream<Result>(
        using algorithm: ArchiveCompression,
        writingTo compressedStream: ArchiveByteStream,
        blockSize: Int = 1 << 20,
        flags: ArchiveFlags = [],
        threadCount: Int = 0,
        _ body: (ArchiveByteStream) throws -> Result
    ) throws -> Result {
        guard let stream = compressionStream(using: algorithm, writingTo: compressedStream, blockSize: blockSize,
                                             flags: flags, threadCount: threadCount) else {
            throw ArchiveError.ioError
        }
        return try closing(stream, body)
    }

    // Closes the stream after the body; the error of the close, which writes the last block of an output stream,
    // is reported when the body succeeded.
    private static func closing<Result>(_ stream: ArchiveByteStream,
                                        _ body: (ArchiveByteStream) throws -> Result) throws -> Result {
        let result: Result
        do {
            result = try body(stream)
        } catch {
            try? stream.close()
            throw error
        }
        try stream.close()
        return result
    }

    /// Writes a compressed stream: blocks of `blockSize` bytes, each compressed with `algorithm` and stored as
    /// they are when that does not make them smaller. The destination stays open and is closed by the caller
    /// after this stream, which writes the last block when it is closed.
    public static func compressionStream(
        using algorithm: ArchiveCompression,
        writingTo compressedStream: ArchiveByteStream,
        blockSize: Int = 1 << 20,
        flags: ArchiveFlags = [],
        threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let destination = compressedStream.openHandle,
              let threads = CInt(exactly: threadCount),
              blockSize >= 0,
              let stream = AACompressionOutputStreamOpen(destination, algorithm.rawValue, blockSize, flags.rawValue, threads) else {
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

    var openHandle: AAByteStream? {
        if let source, source.openHandle == nil { return nil }
        return handle
    }

    private func withHandle<Result>(_ body: (AAByteStream) throws -> Result) throws -> Result {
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

    public func cancel() {
        if let handle {
            AAByteStreamCancel(handle)
        }
    }

    public func close() throws {
        guard let handle else { return }
        self.handle = nil
        let result = AAByteStreamClose(handle)
        source = nil
        guard result == 0 else { throw ArchiveError.ioError }
    }
}
