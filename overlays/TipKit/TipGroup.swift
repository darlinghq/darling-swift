// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Observation
import SwiftUI

extension Tips {
    @resultBuilder public struct GroupBuilder {
        public static func buildBlock() -> [any Tip] { [] }
        public static func buildPartialBlock(first: any Tip) -> [any Tip] { [first] }
        public static func buildPartialBlock(first: [any Tip]) -> [any Tip] { first }
        public static func buildPartialBlock(accumulated: [any Tip], next: any Tip) -> [any Tip] { accumulated + [next] }
        public static func buildPartialBlock(accumulated: [any Tip], next: [any Tip]) -> [any Tip] { accumulated + next }
        public static func buildIf(_ tips: [any Tip]?) -> [any Tip] { tips ?? [] }
        public static func buildEither(first: [any Tip]) -> [any Tip] { first }
        public static func buildEither(second: [any Tip]) -> [any Tip] { second }
        public static func buildArray(_ components: [[any Tip]]) -> [any Tip] { components.flatMap { $0 } }
    }
}

/// Tips that are presented one at a time.
// QUIRK: the current tip follows the status updates of the tips, so it is nil until the first updates arrive, also when
// the datastore is already configured, and it changes shortly after a tip is invalidated. With firstAvailable, a tip
// stays the current one as long as it is available, also when an earlier tip becomes available.
// Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_groups.swift.
public final class TipGroup: Observable, @unchecked Sendable {
    public enum Priority: Hashable, Sendable {
        /// The first tip that is available.
        case firstAvailable
        /// The first tip that is not invalidated, once it is available.
        case ordered
    }

    private let priority: Priority
    private let tips: [any Tip]
    private var observations: [Task<Void, Never>] = []
    private let registrar = ObservationRegistrar()
    // Protects the next two. Only the main actor changes the current tip.
    private let lock = NSLock()
    private var current: (any Tip)?
    private var listeners: [UUID: AsyncStream<any Tip>.Continuation] = [:]

    public init(_ priority: Priority = .firstAvailable, @Tips.GroupBuilder _ tips: () -> [any Tip]) {
        self.priority = priority
        self.tips = tips()
        observations = self.tips.map { tip in
            let updates = tip.statusUpdates
            return Task { @MainActor [weak self] in
                for await _ in updates {
                    guard let self, !Task.isCancelled else { return }
                    self.update()
                }
            }
        }
    }

    deinit {
        observations.forEach { $0.cancel() }
        listeners.values.forEach { $0.finish() }
    }

    @MainActor
    public var currentTip: (any Tip)? {
        registrar.access(self, keyPath: \.currentTip)
        return locked { current }
    }

    /// Each tip that becomes the current one, starting with the current one if there is any.
    // QUIRK: on macOS a second sequence of the same group, made while a tip was current, got no tip at all. Here every
    // sequence gets all of them. Tier 2 (black-box), macOS 26.7.3.
    public var currentTipUpdates: some AsyncSequence<any Tip, Never> {
        let key = UUID()
        let (stream, continuation) = AsyncStream<any Tip>.makeStream()
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            _ = self.locked { self.listeners.removeValue(forKey: key) }
        }
        locked {
            listeners[key] = continuation
            if let current { continuation.yield(current) }
        }
        return stream
    }

    private func locked<Result>(_ body: () -> Result) -> Result {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    @MainActor
    private func update() {
        // Every status is read again: the updates of tips that change together arrive one by one, in any order.
        let previous = locked { current }
        let next = nextTip(tips.map { $0.status }, after: previous)
        guard next?.id != previous?.id else { return }
        registrar.withMutation(of: self, keyPath: \.currentTip) {
            locked {
                current = next
                if let next { listeners.values.forEach { $0.yield(next) } }
            }
        }
    }

    private func nextTip(_ statuses: [Tips.Status], after current: (any Tip)?) -> (any Tip)? {
        if priority == .firstAvailable, let current,
           zip(tips, statuses).contains(where: { $0.id == current.id && $1 == .available }) {
            return current
        }
        for (tip, status) in zip(tips, statuses) {
            switch status {
            case .available: return tip
            case .invalidated: continue
            case .pending: if priority == .ordered { return nil }
            }
        }
        return nil
    }
}
