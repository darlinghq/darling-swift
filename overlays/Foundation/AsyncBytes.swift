// Copyright (C) 2026 Lubos Dolezel
//
// Darling: the asynchronous byte sequences of Foundation (URL.resourceBytes, FileHandle.bytes, URLSession.bytes) and
// the line and character views over any sequence of bytes. Written from the public API of macOS 26's
// Foundation.swiftinterface (the declarations, the @frozen layouts and the @inlinable bodies that clients compile
// in) and Apple's documentation. Not part of swift-foundation. See DARLING-CHANGES.md.
//
// Inference: lines end at "\n", "\r" or "\r\n" (the terminator is not part of the line); bytes that are not valid UTF-8
// become U+FFFD.

import Foundation

// MARK: - The byte buffer shared by every AsyncBytes iterator

/// Where an `AsyncBytes` sequence gets its bytes from.
@usableFromInline
internal protocol _AsyncByteSource: AnyObject, Sendable {
    /// Reads up to `buffer.count` bytes. Returns 0 at the end of the input.
    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int
}

@usableFromInline
internal final class _AsyncBytesStorage: @unchecked Sendable {
    @usableFromInline let source: any _AsyncByteSource
    @usableFromInline let base: UnsafeMutableRawPointer
    @usableFromInline let capacity: Int

    init(source: any _AsyncByteSource, capacity: Int) {
        self.source = source
        self.capacity = capacity
        self.base = UnsafeMutableRawPointer.allocate(byteCount: capacity, alignment: 1)
    }

    deinit { base.deallocate() }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
@usableFromInline
@frozen internal struct _AsyncBytesBuffer: @unchecked Sendable {
    internal var storage: AnyObject? = nil
    @usableFromInline internal var nextPointer: UnsafeMutableRawPointer
    @usableFromInline internal var endPointer: UnsafeMutableRawPointer

    /// An empty buffer that is never refilled.
    @usableFromInline
    internal init(capacity: Int) {
        let pointer = UnsafeMutableRawPointer(bitPattern: 1)!
        nextPointer = pointer
        endPointer = pointer
    }

    internal init(source: any _AsyncByteSource, capacity: Int = 16384) {
        let storage = _AsyncBytesStorage(source: source, capacity: capacity)
        self.storage = storage
        nextPointer = storage.base
        endPointer = storage.base
    }

    @usableFromInline
    @inline(never)
    internal mutating func reloadBufferAndNext() async throws -> UInt8? {
        guard let storage = storage as? _AsyncBytesStorage else { return nil }
        let count = try await storage.source.read(into: UnsafeMutableRawBufferPointer(start: storage.base, count: storage.capacity))
        guard count > 0 else {
            nextPointer = storage.base
            endPointer = storage.base
            return nil
        }
        nextPointer = storage.base
        endPointer = storage.base + count
        let byte = nextPointer.load(fromByteOffset: 0, as: UInt8.self)
        nextPointer = nextPointer + 1
        return byte
    }

    @inlinable @inline(__always)
    internal mutating func next() async throws -> UInt8? {
        if _fastPath(nextPointer != endPointer) {
            let byte = nextPointer.load(fromByteOffset: 0, as: UInt8.self)
            nextPointer = nextPointer + 1
            return byte
        }
        return try await reloadBufferAndNext()
    }
}

// MARK: - Sources

/// Reads a file handle in chunks, off the calling task's executor.
private final class _FileHandleByteSource: _AsyncByteSource, @unchecked Sendable {
    let handle: FileHandle
    init(_ handle: FileHandle) { self.handle = handle }

    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int {
        let handle = self.handle
        let count = buffer.count
        let data: Data? = try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global().async {
                do { continuation.resume(returning: try handle.read(upToCount: count)) } catch { continuation.resume(throwing: error) }
            }
        }
        guard let data else { return 0 }
        data.copyBytes(to: buffer.bindMemory(to: UInt8.self))
        return data.count
    }
}

/// The download behind a URL's AsyncBytes and its iterators. As on macOS, it is cancelled when the last of them is gone
/// or when a task is cancelled while it waits for bytes. A task that is already cancelled when it needs more bytes gets
/// CancellationError and the download goes on.
private final class _URLSessionByteSource: _AsyncByteSource, @unchecked Sendable {
    let task: URLSessionDataTask
    let collector = _URLSessionCollector()

