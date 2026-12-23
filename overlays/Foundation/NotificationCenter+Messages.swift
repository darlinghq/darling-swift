// Copyright (C) 2026 Lubos Dolezel
//
// Darling: the Foundation internals that swift-foundation's NotificationCenter message files call under
// FOUNDATION_FRAMEWORK (_NotificationObserverToken, _addObserver, _removeObserver, _getActorQueueManager,
// _NSRuntimeIssuesLog and NotificationCenter.logger), written over NSNotificationCenter's public observer API.
// Not part of swift-foundation. See DARLING-CHANGES.md.

import Foundation
internal import os

/// Stands for the block-based observer that `addObserver(forName:object:queue:using:)` returns.
internal final class _NotificationObserverToken: Hashable, @unchecked Sendable {
    let observer: NSObjectProtocol
    init(_ observer: NSObjectProtocol) { self.observer = observer }
    static func == (lhs: _NotificationObserverToken, rhs: _NotificationObserverToken) -> Bool { lhs === rhs }
    func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

extension NotificationCenter {
    internal typealias _NSNotificationObserverToken = _NotificationObserverToken

    internal func _addObserver(_ name: Notification.Name?, object: Any?, using block: @escaping @Sendable (Notification) -> Void) -> _NotificationObserverToken {
        _NotificationObserverToken(addObserver(forName: name, object: object, queue: nil, using: block))
    }

    internal func _removeObserver(_ token: _NotificationObserverToken) {
        removeObserver(token.observer)
    }

    /// One queue manager per center, created on first use and kept alive with the center.
    internal func _getActorQueueManager() -> Any {
        _NotificationCenterQueueManagers.lock.lock()
        defer { _NotificationCenterQueueManagers.lock.unlock() }
        if let existing = objc_getAssociatedObject(self, &_NotificationCenterQueueManagers.key) {
            return existing
        }
        let manager = _NotificationCenterActorQueueManager()
        objc_setAssociatedObject(self, &_NotificationCenterQueueManagers.key, manager, .OBJC_ASSOCIATION_RETAIN)
        return manager
    }

    internal static let logger = Logger(subsystem: "com.apple.foundation", category: "NotificationCenter")
}

private enum _NotificationCenterQueueManagers {
    static let lock = NSLock()
    nonisolated(unsafe) static var key: UInt8 = 0
}

internal func _NSRuntimeIssuesLog() -> OSLog {
    OSLog(subsystem: "com.apple.runtime-issues", category: "Foundation")
}

/// The interpolated messages of the notification files are Strings; os_log takes a StaticString here, and the os
/// overlay's Logger has no logging methods, so both go through os_log with the message as an argument.
internal func os_log(_ type: OSLogType, log: OSLog, _ message: String) {
    os_log(type, log: log, "%{public}@", message as NSString)
}

extension Logger {
    internal func fault(_ message: String) {
        os_log(.fault, log: logObject, message)
    }
}
