// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import System

/// A bounded in-memory byte pipe: writes block while it is full, reads while it is empty and the writing end is open.
@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private final class SharedBufferPipe {
    private let lock = UnsafeMutablePointer<pthread_mutex_t>.allocate(capacity: 1)
    private let changed = UnsafeMutablePointer<pthread_cond_t>.allocate(capacity: 1)
    private var storage: [UInt8]
    private var head = 0
    private var count = 0
    private var writerClosed = false
    private var readerClosed = false
    private var cancelled = false

    init(capacity: Int) {
        storage = [UInt8](repeating: 0, count: capacity)
        pthread_mutex_init(lock, nil)
        pthread_cond_init(changed, nil)
    }

    deinit {
        pthread_cond_destroy(changed)
        pthread_mutex_destroy(lock)
        changed.deallocate()
        lock.deallocate()
    }

    private func locked<T>(_ body: () throws -> T) rethrows -> T {
        pthread_mutex_lock(lock)
        defer { pthread_mutex_unlock(lock) }
        return try body()
    }

    func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
        try locked {
            while count == 0 && !writerClosed && !cancelled { pthread_cond_wait(changed, lock) }
            if cancelled { throw ArchiveError.ioError }
            let n = min(count, buffer.count)
            for i in 0..<n { buffer[i] = storage[(head + i) % storage.count] }
            head = (head + n) % storage.count
            count -= n
            pthread_cond_broadcast(changed)
            return n
        }
    }

    func write(from buffer: UnsafeRawBufferPointer) throws -> Int {
        try locked {
            if buffer.isEmpty { return 0 }
            while count == storage.count && !readerClosed && !cancelled { pthread_cond_wait(changed, lock) }
            if cancelled || readerClosed || writerClosed { throw ArchiveError.ioError }
            let n = min(storage.count - count, buffer.count)
            for i in 0..<n { storage[(head + count + i) % storage.count] = buffer[i] }
            count += n
            pthread_cond_broadcast(changed)
            return n
        }
    }

    func cancel() {
        locked {
            cancelled = true
            pthread_cond_broadcast(changed)
        }
    }

    func closeEnd(writing: Bool) {
        locked {
            if writing { writerClosed = true } else { readerClosed = true }
            pthread_cond_broadcast(changed)
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private final class SharedBufferPipeEnd: ArchiveByteStreamProtocol {
    let pipe: SharedBufferPipe
    let isWriter: Bool

    init(_ pipe: SharedBufferPipe, isWriter: Bool) {
        self.pipe = pipe
        self.isWriter = isWriter
    }

    func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
        guard !isWriter else { throw ArchiveError.invalidValue }
        return try pipe.read(into: buffer)
    }

    func write(from buffer: UnsafeRawBufferPointer) throws -> Int {
        guard isWriter else { throw ArchiveError.invalidValue }
        return try pipe.write(from: buffer)
    }

    func read(into buffer: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
    func write(from buffer: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
    func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { throw ArchiveError.invalidValue }

    func cancel() {
        pipe.cancel()
    }

    func close() throws {
        pipe.closeEnd(writing: isWriter)
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveByteStream {
    /// Two connected streams: what is written to `output` (at most `capacity` bytes ahead of the reader) is read from
    /// `input`; closing `output` ends `input`.
    public static func sharedBufferPipe(capacity: Int) -> (output: ArchiveByteStream, input: ArchiveByteStream)? {
        guard capacity > 0 else { return nil }
        let pipe = SharedBufferPipe(capacity: capacity)
        guard let output = customStream(instance: SharedBufferPipeEnd(pipe, isWriter: true)),
              let input = customStream(instance: SharedBufferPipeEnd(pipe, isWriter: false)) else { return nil }
        return (output, input)
    }
}
