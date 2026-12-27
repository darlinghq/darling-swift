// SPDX-License-Identifier: GPL-3.0-or-later

import Darwin
import Foundation

final class Store: @unchecked Sendable {
    static let shared = Store()
    private let lock = NSLock()
    private var location: URL?
    private var invalidations: [String: Tips.InvalidationReason] = [:]
    private var listeners: [UUID: Listener] = [:]
    private var history = History()
    // What could not be written yet. It is applied again to what another process has stored.
    private var unsavedChanges: [(inout History) -> Void] = []
    private var unsavedInvalidations: [String: Tips.InvalidationReason] = [:]
    private var generation = 0
    private var testing = Testing()
    // When a tip that was dismissed can be shown for testing again.
    private var dismissedUntil: [String: Date] = [:]
    private static let timeUntilShownAgain: TimeInterval = 3
    private var pendingReset = false
    private var onScreen: [String: Int] = [:]
    private var onScreenSince: [String: (start: Date, counted: Date)] = [:]
    // Tips with a MaxDisplayDuration, and those of them whose next check is scheduled.
    private var limitedIDs: Set<String> = []
    private var durationChecks: Set<String> = []
    private var frequency = Tips.ConfigurationOption.DisplayFrequency.immediate
    private var transientValues: [String: Data] = [:]
    private static let donationLimit = 1000

    private struct History: Codable {
        var donations: [String: [Data]] = [:]
        var displays: [String: Int] = [:]
        // Absent from datastores written before these were stored.
        var parameters: [String: Data]?
        var lastFirstDisplay: Date?
        var durations: [String: TimeInterval]?
    }

    /// What the functions for testing set.
    struct Testing {
        var showsAll = false
        var hidesAll = false
        var shown: Set<ObjectIdentifier> = []
        var hidden: Set<ObjectIdentifier> = []

        /// Whether the tips of a type are shown or hidden, whatever their rules say.
        func shows(_ type: any Tip.Type) -> Bool? {
            if shown.contains(ObjectIdentifier(type)) { return true }
            if hidden.contains(ObjectIdentifier(type)) { return false }
            return showsAll ? true : hidesAll ? false : nil
        }
    }

    private struct Listener {
        let id: String
        let tip: any Tip
        var last: Tips.Status?
        let stream: AsyncStream<Tips.Status>.Continuation
    }

    func configure(directory: URL, frequency: Tips.ConfigurationOption.DisplayFrequency) throws {
        if try load(directory, frequency) {
            refresh()
            refreshWhenFrequencyAllows()
        }
    }