    init(_ task: URLSessionDataTask) {
        self.task = task
        task.delegate = collector
    }

    // The task holds the collector, not this object, so the last reader to go ends up here.
    deinit { task.cancel() }

    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int {
        try Task.checkCancellation()
        let (task, collector) = (self.task, self.collector)
        return try await withTaskCancellationHandler(operation: {
            try await collector.read(into: buffer)
        }, onCancel: {
            collector.stop()
            task.cancel()
        })
    }
}

/// Collects the body of a data task as it arrives.
private final class _URLSessionCollector: NSObject, NSURLSessionDataDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var chunks: [Data] = []
    private var finished = false
    private var failure: Error?
    private var waiting: CheckedContinuation<Void, Never>?
    private var responseContinuation: CheckedContinuation<URLResponse, Error>?
    private var response: URLResponse?
    private var leftover = Data()

    private func wake() -> CheckedContinuation<Void, Never>? {
        defer { waiting = nil }
        return waiting
    }

    func awaitResponse() async throws -> URLResponse {
        try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            if let response {
                lock.unlock()
                continuation.resume(returning: response)
            } else if let failure {
                lock.unlock()
                continuation.resume(throwing: failure)
            } else if finished {
                lock.unlock()
                continuation.resume(throwing: URLError(.badServerResponse))
            } else {
                responseContinuation = continuation
                lock.unlock()
            }
        }
    }

    func start(_ task: URLSessionDataTask) {
        lock.lock()
        let shouldResume = !finished
        lock.unlock()
        if shouldResume { task.resume() } else { task.cancel() }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (NSURLSessionResponseDisposition) -> Void) {
        lock.lock()
        if finished {
            lock.unlock()
            completionHandler(.cancel)
            return
        }
        self.response = response
        let continuation = responseContinuation
        responseContinuation = nil
        lock.unlock()
        continuation?.resume(returning: response)
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        chunks.append(data)
        let continuation = wake()
        lock.unlock()
        continuation?.resume()
    }

    // Foundation here does not import NSError as Error, so a method that takes an Error would not be the delegate's.
    @objc(URLSession:task:didCompleteWithError:)
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: NSError?) {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        finished = true
        failure = error
        let continuation = wake()
        let responseWaiter = responseContinuation
        responseContinuation = nil
        lock.unlock()
        continuation?.resume()
        if let responseWaiter { responseWaiter.resume(throwing: error ?? URLError(.badServerResponse)) }
    }

    /// Ends any wait for response or bytes with URLError.cancelled without depending on the delegate being told.
    func stop() {
        lock.lock()
        let responseWaiter: CheckedContinuation<URLResponse, Error>?
        if !finished {
            finished = true
            failure = URLError(.cancelled)
            chunks.removeAll()
            leftover = Data()
            responseWaiter = responseContinuation
            responseContinuation = nil
        } else {
            responseWaiter = nil
        }
        let continuation = wake()
        lock.unlock()
        continuation?.resume()
        responseWaiter?.resume(throwing: URLError(.cancelled))
    }

    /// Copies what has arrived, 0 at the end of the download, nil if the reader has to wait.
    private func take(into buffer: UnsafeMutableRawBufferPointer) throws -> Int? {
        lock.lock()
        defer { lock.unlock() }
        if leftover.isEmpty && !chunks.isEmpty { leftover = chunks.removeFirst() }
        if !leftover.isEmpty {
            let count = Swift.min(leftover.count, buffer.count)
            leftover.copyBytes(to: buffer.bindMemory(to: UInt8.self), count: count)
            leftover = leftover.dropFirst(count)
            return count
        }
        if let failure { throw failure }
        return finished ? 0 : nil
    }

    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int {
        while true {
            if let count = try take(into: buffer) { return count }
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                lock.lock()
                if chunks.isEmpty && leftover.isEmpty && !finished {
                    // macOS traps too: only one iterator at a time can wait.
                    if waiting != nil { fatalError("URLSession.AsyncBytes: two iterators waited for bytes at the same time") }
                    waiting = continuation
                    lock.unlock()
                } else {
                    lock.unlock()
                    continuation.resume()
                }
            }
        }
    }
}

// MARK: - FileHandle.bytes

extension FileHandle {
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        public typealias AsyncIterator = FileHandle.AsyncBytes.Iterator
        fileprivate let handle: FileHandle

