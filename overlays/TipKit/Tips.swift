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

        public init<Value>(_ parameter: Tips.Parameter<Value>,
                           _ predicate: (PredicateExpressions.Variable<Value>)
                               -> any StandardPredicateExpression<Bool>)
        where Value: Decodable, Value: Encodable, Value: Sendable {
            let variable = PredicateExpressions.Variable<Value>()
            let expression = UncheckedExpression(value: predicate(variable))
            evaluate = {
                (try? expression.value.evaluate(PredicateBindings((variable, parameter.wrappedValue)))) ?? false
            }
        }

        var isSatisfied: Bool { evaluate() }
    }

    // Predicate expressions are immutable values that are not declared Sendable.
    private struct UncheckedExpression: @unchecked Sendable {
        let value: any PredicateExpression<Bool>
    }

    public struct Action: Identifiable, Sendable {
        public let id: String
        /// The position of the action among its tip's actions, once the tip is presented.
        public let index: Int?
        public let label: @Sendable () -> Text
        public let handler: @MainActor @Sendable () -> Void

        public init(id: String? = nil, perform handler: @escaping @MainActor @Sendable () -> Void = {},
                    _ label: @escaping @Sendable () -> Text) {
            self.id = id ?? UUID().uuidString
            self.index = nil
            self.label = label
            self.handler = handler
        }

        // Programs that were built without strict concurrency checking link to this one.
        @_disfavoredOverload
        public init(id: String? = nil, perform handler: @escaping () -> Void, _ label: @escaping @Sendable () -> Text) {
            nonisolated(unsafe) let handler = handler
            self.init(id: id, perform: { @MainActor @Sendable in handler() }, label)
        }

        @preconcurrency public init(id: String? = nil, title: some StringProtocol,
                                    perform handler: @escaping @MainActor @Sendable () -> Void = {}) {
            let title = String(title)
            self.init(id: id, perform: handler) { Text(title) }
        }

        init(id: String, index: Int?, label: @escaping @Sendable () -> Text,
             handler: @escaping @MainActor @Sendable () -> Void) {
            self.id = id
            self.index = index
            self.label = label
            self.handler = handler
        }

        public func with(index: Int) -> Action {
            Action(id: id, index: index, label: label, handler: handler)
        }
    }

    @resultBuilder public struct ActionBuilder {
        public static func buildExpression(_ value: Action) -> [Action] { [value] }
        public static func buildExpression(_ values: [Action]) -> [Action] { values }
        public static func buildBlock(_ components: [Action]...) -> [Action] { components.flatMap { $0 } }
        public static func buildFinalResult(_ component: [Action]) -> [Action] { component }
    }

    @resultBuilder public struct RuleBuilder {
        public static func buildExpression(_ value: Rule) -> [Rule] { [value] }
        public static func buildExpression(_ values: [Rule]) -> [Rule] { values }
        public static func buildBlock() -> [Rule] { [] }
        public static func buildPartialBlock(first: [Rule]) -> [Rule] { first }
        public static func buildPartialBlock(accumulated: [Rule], next: [Rule]) -> [Rule] { accumulated + next }
    }

    public struct ConfigurationOption: Sendable {
        fileprivate var store: DatastoreLocation?
        fileprivate var frequency: DisplayFrequency?

        /// The least time between the first displays of two different tips.
        public struct DisplayFrequency: Equatable, Sendable {
            private enum Unit { case hour, day, week, month }
            private let unit: Unit?

            public static var immediate: Self { Self(unit: nil) }
            public static var hourly: Self { Self(unit: .hour) }
            public static var daily: Self { Self(unit: .day) }
            public static var weekly: Self { Self(unit: .week) }
            public static var monthly: Self { Self(unit: .month) }

            func end(after start: Date) -> Date? {
                let component: Calendar.Component
                switch unit {
                case nil: return nil
                case .hour: component = .hour
                case .day: component = .day
                case .week: component = .weekOfYear
                case .month: component = .month
                }
                return Calendar.current.date(byAdding: component, value: 1, to: start)
            }
        }

        public static func displayFrequency(_ displayFrequency: DisplayFrequency) -> ConfigurationOption {
            Self(frequency: displayFrequency)
        }

        public struct DatastoreLocation: Equatable, Sendable {
            fileprivate var directory: URL?
            public static var applicationDefault: Self { Self(directory: nil) }
            public static func url(_ url: URL) -> Self { Self(directory: url) }

            /// The shared directory of an application group of the program.
            public static func groupContainer(identifier: String) throws -> Self {
                guard !identifier.isEmpty, let directory = FileManager.default
                    .containerURL(forSecurityApplicationGroupIdentifier: identifier) else {
                    throw TipKitError.noGroupContainer
                }
                return Self(directory: directory)
            }

            /// Not a public name of macOS.
            // GUESS: which application group this is on macOS is not known, so it is the application's own directory.
            @_spi(TipKitPrivate) public static var tipsGroupContainer: Self { applicationDefault }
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
        Store.shared.force { $0.showsAll = true }
    }

    // Of these four functions, the ones for single tips win over the ones for all tips, and showing wins over hiding,
    // whichever is called first.
    // QUIRK: Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_groups.swift.
    // On macOS a call after configure() applies to a tip only once something else changes its status (measured with a
    // separate probe). Here it applies at once.
    public static func hideAllTipsForTesting() {
        Store.shared.force { $0.hidesAll = true }
    }

    public static func showTipsForTesting(_ tips: [any Tip.Type]) {
        Store.shared.force { $0.shown.formUnion(tips.map { ObjectIdentifier($0) }) }
    }

    public static func hideTipsForTesting(_ tips: [any Tip.Type]) {
        Store.shared.force { $0.hidden.formUnion(tips.map { ObjectIdentifier($0) }) }
    }

    public static func configure(_ configuration: [ConfigurationOption] = []) throws {
        let custom = configuration.compactMap({ $0.store }).last?.directory
        let base = try custom ?? FileManager.default.url(for: .applicationSupportDirectory,
            in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName, isDirectory: true)
            .appendingPathComponent("TipKit", isDirectory: true)
        let frequency = configuration.compactMap({ $0.frequency }).last ?? .immediate
        try Store.shared.configure(directory: base, frequency: frequency)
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
    public typealias IgnoresDisplayFrequency = Tips.IgnoresDisplayFrequency
    public typealias Parameter = Tips.Parameter

    public var id: String { String(describing: Self.self) }
    /// Not a public name of macOS, where a tip without a title does not compile.
    // GUESS: the value.
    @_spi(TipKitPrivate) public var title: Text { Text(verbatim: "") }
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
    let tip: any Tip

    public init(_ tip: some Tip) { self.init(erasing: tip) }
    public init(erasing tip: some Tip) { self.tip = (tip as? AnyTip)?.tip ?? tip }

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
    static let noGroupContainer = TipKitError(message: "The application group has no container.")
    public static let tipsDatastoreAlreadyConfigured = TipKitError(message: "The tips datastore is already configured.")

    public static func ~= (lhs: TipKitError, rhs: any Error) -> Bool {
        rhs as? TipKitError == lhs
    }
}
