// Copyright (C) 2026 Lubos Dolezel
//
// Darling: the evaluator of Calendar.RecurrenceRule over this overlay's Calendar. Same rule semantics as swift-foundation's
// Calendar_Recurrence.swift (RFC 5545 expansion per period of the frequency, then BYSETPOS), written over
// Calendar.date(byAdding:), dateInterval(of:for:), range(of:in:for:) and nextDate(after:matching:...). Not part of
// swift-foundation. See DARLING-CHANGES.md.
//
// Inference: a day of the month that a month lacks (the 31st, with a start on the 31st) is skipped under .strict,
// moves to the last day under .previousTimePreservingSmallerComponents and to the first of the next month otherwise;
// that applies only when the rule has no weekday, day-of-year or week restriction. The start date is always the first
// result, even when the rule does not match it.

import Foundation

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension DatesByRecurring {
    struct Iterator: IteratorProtocol {
        let parent: DatesByRecurring
        private var started = false
        private var period = 0
        private var emitted = 0
        private var buffer: [Date] = []
        private var bufferIndex = 0
        private var emptyRun = 0
        private var finished = false

        // A rule that matches nothing (Feb 30) must not loop forever.
        private static let emptyPeriodLimit = 1000

        init(parent: DatesByRecurring) { self.parent = parent }

        private var rule: Calendar.RecurrenceRule { parent.recurrence }

        mutating func next() -> Date? {
            while !finished {
                if !started {
                    started = true
                    if let date = accept(parent.start, isStart: true) { return date }
                    continue
                }
                if bufferIndex < buffer.count {
                    let date = buffer[bufferIndex]
                    bufferIndex += 1
                    if let result = accept(date, isStart: false) { return result }
                    continue
                }
                guard fillNextPeriod() else { finished = true; break }
            }
            return nil
        }

        /// Applies the end, the occurrence count and the requested range. Returns nil to skip the date; sets `finished` to stop.
        private mutating func accept(_ date: Date, isStart: Bool) -> Date? {
            if case let count? = rule.end.occurrences, emitted >= count { finished = true; return nil }
            if let end = rule.end.date, date > end { finished = true; return nil }
            if let upper = parent.upperBound, parent.upperInclusive ? date > upper : date >= upper { finished = true; return nil }
            emitted += 1
            if let lower = parent.lowerBound, date < lower { return nil }
            return date
        }

        private var unit: Calendar.Component {
            switch rule.frequency {
            case .minutely: return .minute
            case .hourly: return .hour
            case .daily: return .day
            case .weekly: return .weekOfYear
            case .monthly: return .month
            case .yearly: return .year
            }
        }

        private mutating func fillNextPeriod() -> Bool {
            buffer = []
            bufferIndex = 0
            let calendar = rule.calendar
            let step = Swift.max(rule.interval, 1)
            while buffer.isEmpty {
                guard emptyRun < Self.emptyPeriodLimit,
                      let anchor = calendar.date(byAdding: unit, value: period * step, to: parent.start),
                      let scope = calendar.dateInterval(of: unit, for: anchor) else { return false }
                period += 1
                if let end = rule.end.date, scope.start > end { return false }
                if let upper = parent.upperBound, scope.start > upper { return false }
                buffer = candidates(anchor: anchor, scope: scope).filter { $0 > parent.start }
                emptyRun = buffer.isEmpty ? emptyRun + 1 : 0
            }
            return true
        }

        private static func weekdayNumber(_ weekday: Locale.Weekday) -> Int {
            switch weekday {
            case .sunday: return 1
            case .monday: return 2
            case .tuesday: return 3
            case .wednesday: return 4
            case .thursday: return 5
            case .friday: return 6
            case .saturday: return 7
            @unknown default: return 1
            }
        }

        private func candidates(anchor: Date, scope: DateInterval) -> [Date] {
            let calendar = rule.calendar
            let startParts = calendar.dateComponents([.hour, .minute, .second, .day, .month, .weekday], from: parent.start)
            let startMonth = calendar.component(.month, from: parent.start)
            let freq = rule.frequency
            let daily = freq == .daily || freq == .weekly || freq == .monthly || freq == .yearly

            let monthFilter = rule.months
            let dayConstrained = !(rule.daysOfTheMonth.isEmpty && rule.daysOfTheYear.isEmpty && rule.weekdays.isEmpty && rule.weeks.isEmpty)
            let impliedDay = !dayConstrained && (freq == .monthly || freq == .yearly)
            let impliedMonth = impliedDay && freq == .yearly && monthFilter.isEmpty
            let impliedWeekday = !dayConstrained && freq == .weekly
            let weeksWithoutWeekdays = !rule.weeks.isEmpty && rule.weekdays.isEmpty

            // Days of the scope (the anchor's day when the frequency is below a day).
            var days: [Date] = []
            if daily {
                var day = calendar.startOfDay(for: scope.start)
                while day < scope.end {
                    days.append(day)
                    guard let next = calendar.date(byAdding: .day, value: 1, to: day), next > day else { break }
                    day = next
                }
            } else {
                days = [calendar.startOfDay(for: anchor)]
            }

            let monthScope = (freq == .monthly || !monthFilter.isEmpty) ? Component.month : Component.year
            var chosen: [Date] = []
            var overflow: [Date] = []
            for day in days {
                let parts = calendar.dateComponents([.month, .day, .weekday, .weekOfYear], from: day)
                let dayOfYear = calendar.ordinality(of: .day, in: .year, for: day) ?? 0
                let monthRange = calendar.range(of: .day, in: .month, for: day) ?? 1..<29
                let yearDays = calendar.range(of: .day, in: .year, for: day) ?? 1..<366
                let month = parts.month ?? 1, dom = parts.day ?? 1, weekday = parts.weekday ?? 1

                if !monthFilter.isEmpty {
                    let isLeap = calendar.dateComponents([.month], from: day).isLeapMonth ?? false
                    guard monthFilter.contains(where: { $0.index == month && ($0.isLeap == isLeap || !$0.isLeap) }) else { continue }
                }
                if impliedMonth, month != startMonth { continue }
                if !rule.daysOfTheMonth.isEmpty {
                    let normalized = rule.daysOfTheMonth.map { $0 < 0 ? monthRange.count + 1 + $0 : $0 }
                    guard normalized.contains(dom) else { continue }
                }
                if impliedDay, dom != startParts.day { continue }
                if !rule.daysOfTheYear.isEmpty {
                    let normalized = rule.daysOfTheYear.map { $0 < 0 ? yearDays.count + 1 + $0 : $0 }
                    guard normalized.contains(dayOfYear) else { continue }
                }
                if !rule.weeks.isEmpty {
                    let weeksInYear = calendar.range(of: .weekOfYear, in: .year, for: day)?.count ?? 52
                    let normalized = rule.weeks.map { $0 < 0 ? weeksInYear + 1 + $0 : $0 }
                    guard normalized.contains(parts.weekOfYear ?? 0) else { continue }
                }
                if weeksWithoutWeekdays, weekday != startParts.weekday { continue }
                if impliedWeekday, weekday != startParts.weekday { continue }
                if !rule.weekdays.isEmpty {
                    let scopeRange = calendar.range(of: .day, in: monthScope, for: day) ?? 1..<2
                    let indexInScope = (monthScope == .month ? dom : dayOfYear)
                    let nth = (indexInScope - 1) / 7 + 1
                    let nthFromEnd = (scopeRange.count - indexInScope) / 7 + 1
                    let matches = rule.weekdays.contains { entry in
                        switch entry {
                        case .every(let wd): return Self.weekdayNumber(wd) == weekday
                        case .nth(let n, let wd):
                            guard Self.weekdayNumber(wd) == weekday else { return false }
                            return n > 0 ? n == nth : -n == nthFromEnd
                        }
                    }
                    guard matches else { continue }
                }
                chosen.append(day)
            }

            // Days a month lacks (see the header comment).
            if (freq == .monthly || freq == .yearly), rule.weekdays.isEmpty, rule.daysOfTheYear.isEmpty, rule.weeks.isEmpty {
                let wanted = !rule.daysOfTheMonth.isEmpty ? rule.daysOfTheMonth.filter { $0 > 0 } : (impliedDay ? [startParts.day ?? 1] : [])
                var month = calendar.startOfDay(for: scope.start)
                while month < scope.end {
                    let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 28
                    let mnum = calendar.component(.month, from: month)
                    let monthAllowed = (monthFilter.isEmpty || monthFilter.contains { $0.index == mnum }) && (!impliedMonth || mnum == startMonth)
                    if monthAllowed, let monthStart = calendar.dateInterval(of: .month, for: month)?.start {
                        for n in wanted where n > count {
                            switch rule.matchingPolicy {
                            case .strict: break
                            case .previousTimePreservingSmallerComponents:
                                if let d = calendar.date(byAdding: .day, value: count - 1, to: monthStart) { overflow.append(d) }
                            default:
                                if let next = calendar.dateInterval(of: .month, for: monthStart)?.end { overflow.append(next) }
                            }
                        }
                    }
                    guard let nextMonth = calendar.dateInterval(of: .month, for: month)?.end, nextMonth > month else { break }
                    month = nextMonth
                }
            }
            chosen.append(contentsOf: overflow)

            let hours: [Int] = daily ? (rule.hours.isEmpty ? [startParts.hour ?? 0] : rule.hours)
                : [calendar.component(.hour, from: anchor)]
            let minutes: [Int]
            switch freq {
            case .minutely: minutes = [calendar.component(.minute, from: anchor)]
            default: minutes = rule.minutes.isEmpty ? [startParts.minute ?? 0] : rule.minutes
            }
            let seconds = rule.seconds.isEmpty ? [startParts.second ?? 0] : rule.seconds
            // Below a day, hours and minutes of the rule restrict the anchor.
            if !daily {
                if !rule.hours.isEmpty, !rule.hours.contains(hours[0]) { return [] }
                if freq == .minutely, !rule.minutes.isEmpty, !rule.minutes.contains(minutes[0]) { return [] }
            }

            var dates: [Date] = []
            for day in chosen {
                let ymd = calendar.dateComponents([.era, .year, .month, .day], from: day)
                for hour in hours {
                    for minute in minutes {
                        for second in seconds {
                            var components = ymd
                            components.hour = hour
                            components.minute = minute
                            components.second = second
                            let before = day.addingTimeInterval(-1)
                            if let date = calendar.nextDate(after: before, matching: components, matchingPolicy: rule.matchingPolicy,
                                                            repeatedTimePolicy: rule.repeatedTimePolicy, direction: .forward) {
                                dates.append(date)
                            }
                        }
                    }
                }
            }
            dates = Array(Set(dates)).sorted()

            if !rule.setPositions.isEmpty {
                dates = rule.setPositions.compactMap { position in
                    let index = position > 0 ? position - 1 : dates.count + position
                    return dates.indices.contains(index) ? dates[index] : nil
                }
                dates = Array(Set(dates)).sorted()
            }
            return dates
        }

        private typealias Component = Calendar.Component
    }
}
