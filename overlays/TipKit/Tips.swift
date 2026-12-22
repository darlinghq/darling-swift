// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import SwiftUI

@frozen public enum Tips {
    public enum Status: Hashable, Sendable {
        case pending
        case available
        case invalidated(InvalidationReason)
    }

    public enum InvalidationReason: Hashable, Sendable, Codable {
        case actionPerformed
        case displayCountExceeded
        case displayDurationExceeded
        case tipClosed
    }

    public struct Rule: Sendable {
        public enum CompoundOperation: Sendable {
            case disjunction
            case conjunction
        }

        private let evaluate: @Sendable () -> Bool

        public init(_ operation: CompoundOperation, _ rules: [Rule]) {
            evaluate = {
                switch operation {
                case .disjunction: return rules.contains(where: { $0.isSatisfied })
                case .conjunction: return rules.allSatisfy { $0.isSatisfied }
                }
            }
        }

        public init<Donation>(_ event: Tips.Event<Donation>,
                              _ eventBuilder: (PredicateExpressions.Variable<Tips.Event<Donation>>)
                                  -> any EventPredicateExpression<Bool>)
        where Donation: Decodable, Donation: Encodable, Donation: Sendable {
            let variable = PredicateExpressions.Variable<Tips.Event<Donation>>()
            let expression = UncheckedExpression(value: eventBuilder(variable))
            evaluate = {
                // A rule that throws (for example on a missing value) is not satisfied.
                (try? expression.value.evaluate(PredicateBindings((variable, event)))) ?? false
            }
        }

        var isSatisfied: Bool { evaluate() }
    }

    // Predicate expressions are immutable values that are not declared Sendable.
    private struct UncheckedExpression: @unchecked Sendable {
        let value: any PredicateExpression<Bool>
    }

    public struct Action: Identifiable {
        public let id: String
        public let label: @Sendable () -> Text
        public let handler: @MainActor @Sendable () -> Void

        public init(id: String? = nil, perform handler: @escaping @MainActor @Sendable () -> Void = {},
                    _ label: @escaping @Sendable () -> Text) {
            self.id = id ?? UUID().uuidString
            self.label = label
            self.handler = handler
        }
    }

    @resultBuilder public enum ActionBuilder {
        public static func buildExpression(_ value: Action) -> [Action] { [value] }
        public static func buildExpression(_ values: [Action]) -> [Action] { values }
        public static func buildBlock(_ components: [Action]...) -> [Action] { components.flatMap { $0 } }
    }

    @resultBuilder public enum RuleBuilder {
        public static func buildExpression(_ value: Rule) -> [Rule] { [value] }
        public static func buildExpression(_ values: [Rule]) -> [Rule] { values }
        public static func buildBlock(_ components: [Rule]...) -> [Rule] { components.flatMap { $0 } }
    }

    public struct ConfigurationOption: Sendable {
        fileprivate let store: DatastoreLocation
        public struct DatastoreLocation: Equatable, Sendable {
            fileprivate var directory: URL?
            public static var applicationDefault: Self { Self(directory: nil) }
            public static func url(_ url: URL) -> Self { Self(directory: url) }
        }

        public static func datastoreLocation(_ storeLocation: DatastoreLocation) -> ConfigurationOption {
            Self(store: storeLocation)
        }
    }

    /// Call before configure().
    public static func resetDatastore() throws {
        try Store.shared.reset()
    }

    public static func showAllTipsForTesting() {
        Store.shared.showAll()
    }

    public static func configure(_ configuration: [ConfigurationOption] = []) throws {
        let custom = configuration.last?.store.directory
        let base = try custom ?? FileManager.default.url(for: .applicationSupportDirectory,
            in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName, isDirectory: true)
            .appendingPathComponent("TipKit", isDirectory: true)
        try Store.shared.configure(directory: base)
    }
}

@_typeEraser(AnyTip)
public protocol Tip: Identifiable, Sendable {
    var id: String { get }
    var title: Text { get }
    var message: Text? { get }
    var image: Image? { get }
    @Tips.ActionBuilder var actions: [Action] { get }
    @Tips.RuleBuilder var rules: [Rule] { get }
    @Tips.OptionsBuilder var options: [any TipOption] { get }
}

extension Tip {
    public typealias Status = Tips.Status
    public typealias InvalidationReason = Tips.InvalidationReason
    public typealias Rule = Tips.Rule
    public typealias Action = Tips.Action
    public typealias Event = Tips.Event
    public typealias Option = TipOption
    public typealias MaxDisplayCount = Tips.MaxDisplayCount

    public var id: String { String(describing: Self.self) }
    public var message: Text? { nil }
    public var image: Image? { nil }
    public var actions: [Action] { [] }
    public var rules: [Rule] { [] }
    public var options: [any TipOption] { [] }

    public var status: Status {
        Store.shared.status(self)
    }

    public var shouldDisplay: Bool { status == .available }

    public var statusUpdates: AsyncStream<Status> {
        Store.shared.updates(self)
    }

    public var shouldDisplayUpdates: AsyncMapSequence<AsyncStream<Status>, Bool> {
        statusUpdates.map { $0 == .available }
    }

    public func invalidate(reason: InvalidationReason) {
        Store.shared.invalidate(id, reason: reason)
    }
}

public struct AnyTip: Tip {
    private let tip: any Tip

    public init(erasing tip: some Tip) { self.tip = tip }

    public var id: String { tip.id }
    public var title: Text { tip.title }
    public var message: Text? { tip.message }
    public var image: Image? { tip.image }
    public var actions: [Action] { tip.actions }
    public var rules: [Rule] { tip.rules }
    public var options: [any TipOption] { tip.options }
}

public struct TipKitError: Error, LocalizedError, Hashable {
    private let message: String
    public var description: String { message }
    public var errorDescription: String? { message }
    public static let tipsDatastoreAlreadyConfigured = TipKitError(message: "The tips datastore is already configured.")

    public static func ~= (lhs: TipKitError, rhs: any Error) -> Bool {
        rhs as? TipKitError == lhs
    }
}
