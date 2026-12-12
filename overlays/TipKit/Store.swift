// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

final class Store: @unchecked Sendable {
    static let shared = Store()
    private let lock = NSLock()
    private var location: URL?
    private var invalidations: [String: Tips.InvalidationReason] = [:]
    private var listeners: [UUID: Listener] = [:]

    private struct Listener {
        let id: String
        let eligible: Bool
        let stream: AsyncStream<Tips.Status>.Continuation
    }

    func configure(directory: URL) throws {
        lock.lock()
        defer { lock.unlock() }
        guard location == nil else { return }
        guard directory.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        let storeDirectory = directory.appendingPathComponent(".tipkit", isDirectory: true)
        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        let file = storeDirectory.appendingPathComponent("tip-status.json")
        if FileManager.default.fileExists(atPath: file.path) {
            invalidations = try JSONDecoder().decode([String: Tips.InvalidationReason].self, from: Data(contentsOf: file))
        } else {
            try Data("{}".utf8).write(to: file, options: .atomic)
        }
        location = file
        for listener in listeners.values {
            listener.stream.yield(currentStatus(listener.id, eligible: listener.eligible))
        }
    }

    func status(_ id: String, eligible: Bool) -> Tips.Status {
        lock.lock()
        defer { lock.unlock() }
        return currentStatus(id, eligible: eligible)
    }

    func updates(_ id: String, eligible: Bool) -> AsyncStream<Tips.Status> {
        AsyncStream { stream in
            let key = UUID()
            lock.lock()
            listeners[key] = Listener(id: id, eligible: eligible, stream: stream)
            stream.yield(currentStatus(id, eligible: eligible))
            lock.unlock()
            stream.onTermination = { [weak self] _ in
                self?.removeListener(key)
            }
        }
    }

    func invalidate(_ id: String, reason: Tips.InvalidationReason) {
        lock.lock()
        defer { lock.unlock() }
        guard let location, invalidations[id] == nil else { return }
        invalidations[id] = reason
        if let data = try? JSONEncoder().encode(invalidations) {
            try? data.write(to: location, options: .atomic)
        }
        for listener in listeners.values where listener.id == id {
            listener.stream.yield(.invalidated(reason))
        }
    }

    private func currentStatus(_ id: String, eligible: Bool) -> Tips.Status {
        if let reason = invalidations[id] {
            return .invalidated(reason)
        }
        return location != nil && eligible ? .available : .pending
    }

    private func removeListener(_ key: UUID) {
        lock.lock()
        listeners.removeValue(forKey: key)
        lock.unlock()
    }
}
