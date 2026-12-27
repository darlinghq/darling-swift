// Copyright (C) 2026 Darling developers
//
// NWActivity: a label for a piece of network work, with its start and outcome. It is not in the public SDK; the names
// come from the imports of Weather, which creates none itself. macOS uses it for reporting, which Darling does not have,
// so starting and completing an activity have no effect.

import Foundation

public final class NWActivity: @unchecked Sendable {
    public enum CompletionReason: Sendable {
        case success
        case failure
        case cancelled
    }

    public let domain: Int
    public let label: Int
    public let token = UUID()

    private let lock = NSLock()
    private var parent: NWActivity?

    public var parentActivity: NWActivity? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return parent
        }
        set {
            lock.lock()
            let old = parent
            parent = newValue
            lock.unlock()
            // Released after the lock is.
            withExtendedLifetime(old) {}
        }
    }

    init(domain: Int, label: Int) {
        self.domain = domain
        self.label = label
    }

    public func activate() {}

    public func complete(reason: CompletionReason) {}
}
