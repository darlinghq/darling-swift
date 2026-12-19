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
let monthlyDates = Array(monthly.recurrences(of: start))
check(monthlyDates.count == 4, "monthly end date \(monthlyDates)")
check(Calendar.RecurrenceRule.Weekday.every(.monday) != Calendar.RecurrenceRule.Weekday.nth(1, .monday), "Weekday cases")

// Weekly on Monday and Wednesday from a Tuesday: the start is not a match, so the first result is the Wednesday after
// it (swift-foundation keeps only expanded dates >= start). The rule cases of swift-foundation's own tests are in
// foundation_recurrence_rules.swift.
let weekly = Calendar.RecurrenceRule.weekly(calendar: utc, end: .afterOccurrences(5), weekdays: [.every(.monday), .every(.wednesday)])
let weeklyDates = Array(weekly.recurrences(of: start))
check(utc.component(.weekday, from: start) == 3, "start is a Tuesday")
check(weeklyDates.count == 5 && weeklyDates[0] == utc.date(byAdding: .day, value: 1, to: start), "weekly Mon/Wed first result \(weeklyDates.first.map { "\($0)" } ?? "none")")
check(weeklyDates.allSatisfy { [2, 4].contains(utc.component(.weekday, from: $0)) }, "weekly Mon/Wed weekdays")

// Leap months come from ICU: the Chinese calendar had a leap second month from 2023-03-22 to 2023-04-19.
var chinese = Calendar(identifier: .chinese)
chinese.timeZone = TimeZone(identifier: "UTC")!
let leapDate = Date(timeIntervalSince1970: 1680307200) // 2023-04-01T00:00:00Z
check(chinese.dateComponents([.month, .isLeapMonth], from: leapDate).isLeapMonth == true, "Chinese leap month")
check(chinese.dateComponents([.month, .isLeapMonth], from: Date(timeIntervalSince1970: 1672531200)).isLeapMonth == false, "Chinese non-leap month")
check(utc.dateComponents([.month, .isLeapMonth], from: leapDate).isLeapMonth == false, "Gregorian is never a leap month")

// DateComponents compares isLeapMonth nil and false as equal (swift-foundation's ==), and hashes them alike.
var withLeap = DateComponents(month: 1)
withLeap.isLeapMonth = false
check(withLeap == DateComponents(month: 1) && withLeap.hashValue == DateComponents(month: 1).hashValue, "DateComponents isLeapMonth nil == false")
withLeap.isLeapMonth = true
check(withLeap != DateComponents(month: 1), "DateComponents isLeapMonth true differs")

if #available(macOS 26.0, *) {
    var repeated = DateComponents(month: 1)
    repeated.isRepeatedDay = true
    check(repeated != DateComponents(month: 1), "DateComponents isRepeatedDay true differs from nil")
    var notRepeated = DateComponents(month: 1)
    notRepeated.isRepeatedDay = false
    check(repeated != notRepeated && notRepeated != DateComponents(month: 1), "DateComponents isRepeatedDay differs when only it differs")
}

exit(failures == 0 ? 0 : 1)
