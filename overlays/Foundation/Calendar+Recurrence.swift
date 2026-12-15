// Copyright (C) 2026 Lubos Dolezel
//
// Darling: what swift-foundation's RecurrenceRule.swift needs from Calendar and does not find in the Swift 5.4 overlay.
// Not part of swift-foundation. See DARLING-CHANGES.md.

import Foundation

// The integer codes swift-foundation encodes (FoundationEssentials/Calendar/Calendar.swift).
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
extension Calendar.MatchingPolicy: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        switch try container.decode(Int.self) {
        case 0: self = .nextTime
        case 1: self = .nextTimePreservingSmallerComponents
        case 2: self = .previousTimePreservingSmallerComponents
        case 3: self = .strict
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown MatchingPolicy"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .nextTime: try container.encode(0)
        case .nextTimePreservingSmallerComponents: try container.encode(1)
        case .previousTimePreservingSmallerComponents: try container.encode(2)
        case .strict: try container.encode(3)
        }
    }
}

@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
extension Calendar.RepeatedTimePolicy: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        switch try container.decode(Int.self) {
        case 0: self = .first
        case 1: self = .last
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown RepeatedTimePolicy"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .first: try container.encode(0)
        case .last: try container.encode(1)
        }
    }
}

/// The sequence that `Calendar.RecurrenceRule.recurrences(of:in:)` returns. swift-foundation's evaluator
/// (Calendar_Recurrence.swift) is built on its own Calendar's date enumeration, which this overlay's Calendar does not
/// have, so this one only evaluates the frequency, interval and end of a rule: a start date plus n intervals of the
/// frequency's unit. A rule that also restricts months, weeks, days, weekdays, hours, minutes, seconds or set positions
/// is refused with a precondition failure rather than answered wrongly.
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
struct DatesByRecurring: Sequence, @unchecked Sendable {
    let start: Date
    let recurrence: Calendar.RecurrenceRule
    let lowerBound: Date?
    let upperBound: Date?
    let upperInclusive: Bool

    init(start: Date, recurrence: Calendar.RecurrenceRule, range: Range<Date>?) {
        self.init(start: start, recurrence: recurrence, lower: range?.lowerBound, upper: range?.upperBound, inclusive: false)
    }
    init(start: Date, recurrence: Calendar.RecurrenceRule, range: PartialRangeThrough<Date>) {
        self.init(start: start, recurrence: recurrence, lower: nil, upper: range.upperBound, inclusive: true)
    }
    init(start: Date, recurrence: Calendar.RecurrenceRule, range: PartialRangeUpTo<Date>) {
        self.init(start: start, recurrence: recurrence, lower: nil, upper: range.upperBound, inclusive: false)
    }
    init(start: Date, recurrence: Calendar.RecurrenceRule, range: PartialRangeFrom<Date>) {
        self.init(start: start, recurrence: recurrence, lower: range.lowerBound, upper: nil, inclusive: false)
    }
    init(start: Date, recurrence: Calendar.RecurrenceRule, range: ClosedRange<Date>) {
        self.init(start: start, recurrence: recurrence, lower: range.lowerBound, upper: range.upperBound, inclusive: true)
    }
    private init(start: Date, recurrence: Calendar.RecurrenceRule, lower: Date?, upper: Date?, inclusive: Bool) {
        precondition(recurrence.months.isEmpty && recurrence.weeks.isEmpty && recurrence.daysOfTheYear.isEmpty
            && recurrence.daysOfTheMonth.isEmpty && recurrence.weekdays.isEmpty && recurrence.hours.isEmpty
            && recurrence.minutes.isEmpty && recurrence.seconds.isEmpty && recurrence.setPositions.isEmpty,
            "Calendar.RecurrenceRule.recurrences(of:in:) is not implemented for rules that restrict months, weeks, days, weekdays, hours, minutes, seconds or set positions")
        self.start = start
        self.recurrence = recurrence
        self.lowerBound = lower
        self.upperBound = upper
        self.upperInclusive = inclusive
    }

    struct Iterator: IteratorProtocol {
        let parent: DatesByRecurring
        var index = 0
        var finished = false

        mutating func next() -> Date? {
            let rule = parent.recurrence
            let unit: Calendar.Component
            switch rule.frequency {
            case .minutely: unit = .minute
            case .hourly: unit = .hour
            case .daily: unit = .day
            case .weekly: unit = .weekOfYear
            case .monthly: unit = .month
            case .yearly: unit = .year
            }
            while !finished {
                if case let count? = rule.end.occurrences, index >= count { finished = true; break }
                guard let date = rule.calendar.date(byAdding: unit, value: index * Swift.max(rule.interval, 1), to: parent.start) else {
                    finished = true; break
                }
                index += 1
                if let end = rule.end.date, date > end { finished = true; break }
                if let upper = parent.upperBound, parent.upperInclusive ? date > upper : date >= upper { finished = true; break }
                if let lower = parent.lowerBound, date < lower { continue }
                return date
            }
            return nil
        }
    }

    func makeIterator() -> Iterator { Iterator(parent: self) }
}

// What Locale.Components (Locale+Components.swift) needs from Calendar.Identifier and TimeZone.
extension Calendar.Identifier: Codable {
    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        for candidate in Calendar._allIdentifiers where Calendar._names(candidate).apple == value || candidate.cldrIdentifier == value {
            self = candidate
            return
        }
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown Calendar.Identifier \(value)"))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(cldrIdentifier)
    }
}

extension Calendar.Identifier {
    package static let legacyKeywordKey = ICULegacyKey("calendar")
}

extension TimeZone {
    package static let legacyKeywordKey = ICULegacyKey("timezone")
}
