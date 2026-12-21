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
                task.delegate = delegate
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

}

private final class AsyncURLSessionTransfer: @unchecked Sendable {
    private enum State {
        case waiting
        case running(URLSessionDataTask)
        case cancelled
        case finished
    }

    private let lock = NSLock()
    private var state: State = .waiting

    func start(_ task: URLSessionDataTask) {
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
