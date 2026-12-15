// Copyright (C) 2026 Lubos Dolezel
//
// Darling: the rest of URLSession's async transfers (data(from:), upload, download), over the completion-handler
// tasks. data(for:) is in URLSession+Async.swift. Not part of swift-foundation. See DARLING-CHANGES.md.

import Foundation

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension URLSession {
    public func data(from url: URL, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
        try await data(for: URLRequest(url: url), delegate: delegate)
    }

    public func upload(for request: URLRequest, fromFile fileURL: URL, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
        try await _transfer(delegate: delegate) { completion in
            self.uploadTask(with: request, fromFile: fileURL) { data, response, error in completion((data ?? Data(), response), error) }
        }
    }

    public func upload(for request: URLRequest, from bodyData: Data, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (Data, URLResponse) {
        try await _transfer(delegate: delegate) { completion in
            self.uploadTask(with: request, from: bodyData) { data, response, error in completion((data ?? Data(), response), error) }
        }
    }

    public func download(for request: URLRequest, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) {
        try await _transfer(delegate: delegate) { completion in
            self.downloadTask(with: request) { url, response, error in _keepDownload(url, response, error, completion) }
        }
    }

    public func download(from url: URL, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) {
        try await download(for: URLRequest(url: url), delegate: delegate)
    }

    public func download(resumeFrom resumeData: Data, delegate: (any NSURLSessionTaskDelegate)? = nil) async throws -> (URL, URLResponse) {
        try await _transfer(delegate: delegate) { completion in
            self.downloadTask(withResumeData: resumeData) { url, response, error in _keepDownload(url, response, error, completion) }
        }
    }

    /// Runs a task to completion, cancelling it when the calling task is cancelled.
    private func _transfer<Value: Sendable>(delegate: (any NSURLSessionTaskDelegate)?,
                                            make: (@escaping @Sendable ((Value, URLResponse?), Error?) -> Void) -> NSURLSessionTask) async throws -> (Value, URLResponse) {
        let box = _TaskBox()
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<(Value, URLResponse), Error>) in
                let task = make { result, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let response = result.1 {
                        continuation.resume(returning: (result.0, response))
                    } else {
                        continuation.resume(throwing: URLError(.unknown))
                    }
                }
                task.delegate = delegate
                box.set(task)
            }
        }, onCancel: { box.cancel() })
    }
}

private final class _TaskBox: @unchecked Sendable {
    private let lock = NSLock()
    private var task: NSURLSessionTask?
    private var cancelled = false

    func set(_ task: NSURLSessionTask) {
        lock.lock()
        self.task = task
        let wasCancelled = cancelled
        lock.unlock()
        if wasCancelled { task.cancel() } else { task.resume() }
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let task = self.task
        lock.unlock()
        task?.cancel()
    }
}

/// The session deletes its temporary file when the completion handler returns, so move it where the caller can use it.
private func _keepDownload(_ url: URL?, _ response: URLResponse?, _ error: Error?,
                           _ completion: ((URL, URLResponse?), Error?) -> Void) {
    guard let url else { completion((URL(fileURLWithPath: "/"), response), error ?? URLError(.unknown)); return }
    let kept = URL.temporaryDirectory.appendingPathComponent("CFNetworkDownload_\(UUID().uuidString).tmp")
    do {
        try FileManager.default.moveItem(at: url, to: kept)
        if error != nil { try? FileManager.default.removeItem(at: kept) }
        completion((kept, response), error)
    } catch {
        completion((url, response), error)
    }
}