    private func load(_ directory: URL, _ frequency: Tips.ConfigurationOption.DisplayFrequency) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard location == nil else { return false }
        guard directory.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        let storeDirectory = directory.appendingPathComponent(".tipkit", isDirectory: true)
        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        // A program and its extensions can share a datastore.
        let fileLock = FileLock(in: storeDirectory)
        defer { fileLock?.unlock() }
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
        let early = history
        let merge: (inout History) -> Void = {
            $0.donations.merge(early.donations) { Array(($0 + $1).suffix(Self.donationLimit)) }
            $0.displays.merge(early.displays, uniquingKeysWith: +)
            $0.durations = ($0.durations ?? [:]).merging(early.durations ?? [:], uniquingKeysWith: +)
            $0.lastFirstDisplay = [$0.lastFirstDisplay, early.lastFirstDisplay].compactMap { $0 }.max()
        }
        merge(&loaded)
        self.frequency = frequency
        history = loaded
        invalidations = stored
        location = file
        if !write(history, to: historyFile) { unsavedChanges = [merge] }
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
        transientValues = [:]
        pendingReset = true
    }

    func force(_ change: (inout Testing) -> Void) {
        lock.lock()
        change(&testing)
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
        changeHistory {
            $0.donations[event] = Array(($0.donations[event, default: []] + [donation]).suffix(Self.donationLimit))
        }
        generation += 1
        lock.unlock()
        refresh()
    }

    func parameterValue(_ id: String, transient: Bool) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return transient ? transientValues[id] : history.parameters?[id]
    }

    /// A parameter is not updated before the datastore is configured.
    func setParameterValue(_ id: String, _ value: Data, transient: Bool) {
        lock.lock()
        guard location != nil else { return lock.unlock() }
        if transient {
            transientValues[id] = value
        } else {
            changeHistory { $0.parameters = ($0.parameters ?? [:]).merging([id: value]) { $1 } }
        }
        generation += 1
        lock.unlock()
        refresh()
    }

    /// Wakes the status streams once the display frequency permits another tip.
    private func refreshWhenFrequencyAllows() {
        lock.lock()
        let end = history.lastFirstDisplay.flatMap { frequency.end(after: $0) }
        lock.unlock()
        guard let end, end.timeIntervalSinceNow > 0 else { return }
        DispatchQueue.global().asyncAfter(wallDeadline: .now() + end.timeIntervalSinceNow) { [self] in
            lock.lock()
            generation += 1
            lock.unlock()
            refresh()
        }
    }

    /// Changes the stored history, or the one in memory before configure(). Another process may have changed the file since
    /// it was read, so it is read again. Its changes are not noticed before that.
    private func changeHistory(_ change: @escaping (inout History) -> Void) {
        guard let location else { return change(&history) }
        let directory = location.deletingLastPathComponent(), file = directory.appendingPathComponent("tip-events.json")
        let fileLock = FileLock(in: directory)
        defer { fileLock?.unlock() }
        if fileLock != nil, let stored = read(History.self, from: file) {
            history = stored
            unsavedChanges.forEach { $0(&history) }
        }
        change(&history)
        if fileLock != nil, write(history, to: file) {
            unsavedChanges = []
        } else {
            unsavedChanges.append(change)
        }
    }

    private func read<Value: Decodable>(_ type: Value.Type, from file: URL) -> Value? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private func write(_ value: some Encodable, to file: URL) -> Bool {
        do {
            try JSONEncoder().encode(value).write(to: file, options: .atomic)
            return true
        } catch {
            NSLog("TipKit: cannot save the datastore: %@", String(describing: error))
            return false
        }
    }

    /// Keeps other processes from changing the files of a datastore. It is nil if there can be no lock file, or if another
    /// process keeps the lock for a second: the main thread may be waiting.
    private struct FileLock {
        private let descriptor: Int32

        init?(in directory: URL) {
            descriptor = open(directory.appendingPathComponent("lock").path, O_CREAT | O_RDWR | O_CLOEXEC, 0o644)
            guard descriptor >= 0 else { return nil }
            let end = Date() + 1
            while flock(descriptor, LOCK_EX | LOCK_NB) != 0 {
                // A volume without locks: nothing is locked there.
                guard errno == EWOULDBLOCK || errno == EINTR else { return }
                guard Date() < end else {
                    close(descriptor)
                    return nil
                }
                usleep(2000)
            }
        }

        func unlock() { close(descriptor) }
    }

    func appeared(_ id: String) {
        lock.lock()
        onScreen[id, default: 0] += 1
        if onScreenSince[id] == nil {
            let now = Date()
            onScreenSince[id] = (now, now)
            if limitedIDs.contains(id) { checkDisplayTime(id, after: Tips.MaxDisplayDuration.shortestDisplay) }
        }
        let now = Date()
        changeHistory {
            if $0.displays[id, default: 0] == 0 { $0.lastFirstDisplay = now }
            $0.displays[id, default: 0] += 1
        }
        let isFirst = history.displays[id] == 1
        generation += 1
        lock.unlock()
        refresh()
        if isFirst { refreshWhenFrequencyAllows() }
    }

    func disappeared(_ id: String) {
        lock.lock()
        onScreen[id, default: 0] -= 1
        if onScreen[id, default: 0] <= 0 {
            countDisplayTime(id)
            onScreenSince[id] = nil
        }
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
        // A tip that was invalidated before can be shown again for testing, and is then dismissed again.
        guard let location, invalidations[id] == nil || !isDismissed(id) else { return lock.unlock() }
        dismissedUntil[id] = Date() + Self.timeUntilShownAgain
        let isTesting = testing.showsAll || !testing.shown.isEmpty
        if invalidations[id] == nil {
            let fileLock = FileLock(in: location.deletingLastPathComponent())
            defer { fileLock?.unlock() }
            // Another process may have dismissed other tips, or this one, or have reset the datastore.
            if fileLock != nil, let stored = read([String: Tips.InvalidationReason].self, from: location) {
                invalidations = stored.merging(unsavedInvalidations) { old, _ in old }
            }
            invalidations = invalidations.merging([id: reason]) { old, _ in old }
            if fileLock != nil, write(invalidations, to: location) {
                unsavedInvalidations = [:]
            } else {
                unsavedInvalidations[id] = reason
            }
        }
        generation += 1
        lock.unlock()
        refresh()
        guard isTesting else { return }
        DispatchQueue.global().asyncAfter(wallDeadline: .now() + Self.timeUntilShownAgain) { [self] in
            lock.lock()
            generation += 1
            lock.unlock()
            refresh()
        }
    }

    private func isDismissed(_ id: String) -> Bool { dismissedUntil[id].map { Date() < $0 } ?? false }

    /// Calls `body` with the lock held, on a status computed from unchanged state.
    /// Rules read the store, so they are evaluated without the lock.
    private func withStatus<T>(of tip: any Tip, _ body: (Tips.Status) -> T) -> T {
        let id = tip.id
        let type = Swift.type(of: (tip as? AnyTip)?.tip ?? tip)
        while true {
            lock.lock()
            let seen = generation
            lock.unlock()
            let eligible = tip.rules.allSatisfy { $0.isSatisfied }
            let options = tip.options
            let limit = options.compactMap { ($0 as? Tips.MaxDisplayCount)?.limit }.first
            let duration = options.compactMap { ($0 as? Tips.MaxDisplayDuration)?.limit }.first
            let ignoresFrequency = options.compactMap { ($0 as? Tips.IgnoresDisplayFrequency)?.ignores }.last ?? false
            lock.lock()
            if seen == generation {
                defer { lock.unlock() }
                return body(currentStatus(id, type, eligible: eligible, limit: limit, duration: duration,
                                          ignoresFrequency: ignoresFrequency))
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

    private func currentStatus(_ id: String, _ type: any Tip.Type, eligible: Bool, limit: Int?,
                               duration: TimeInterval?, ignoresFrequency: Bool) -> Tips.Status {
        // QUIRK: a tip that is shown for testing is pending, and not invalidated, once it is dismissed. It is available
        // again after about 3 seconds, on screen or not. Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_groups.swift
        // and tipkit_display.swift.
        if location != nil, let shows = testing.shows(type) {
            return shows && !isDismissed(id) ? .available : .pending
        }
        if let reason = invalidations[id] {
            return .invalidated(reason)
        }
        // The last permitted display stays up; the limit applies once it is gone.
        if let limit, location != nil, history.displays[id, default: 0] >= limit, onScreen[id, default: 0] == 0 {
            return .invalidated(.displayCountExceeded)
        }
        if let duration, location != nil, displayTimeLeft(id, duration) <= 0 {
            return .invalidated(.displayDurationExceeded)
        }
        // The display frequency only holds back tips that have not been displayed yet.
        if !ignoresFrequency, history.displays[id, default: 0] == 0,
           let last = history.lastFirstDisplay, let end = frequency.end(after: last), Date() < end {
            return .pending
        }
        return location != nil && eligible ? .available : .pending
    }

    /// Adds the time on screen since the last call to the stored display time.
    private func countDisplayTime(_ id: String) {
        guard let display = onScreenSince[id] else { return }
        let now = Date()
        let time = max(0, now.timeIntervalSince(display.counted))
        changeHistory { $0.durations = ($0.durations ?? [:]).merging([id: time], uniquingKeysWith: +) }
        onScreenSince[id]?.counted = now
    }

    /// The time until the tip has been displayed for too long.
    private func displayTimeLeft(_ id: String, _ limit: TimeInterval) -> TimeInterval {
        limitedIDs.insert(id)
        let before = limit - (history.durations?[id] ?? 0)
        guard let display = onScreenSince[id] else { return before }
        let shortest = Tips.MaxDisplayDuration.shortestDisplay
        let left = max(before + display.counted.timeIntervalSinceNow, shortest + display.start.timeIntervalSinceNow)
        if left > 0 { checkDisplayTime(id, after: min(left, shortest)) }
        return left
    }

    /// Stores the display time and checks the status again after the given time, and then at least once a minute while the
    /// tip is on screen: a program can end with the tip on screen.
    private func checkDisplayTime(_ id: String, after delay: TimeInterval) {
        guard durationChecks.insert(id).inserted else { return }
        DispatchQueue.global().asyncAfter(wallDeadline: .now() + delay) { [self] in
            lock.lock()
            durationChecks.remove(id)
            countDisplayTime(id)
            generation += 1
            lock.unlock()
            // Schedules an earlier check if the time is up in less than a minute.
            refresh()
            lock.lock()
            if onScreenSince[id] != nil { checkDisplayTime(id, after: Tips.MaxDisplayDuration.shortestDisplay) }
            lock.unlock()
        }
    }

    private func removeListener(_ key: UUID) {
        lock.lock()
        listeners.removeValue(forKey: key)
        lock.unlock()
    }
}
