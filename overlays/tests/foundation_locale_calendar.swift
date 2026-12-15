// Copyright (C) 2026 Lubos Dolezel
//
// Locale.Components, the macOS 26 calendar identifiers and Calendar.RecurrenceRule.

import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if ok { print("ok \(what)") } else { print("FAIL \(what)"); failures += 1 }
}

var components = Locale.Components(identifier: "de_DE@calendar=gregorian;collation=phonebook")
check(components.languageComponents.languageCode == "de", "Components language")
check(components.languageComponents.region == "DE", "Components region")
check(components.calendar == .gregorian, "Components calendar keyword")
components.hourCycle = .zeroToTwentyThree
let locale = Locale(components: components)
check(locale.identifier.hasPrefix("de_DE"), "Locale(components:) identifier \(locale.identifier)")
let data = try JSONEncoder().encode(components)
let decoded = try JSONDecoder().decode(Locale.Components.self, from: data)
// swift-foundation's Collation lowercases its normalized identifier in init(_:) but capitalizes it when decoding, so a
// decoded collation is never == to the original (upstream behaviour, not a Darling defect). Compare the rest, and the
// collation by its identifier.
var withoutCollation = components
withoutCollation.collation = nil
var decodedWithoutCollation = decoded
decodedWithoutCollation.collation = nil
check(decodedWithoutCollation == withoutCollation, "Components Codable round trip")
check(decoded.collation?.identifier == "phonebook", "Components Codable collation identifier \(decoded.collation?.identifier ?? "nil")")

check(Calendar.Identifier.bangla.debugDescription == "bangla", "Calendar.Identifier.bangla")
check(Calendar.Identifier.vietnamese != Calendar.Identifier.dangi, "Calendar.Identifier cases differ")
let id = try JSONEncoder().encode([Calendar.Identifier.gregorian])
check((try JSONDecoder().decode([Calendar.Identifier].self, from: id)) == [.gregorian], "Calendar.Identifier Codable")

var utc = Calendar(identifier: .gregorian)
utc.timeZone = TimeZone(identifier: "UTC")!
let rule = Calendar.RecurrenceRule.daily(calendar: utc, interval: 2, end: .afterOccurrences(3))
let start = Date(timeIntervalSince1970: 1_700_000_000)
let dates = Array(rule.recurrences(of: start))
check(dates.count == 3, "recurrences count \(dates.count)")
check(dates.count == 3 && dates[1].timeIntervalSince(dates[0]) == 2 * 86400, "recurrences interval")
check(rule.frequency == .daily && rule.interval == 2 && rule.end.occurrences == 3, "RecurrenceRule properties")
let encoded = try JSONEncoder().encode(rule)
check((try JSONDecoder().decode(Calendar.RecurrenceRule.self, from: encoded)) == rule, "RecurrenceRule Codable round trip")
let monthly = Calendar.RecurrenceRule.monthly(calendar: utc, end: .afterDate(start.addingTimeInterval(86400 * 100)))
check(Array(monthly.recurrences(of: start)).count == 4, "monthly end date")
check(Calendar.RecurrenceRule.Weekday.every(.monday) != Calendar.RecurrenceRule.Weekday.nth(1, .monday), "Weekday cases")

// Weekly on Monday and Wednesday: start is `start`; every result is a Monday or Wednesday after it.
let weekly = Calendar.RecurrenceRule.weekly(calendar: utc, end: .afterOccurrences(5), weekdays: [.every(.monday), .every(.wednesday)])
let weeklyDates = Array(weekly.recurrences(of: start))
check(weeklyDates.count == 5 && weeklyDates[0] == start, "weekly Mon/Wed count \(weeklyDates.count)")
check(weeklyDates.dropFirst().allSatisfy { [2, 4].contains(utc.component(.weekday, from: $0)) }, "weekly Mon/Wed weekdays")
// Monthly on the 31st from a month-end start: the skipped months use the policy, no trap.
let jan31 = utc.date(from: DateComponents(year: 2024, month: 1, day: 31, hour: 9))!
let monthEnd = Calendar.RecurrenceRule.monthly(calendar: utc, end: .afterOccurrences(4), matchingPolicy: .strict)
let monthEndDates = Array(monthEnd.recurrences(of: jan31))
check(monthEndDates.count == 4 && utc.component(.day, from: monthEndDates[1]) == 31, "monthly from the 31st, strict: \(monthEndDates)")
// Daily at two hours.
let twice = Calendar.RecurrenceRule.daily(calendar: utc, end: .afterOccurrences(4), hours: [9, 17])
let twiceDates = Array(twice.recurrences(of: jan31))
check(twiceDates.count == 4 && utc.component(.hour, from: twiceDates[1]) == 17, "daily at 9 and 17")

exit(failures == 0 ? 0 : 1)
