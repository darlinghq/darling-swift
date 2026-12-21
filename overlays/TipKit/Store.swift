// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

final class Store: @unchecked Sendable {
    static let shared = Store()
    private let lock = NSLock()
    private var location: URL?
    private var invalidations: [String: Tips.InvalidationReason] = [:]
    private var listeners: [UUID: Listener] = [:]
    private var history = History()
    private var generation = 0
    private var showsAll = false
    private var pendingReset = false
    private var onScreen: [String: Int] = [:]
    private static let donationLimit = 1000

    private struct History: Codable {
        var donations: [String: [Data]] = [:]
        var displays: [String: Int] = [:]
    }

    private struct Listener {
        let id: String
        let tip: any Tip
        var last: Tips.Status?
        let stream: AsyncStream<Tips.Status>.Continuation
    }

    func configure(directory: URL) throws {
        if try load(directory) { refresh() }
    }

    private func load(_ directory: URL) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard location == nil else { return false }
        guard directory.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        let storeDirectory = directory.appendingPathComponent(".tipkit", isDirectory: true)
        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        let file = storeDirectory.appendingPathComponent("tip-status.json")
        let historyFile = storeDirectory.appendingPathComponent("tip-events.json")
        if pendingReset {
            for own in [file, historyFile] where FileManager.default.fileExists(atPath: own.path) {
                try FileManager.default.removeItem(at: own)
            }
        }
        var stored: [String: Tips.InvalidationReason] = [:]
        if FileManager.default.fileExists(atPath: file.path) {
            stored = try JSONDecoder().decode([String: Tips.InvalidationReason].self, from: Data(contentsOf: file))
        } else {
            try Data("{}".utf8).write(to: file, options: .atomic)
        }
        var loaded = History()
        if FileManager.default.fileExists(atPath: historyFile.path) {
            loaded = try JSONDecoder().decode(History.self, from: Data(contentsOf: historyFile))
        }
        // Donations made before configure() are only in memory until now.
        loaded.donations.merge(history.donations) { Array(($0 + $1).suffix(Self.donationLimit)) }
        loaded.displays.merge(history.displays, uniquingKeysWith: +)
        history = loaded
        invalidations = stored
        location = file
        saveHistory()
        pendingReset = false
        generation += 1
        return true
    }

    func reset() throws {
        lock.lock()
        defer { lock.unlock() }
        guard location == nil else { throw TipKitError.tipsDatastoreAlreadyConfigured }
        invalidations = [:]
        history = History()
        pendingReset = true
    }

    func showAll() {
        lock.lock()
        showsAll = true
        generation += 1
        lock.unlock()
        refresh()
    }

    func donations(_ event: String) -> [Data] {
        lock.lock()
        defer { lock.unlock() }
        return history.donations[event] ?? []
    }

    func donate(_ event: String, _ donation: Data) {
        lock.lock()
        history.donations[event] = Array((history.donations[event, default: []] + [donation]).suffix(Self.donationLimit))
        saveHistory()
        generation += 1
        lock.unlock()
        refresh()
    }

    private func saveHistory() {
        guard let location else { return }
        do {
            let file = location.deletingLastPathComponent().appendingPathComponent("tip-events.json")
            try JSONEncoder().encode(history).write(to: file, options: .atomic)
        } catch {
            NSLog("TipKit: cannot save the datastore: %@", String(describing: error))
        }
    }

    func appeared(_ id: String) {
        lock.lock()
        onScreen[id, default: 0] += 1
        history.displays[id, default: 0] += 1
        saveHistory()
        generation += 1
        lock.unlock()
        refresh()
    }

    func disappeared(_ id: String) {
        lock.lock()
        onScreen[id, default: 0] -= 1
        generation += 1
        lock.unlock()
        refresh()
    }

    func status(_ tip: any Tip) -> Tips.Status {
        withStatus(of: tip) { $0 }
    }

    func updates(_ tip: any Tip) -> AsyncStream<Tips.Status> {
        AsyncStream { stream in
            let key = UUID()
            let id = tip.id
            lock.lock()
            listeners[key] = Listener(id: id, tip: tip, stream: stream)
            lock.unlock()
            stream.onTermination = { [weak self] _ in
                self?.removeListener(key)
            }
            refresh([key])
        }
    }

    func invalidate(_ id: String, reason: Tips.InvalidationReason) {
        lock.lock()
        // With showAllTipsForTesting() the tip stays available, so every invalidation is reported.
        guard let location, invalidations[id] == nil || showsAll else { return lock.unlock() }
        if invalidations[id] == nil {
            invalidations[id] = reason
            if let data = try? JSONEncoder().encode(invalidations) {
                try? data.write(to: location, options: .atomic)
            }
        }
        generation += 1
        if showsAll, let first = invalidations[id] {
            for (key, listener) in listeners where listener.id == id {
                listeners[key]?.last = .invalidated(first)
                listener.stream.yield(.invalidated(first))
            }
        }
        lock.unlock()
        refresh()
    }

    /// Calls `body` with the lock held, on a status computed from unchanged state.
    /// Rules read the store, so they are evaluated without the lock.
    private func withStatus<T>(of tip: any Tip, _ body: (Tips.Status) -> T) -> T {
        let id = tip.id
        while true {
            lock.lock()
            let seen = generation
            lock.unlock()
            let eligible = tip.rules.allSatisfy { $0.isSatisfied }
            let limit = tip.options.compactMap { ($0 as? Tips.MaxDisplayCount)?.limit }.first
            lock.lock()
            if seen == generation {
                defer { lock.unlock() }
                return body(currentStatus(id, eligible: eligible, limit: limit))
            }
            lock.unlock()
        }
    }

    private func refresh(_ keys: [UUID]? = nil) {
        lock.lock()
        let targets = (keys ?? Array(listeners.keys)).compactMap { key in listeners[key].map { (key, $0.tip) } }
        lock.unlock()
        for (key, tip) in targets {
            withStatus(of: tip) { status in
                guard let listener = listeners[key], listener.last != status else { return }
                listeners[key]?.last = status
                listener.stream.yield(status)
            }
        }
    }

    private func currentStatus(_ id: String, eligible: Bool, limit: Int?) -> Tips.Status {
        if showsAll, location != nil {
            return .available
        }
        if let reason = invalidations[id] {
            return .invalidated(reason)
        }
        // The last permitted display stays up; the limit applies once it is gone.
        if let limit, location != nil, history.displays[id, default: 0] >= limit, onScreen[id, default: 0] == 0 {
            return .invalidated(.displayCountExceeded)
        }
        return location != nil && eligible ? .available : .pending
    }

    private func removeListener(_ key: UUID) {
        lock.lock()
        listeners.removeValue(forKey: key)
        lock.unlock()
    }
}
