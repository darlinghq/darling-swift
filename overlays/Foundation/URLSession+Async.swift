//===----------------------------------------------------------------------===//
//
// This source file is part of the darling-swift project.
// Licensed under Apache License v2.0 with Runtime Library Exception
//
//===----------------------------------------------------------------------===//

// URLSession's async data(for:delegate:) and data(from:delegate:) (macOS 12), written for Darling from Apple's public
// API documentation on top of the completion-handler data tasks: the task gets DELEGATE as its own delegate, and
// cancelling the calling Swift task cancels it. Darling's headers give
// NSURLSessionTask and NSURLSessionTaskDelegate no Swift names; the symbols are the same (they mangle the ObjC names).

@_exported import Foundation // Clang module

@available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *)
extension URLSession {
    /// Loads the data of a request: its body and response.
    public func data(for request: URLRequest, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (Data, URLResponse) {
        return try await _data(delegate) { self.dataTask(with: request, completionHandler: $0) }
    }

    /// Loads the data of a URL: its body and response.
    public func data(from url: URL, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (Data, URLResponse) {
        return try await _data(delegate) { self.dataTask(with: url, completionHandler: $0) }
    }

    private func _data(_ delegate: NSURLSessionTaskDelegate?,
                       _ make: (@escaping @Sendable (Data?, URLResponse?, Error?) -> Void) -> URLSessionDataTask) async throws -> (Data, URLResponse) {
        let box = _TaskBox()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<(Data, URLResponse), Error>) in
                let task = make { data, response, error in
                    if let response = response, error == nil {
                        c.resume(returning: (data ?? Data(), response))
                    } else {
                        c.resume(throwing: error ?? URLError(.unknown))
                    }
                }
                task.delegate = delegate
                box.set(task)
                task.resume()
            }
        } onCancel: {
            box.cancel()
        }
    }
}

/// The task of a request, for cancellation from another thread
private final class _TaskBox: @unchecked Sendable {
    private let lock = NSLock()
    private var task: NSURLSessionTask?
    private var cancelled = false

    func set(_ t: NSURLSessionTask) {
        lock.lock()
        task = t
        let c = cancelled
        lock.unlock()
        if c { t.cancel() }
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let t = task
        lock.unlock()
        t?.cancel()
    }
}
