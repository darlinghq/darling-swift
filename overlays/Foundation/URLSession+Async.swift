// Copyright (C) 2026 Lubos Dolezel

@_exported import Foundation // Clang module

public typealias URLSessionTaskDelegate = NSURLSessionTaskDelegate

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension URLSession {
    public func data(
        for request: URLRequest,
        delegate: (any URLSessionTaskDelegate)? = nil
    ) async throws -> (Data, URLResponse) {
        let transfer = AsyncURLSessionTransfer()
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { continuation in
                let task = dataTask(with: request) { data, response, error in
                    guard transfer.finish() else { return }
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let response {
                        continuation.resume(returning: (data ?? Data(), response))
                    } else {
                        continuation.resume(throwing: URLError(.unknown))
                    }
                }
                guard attach(delegate, to: task, transfer: transfer, continuation: continuation) else { return }
                transfer.start(task)
            }
        }, onCancel: {
            transfer.cancel()
        })
    }

    public func data(
        from url: URL,
        delegate: (any URLSessionTaskDelegate)? = nil
    ) async throws -> (Data, URLResponse) {
        return try await data(for: URLRequest(url: url), delegate: delegate)
    }

    public func upload(
        for request: URLRequest,
        from bodyData: Data,
        delegate: (any URLSessionTaskDelegate)? = nil
    ) async throws -> (Data, URLResponse) {
        let transfer = AsyncURLSessionTransfer()
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { continuation in
                let task = uploadTask(with: request, from: bodyData) { data, response, error in
                    guard transfer.finish() else { return }
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let response {
                        continuation.resume(returning: (data ?? Data(), response))
                    } else {
                        continuation.resume(throwing: URLError(.unknown))
                    }
                }
                guard attach(delegate, to: task, transfer: transfer, continuation: continuation) else { return }
                transfer.start(task)
            }
        }, onCancel: {
            transfer.cancel()
        })
    }

    // The URL the completion handler receives is deleted when the handler returns, so the file is
    // moved to one of its own in the temporary directory, which the caller owns.
    public func download(
        from url: URL,
        delegate: (any URLSessionTaskDelegate)? = nil
    ) async throws -> (URL, URLResponse) {
        let transfer = AsyncURLSessionTransfer()
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { continuation in
                let task = downloadTask(with: url) { location, response, error in
                    guard transfer.finish() else { return }
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let location, let response {
                        let kept = FileManager.default.temporaryDirectory
                            .appendingPathComponent("CFNetworkDownload_\(UUID().uuidString).tmp")
                        do {
                            try FileManager.default.moveItem(at: location, to: kept)
                            continuation.resume(returning: (kept, response))
                        } catch {
                            continuation.resume(throwing: error)
                        }
                    } else {
                        continuation.resume(throwing: URLError(.unknown))
                    }
                }
                guard attach(delegate, to: task, transfer: transfer, continuation: continuation) else { return }
                transfer.start(task)
            }
        }, onCancel: {
            transfer.cancel()
        })
    }

}

// Darling's upload and download task classes have no task-level delegate setter. A delegate that
// cannot be attached fails the call rather than being dropped.
private func attach<T>(_ delegate: (any URLSessionTaskDelegate)?, to task: NSURLSessionTask,
                       transfer: AsyncURLSessionTransfer, continuation: CheckedContinuation<T, Error>) -> Bool {
    guard let delegate else { return true }
    guard task.responds(to: Selector(("setDelegate:"))) else {
        _ = transfer.finish()
        task.cancel()
        continuation.resume(throwing: CocoaError(.featureUnsupported))
        return false
    }
    task.delegate = delegate
    return true
}

private final class AsyncURLSessionTransfer: @unchecked Sendable {
    private enum State {
        case waiting
        case running(NSURLSessionTask)
        case cancelled
        case finished
    }

    private let lock = NSLock()
    private var state: State = .waiting

    func start(_ task: NSURLSessionTask) {
        lock.lock()
        let previous = state
        if case .waiting = previous {
            state = .running(task)
        }
        lock.unlock()

        // URLSessionTask serializes resume with cancel. Invoke both outside
        // the lock because completion can call back into this state.
        switch previous {
        case .waiting:
            task.resume()
        case .cancelled:
            task.cancel()
        case .running, .finished:
            break
        }
    }

    func cancel() {
        lock.lock()
        let previous = state
        if case .finished = previous {
            lock.unlock()
            return
        }
        state = .cancelled
        lock.unlock()

        if case .running(let task) = previous {
            task.cancel()
        }
    }

    func finish() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if case .finished = state {
            return false
        }
        state = .finished
        return true
    }
}
