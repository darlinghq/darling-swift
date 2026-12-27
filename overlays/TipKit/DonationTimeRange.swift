// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

extension Tips {
    /// A length of time before now.
    public struct DonationTimeRange: Codable, Hashable, Sendable {
        private let seconds: TimeInterval

        private init(_ count: Int, _ unit: TimeInterval) { seconds = TimeInterval(count) * unit }

        public static var minute: DonationTimeRange { minutes(1) }
        public static var hour: DonationTimeRange { hours(1) }
        public static var day: DonationTimeRange { days(1) }
        public static var week: DonationTimeRange { weeks(1) }

        public static func minutes(_ count: Int) -> DonationTimeRange { DonationTimeRange(count, 60) }
        public static func hours(_ count: Int) -> DonationTimeRange { DonationTimeRange(count, 3600) }
        // GUESS: a day is 24 hours, also when the clocks change.
        public static func days(_ count: Int) -> DonationTimeRange { DonationTimeRange(count, 86400) }
        public static func weeks(_ count: Int) -> DonationTimeRange { DonationTimeRange(count, 7 * 86400) }

        // QUIRK: on macOS the status of a tip does not change when a donation leaves the range, but at the next change of
        // the datastore. Here a status that is read then is right, and the updates wait for that change, too.
        // Tier 2 (black-box), macOS 26.7.3.
        // QUIRK: a range of zero or less contains no donation. Tier 2 (black-box), macOS 26.7.3, overlays/tests/tipkit_groups.swift.
        func contains(_ date: Date) -> Bool { seconds > 0 && -date.timeIntervalSinceNow <= seconds }
    }
}

extension Sequence {
    /// The donations made in the given range of time before now.
    public func donatedWithin<DonationInfo>(_ range: Tips.DonationTimeRange) -> [Tips.Event<DonationInfo>.Donation]
    where Element == Tips.Event<DonationInfo>.Donation {
        filter { range.contains($0.date) }
    }
}

extension PredicateExpressions {
    /// donatedWithin(_:) inside an event rule.
    public struct DonatedWithin<DonationInfo, Donations>: EventPredicateExpression, Sendable
    where DonationInfo: Decodable, DonationInfo: Encodable, DonationInfo: Sendable,
          Donations: Sendable, Donations: EventPredicateExpression,
          Donations.Output == [Tips.Event<DonationInfo>.Donation] {
        public typealias Output = [Tips.Event<DonationInfo>.Donation]

        let donations: Donations
        let range: Tips.DonationTimeRange

        public func evaluate(_ bindings: PredicateBindings) throws -> Output {
            try donations.evaluate(bindings).donatedWithin(range)
        }
    }

    public static func build_donatedWithin<DonationInfo, Donations>(
        _ donations: Donations, _ range: Tips.DonationTimeRange
    ) -> DonatedWithin<DonationInfo, Donations>
    where DonationInfo: Decodable, DonationInfo: Encodable, DonationInfo: Sendable,
          Donations: Sendable, Donations: EventPredicateExpression,
          Donations.Output == [Tips.Event<DonationInfo>.Donation] {
        DonatedWithin(donations: donations, range: range)
    }
}