        public func makeAsyncIterator() -> FileHandle.AsyncBytes.Iterator {
            Iterator(buffer: _AsyncBytesBuffer(source: _FileHandleByteSource(handle)))
        }

        @frozen public struct Iterator: AsyncIteratorProtocol, Sendable {
            public typealias Element = UInt8
            @usableFromInline internal var buffer: _AsyncBytesBuffer

            @inlinable @inline(__always) public mutating func next() async throws -> UInt8? {
                return try await buffer.next()
            }
        }
    }

    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public var bytes: FileHandle.AsyncBytes { AsyncBytes(handle: self) }
}

// MARK: - URL.resourceBytes and URL.lines

extension URL {
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        fileprivate let url: URL

        @frozen public struct AsyncIterator: AsyncIteratorProtocol, Sendable {
            @usableFromInline internal var buffer: _AsyncBytesBuffer = _AsyncBytesBuffer(capacity: 0)

            @inlinable @inline(__always) public mutating func next() async throws -> UInt8? {
                return try await buffer.next()
            }
            public typealias Element = UInt8
        }

        public func makeAsyncIterator() -> URL.AsyncBytes.AsyncIterator {
            var iterator = AsyncIterator()
            iterator.buffer = _AsyncBytesBuffer(source: _URLResourceByteSource(url: url))
            return iterator
        }
    }

    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public var resourceBytes: URL.AsyncBytes { AsyncBytes(url: self) }

    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public var lines: AsyncLineSequence<URL.AsyncBytes> { resourceBytes.lines }
}

/// File URLs are read from the file, every other URL through URLSession.shared; the source opens on the first read.
private final class _URLResourceByteSource: _AsyncByteSource, @unchecked Sendable {
    private let url: URL
    private let lock = NSLock()
    private var inner: (any _AsyncByteSource)?

    init(url: URL) { self.url = url }

    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int {
        try Task.checkCancellation()
        let source: any _AsyncByteSource
        var downloadToStart: _URLSessionByteSource?
        lock.lock()
        if let existing = inner {
            source = existing
            lock.unlock()
        } else if url.isFileURL {
            lock.unlock()
            let descriptor = open(url.path, O_RDONLY)
            if descriptor < 0 { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSURLErrorKey: url]) }
            lock.lock()
            if let existing = inner {
                source = existing
                lock.unlock()
                close(descriptor)
            } else {
                let created = _FileHandleByteSource(FileHandle(fileDescriptor: descriptor, closeOnDealloc: true))
                inner = created
                source = created
                lock.unlock()
            }
        } else {
            let download = _URLSessionByteSource(URLSession.shared.dataTask(with: url))
            inner = download
            source = download
            downloadToStart = download
            lock.unlock()
        }
        if let download = downloadToStart { download.collector.start(download.task) }
        return try await source.read(into: buffer)
    }
}

// MARK: - URLSession.bytes, data, upload, download

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension URLSession {
    public struct AsyncBytes: AsyncSequence, Sendable {
        public typealias Element = UInt8
        public typealias AsyncIterator = URLSession.AsyncBytes.Iterator
        fileprivate let source: _URLSessionByteSource
        public let task: URLSessionDataTask

        @frozen public struct Iterator: AsyncIteratorProtocol, Sendable {
            public typealias Element = UInt8
            @usableFromInline internal var buffer: _AsyncBytesBuffer

            @inlinable @inline(__always) public mutating func next() async throws -> UInt8? {
                return try await buffer.next()
            }
        }

        public __consuming func makeAsyncIterator() -> URLSession.AsyncBytes.Iterator {
            Iterator(buffer: _AsyncBytesBuffer(source: source))
        }
    }

    public func bytes(for request: URLRequest, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URLSession.AsyncBytes, URLResponse) {
        let source = _URLSessionByteSource(dataTask(with: request))
        let (task, collector) = (source.task, source.collector)
        let response = try await withTaskCancellationHandler(operation: {
            collector.start(task)
            return try await collector.awaitResponse()
        }, onCancel: {
            collector.stop()
            task.cancel()
        })
        return (AsyncBytes(source: source, task: task), response)
    }

    public func bytes(from url: URL, delegate: (any URLSessionTaskDelegate)? = nil) async throws -> (URLSession.AsyncBytes, URLResponse) {
        try await bytes(for: URLRequest(url: url), delegate: delegate)
    }
}
