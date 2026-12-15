//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2024 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//
//
// Darling: cases of swift-foundation's GregorianCalendarRecurrenceRuleTests (swift-6.3.3-RELEASE), without the Swift
// Testing macros, run against Calendar.RecurrenceRule over this overlay's Calendar.

import Foundation

var failures = 0
enum Issue { static func record(_ message: String, line: Int = #line) { print("FAIL line \(line) \(message)"); failures += 1 } }
func expect(_ ok: Bool, _ what: String = "", line: Int = #line) {
    if !ok { print("FAIL line \(line) \(what)"); failures += 1 }
}

func expectEqual(_ actual: Date?, _ expected: Date, line: Int = #line) {
    if actual != expected { print("FAIL line \(line) actual \(actual.map { "\($0.timeIntervalSince1970)" } ?? "nil") expected \(expected.timeIntervalSince1970)"); failures += 1 }
}

var gregorian: Calendar = {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = .gmt
    return gregorian
}()

    func weeklyRecurrenceWithDaysOfWeek() {
        let start = Date(timeIntervalSince1970: 1285027200.0) // 2010-09-21T00:00:00-0000
        let end   = Date(timeIntervalSince1970: 1287619200.0) // 2010-10-21T00:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .weekly)
        rule.weekdays = [.every(.monday), .every(.friday)]
        
        let eventStart = Date(timeIntervalSince1970: 1285077600.0) // 2010-09-21T14:00:00-0000
        let results = Array(rule.recurrences(of: eventStart, in: start..<end))
        
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1285336800.0), // 2010-09-24T14:00:00-0000
            Date(timeIntervalSince1970: 1285596000.0), // 2010-09-27T14:00:00-0000
            Date(timeIntervalSince1970: 1285941600.0), // 2010-10-01T14:00:00-0000
            Date(timeIntervalSince1970: 1286200800.0), // 2010-10-04T14:00:00-0000
            Date(timeIntervalSince1970: 1286546400.0), // 2010-10-08T14:00:00-0000
            Date(timeIntervalSince1970: 1286805600.0), // 2010-10-11T14:00:00-0000
            Date(timeIntervalSince1970: 1287151200.0), // 2010-10-15T14:00:00-0000
            Date(timeIntervalSince1970: 1287410400.0), // 2010-10-18T14:00:00-0000
        ]
        
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func weeklyRecurrenceWithDaysOfWeekAndMonth() {
        let start = Date(timeIntervalSince1970: 1285027200.0) // 2010-09-21T00:00:00-0000
        let end   = Date(timeIntervalSince1970: 1287619200.0) // 2010-10-21T00:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .weekly)
        rule.months = [9]
        rule.weekdays = [.every(.monday), .every(.friday)]
        
        let eventStart = Date(timeIntervalSince1970: 1285077600.0) // 2010-09-21T14:00:00-0000
        let results = Array(rule.recurrences(of: eventStart, in: start..<end))
        
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1285336800.0), // 2010-09-24T14:00:00-0000
            Date(timeIntervalSince1970: 1285596000.0), // 2010-09-27T14:00:00-0000
        ]
        
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func weeklyRecurrenceWithDaysOfWeekAndSetPositions() {
        let start = Date(timeIntervalSince1970: 1285027200.0) // 2010-09-21T00:00:00-0000
        let end   = Date(timeIntervalSince1970: 1287619200.0) // 2010-10-21T00:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .weekly)
        rule.setPositions = [-1]
        rule.weekdays = [.every(.monday), .every(.friday)]
        
        let eventStart = Date(timeIntervalSince1970: 1285077600.0) // 2010-09-21T14:00:00-0000
        let results = Array(rule.recurrences(of: eventStart, in: start..<end))
        
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1285336800.0), // 2010-09-24T14:00:00-0000
            Date(timeIntervalSince1970: 1285941600.0), // 2010-10-01T14:00:00-0000
            Date(timeIntervalSince1970: 1286546400.0), // 2010-10-08T14:00:00-0000
            Date(timeIntervalSince1970: 1287151200.0), // 2010-10-15T14:00:00-0000
        ]
        
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func monthlyRecurrenceWithWeekdays() {
        // Find the first monday and last friday of each month for a given range
        let start = Date(timeIntervalSince1970: 1641045600.0) // 2022-01-01T14:00:00-0000
        let end   = Date(timeIntervalSince1970: 1677679200.0) // 2023-03-01T14:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .monthly)
        rule.end = .afterDate(end)
        rule.weekdays = [.nth(1, .monday), .nth(-1, .friday)]
        
        let results = Array(rule.recurrences(of: start))
        
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1641218400.0), // 2022-01-03T14:00:00-0000
            Date(timeIntervalSince1970: 1643378400.0), // 2022-01-28T14:00:00-0000
            Date(timeIntervalSince1970: 1644242400.0), // 2022-02-07T14:00:00-0000
            Date(timeIntervalSince1970: 1645797600.0), // 2022-02-25T14:00:00-0000
            Date(timeIntervalSince1970: 1646661600.0), // 2022-03-07T14:00:00-0000
            Date(timeIntervalSince1970: 1648216800.0), // 2022-03-25T14:00:00-0000
            Date(timeIntervalSince1970: 1649080800.0), // 2022-04-04T14:00:00-0000
            Date(timeIntervalSince1970: 1651240800.0), // 2022-04-29T14:00:00-0000
            Date(timeIntervalSince1970: 1651500000.0), // 2022-05-02T14:00:00-0000
            Date(timeIntervalSince1970: 1653660000.0), // 2022-05-27T14:00:00-0000
            Date(timeIntervalSince1970: 1654524000.0), // 2022-06-06T14:00:00-0000
            Date(timeIntervalSince1970: 1656079200.0), // 2022-06-24T14:00:00-0000
            Date(timeIntervalSince1970: 1656943200.0), // 2022-07-04T14:00:00-0000
            Date(timeIntervalSince1970: 1659103200.0), // 2022-07-29T14:00:00-0000
            Date(timeIntervalSince1970: 1659362400.0), // 2022-08-01T14:00:00-0000
            Date(timeIntervalSince1970: 1661522400.0), // 2022-08-26T14:00:00-0000
            Date(timeIntervalSince1970: 1662386400.0), // 2022-09-05T14:00:00-0000
            Date(timeIntervalSince1970: 1664546400.0), // 2022-09-30T14:00:00-0000
            Date(timeIntervalSince1970: 1664805600.0), // 2022-10-03T14:00:00-0000
            Date(timeIntervalSince1970: 1666965600.0), // 2022-10-28T14:00:00-0000
            Date(timeIntervalSince1970: 1667829600.0), // 2022-11-07T14:00:00-0000
            Date(timeIntervalSince1970: 1669384800.0), // 2022-11-25T14:00:00-0000
            Date(timeIntervalSince1970: 1670248800.0), // 2022-12-05T14:00:00-0000
            Date(timeIntervalSince1970: 1672408800.0), // 2022-12-30T14:00:00-0000
            Date(timeIntervalSince1970: 1672668000.0), // 2023-01-02T14:00:00-0000
            Date(timeIntervalSince1970: 1674828000.0), // 2023-01-27T14:00:00-0000
            Date(timeIntervalSince1970: 1675692000.0), // 2023-02-06T14:00:00-0000
            Date(timeIntervalSince1970: 1677247200.0), // 2023-02-24T14:00:00-0000
        ]
        
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func yearlyRecurrenceOnLeapDay() {
        let start   = Date(timeIntervalSince1970: 1704067200.0) // 2024-01-01T00:00:00-0000
        let end     = Date(timeIntervalSince1970: 1956528000.0) // 2032-01-01T00:00:00-0000
        let leapDay = Date(timeIntervalSince1970: 1709200800.0) // 2024-02-29T10:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .yearly)
        var results, expectedResults: [Date]
        
        rule.matchingPolicy = .nextTimePreservingSmallerComponents
        results = Array(rule.recurrences(of: leapDay, in: start..<end))
        expectedResults = [
            Date(timeIntervalSince1970: 1709200800.0), // 2024-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1740823200.0), // 2025-03-01T10:00:00-0000
            Date(timeIntervalSince1970: 1772359200.0), // 2026-03-01T10:00:00-0000
            Date(timeIntervalSince1970: 1803895200.0), // 2027-03-01T10:00:00-0000
            Date(timeIntervalSince1970: 1835431200.0), // 2028-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1867053600.0), // 2029-03-01T10:00:00-0000
            Date(timeIntervalSince1970: 1898589600.0), // 2030-03-01T10:00:00-0000
            Date(timeIntervalSince1970: 1930125600.0), // 2031-03-01T10:00:00-0000
        ]
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
        
        rule.matchingPolicy = .nextTime
        results = Array(rule.recurrences(of: leapDay, in: start..<end))
        expectedResults = [
            Date(timeIntervalSince1970: 1709200800.0), // 2024-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1740787200.0), // 2025-03-01T00:00:00-0000
            Date(timeIntervalSince1970: 1772323200.0), // 2026-03-01T00:00:00-0000
            Date(timeIntervalSince1970: 1803859200.0), // 2027-03-01T00:00:00-0000
            Date(timeIntervalSince1970: 1835431200.0), // 2028-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1867017600.0), // 2029-03-01T00:00:00-0000
            Date(timeIntervalSince1970: 1898553600.0), // 2030-03-01T00:00:00-0000
            Date(timeIntervalSince1970: 1930089600.0), // 2031-03-01T00:00:00-0000
        ]
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
        
        rule.matchingPolicy = .previousTimePreservingSmallerComponents
        results = Array(rule.recurrences(of: leapDay, in: start..<end))
        expectedResults = [
            Date(timeIntervalSince1970: 1709200800.0), // 2024-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1740736800.0), // 2025-02-28T10:00:00-0000
            Date(timeIntervalSince1970: 1772272800.0), // 2026-02-28T10:00:00-0000
            Date(timeIntervalSince1970: 1803808800.0), // 2027-02-28T10:00:00-0000
            Date(timeIntervalSince1970: 1835431200.0), // 2028-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1866967200.0), // 2029-02-28T10:00:00-0000
            Date(timeIntervalSince1970: 1898503200.0), // 2030-02-28T10:00:00-0000
            Date(timeIntervalSince1970: 1930039200.0), // 2031-02-28T10:00:00-0000
        ]
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
        
        rule.matchingPolicy = .strict
        results = Array(rule.recurrences(of: leapDay, in: start..<end))
        expectedResults = [
            Date(timeIntervalSince1970: 1709200800.0), // 2024-02-29T10:00:00-0000
            Date(timeIntervalSince1970: 1835431200.0), // 2028-02-29T10:00:00-0000
        ]
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func yearlyRecurrenceMovingToFeb29() {
        /// Rule for an event that repeats on February 29th of each year, or closest date after
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .yearly, matchingPolicy: .nextTimePreservingSmallerComponents)
        rule.months = [2]
        rule.daysOfTheMonth = [29]

        let rangeStart = Date(timeIntervalSince1970: 946684800.0) // 2000-01-01T00:00:00-0000
        let rangeEnd = Date(timeIntervalSince1970: 1262304000.0) // 2010-01-01T00:00:00-0000
        var birthdays = rule.recurrences(of: rangeStart, in: rangeStart..<rangeEnd).makeIterator()
        //                               ^ Since the rule will change the month and day, we only borrow the time of day from the initial date

        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 951782400.0)) // 2000-02-29T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 983404800.0)) // 2001-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1014940800.0)) // 2002-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1046476800.0)) // 2003-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1078012800.0)) // 2004-02-29T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1109635200.0)) // 2005-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1141171200.0)) // 2006-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1172707200.0)) // 2007-03-01T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1204243200.0)) // 2008-02-29T00:00:00-0000
        expectEqual(birthdays.next(), Date(timeIntervalSince1970: 1235865600.0)) // 2009-03-01T00:00:00-0000
    }

    func hourlyRecurrenceWithWeekdayFilter() {
        // Repeat hourly, but filter to Sundays
        let start = Date(timeIntervalSince1970: 1590314400.0) // 2020-05-24T10:00:00-0000
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .hourly)
        rule.weekdays = [.every(.sunday)]
        rule.end = .afterOccurrences(16) 
        let results = Array(rule.recurrences(of: start))
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1590314400.0), // 2020-05-24T10:00:00-0000
            Date(timeIntervalSince1970: 1590318000.0), // 2020-05-24T11:00:00-0000
            Date(timeIntervalSince1970: 1590321600.0), // 2020-05-24T12:00:00-0000
            Date(timeIntervalSince1970: 1590325200.0), // 2020-05-24T13:00:00-0000
            Date(timeIntervalSince1970: 1590328800.0), // 2020-05-24T14:00:00-0000
            Date(timeIntervalSince1970: 1590332400.0), // 2020-05-24T15:00:00-0000
            Date(timeIntervalSince1970: 1590336000.0), // 2020-05-24T16:00:00-0000
            Date(timeIntervalSince1970: 1590339600.0), // 2020-05-24T17:00:00-0000
            Date(timeIntervalSince1970: 1590343200.0), // 2020-05-24T18:00:00-0000
            Date(timeIntervalSince1970: 1590346800.0), // 2020-05-24T19:00:00-0000
            Date(timeIntervalSince1970: 1590350400.0), // 2020-05-24T20:00:00-0000
            Date(timeIntervalSince1970: 1590354000.0), // 2020-05-24T21:00:00-0000
            Date(timeIntervalSince1970: 1590357600.0), // 2020-05-24T22:00:00-0000
            Date(timeIntervalSince1970: 1590361200.0), // 2020-05-24T23:00:00-0000
            Date(timeIntervalSince1970: 1590883200.0), // 2020-05-31T00:00:00-0000
            Date(timeIntervalSince1970: 1590886800.0), // 2020-05-31T01:00:00-0000
        ]

        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func hourlyRecurrenceWithHourAndWeekdayFilter() {
        // Repeat hourly, filter to 10am on the last Sunday of the month
        let start = Date(timeIntervalSince1970: 1590314400.0) // 2020-05-24T10:00:00-0000
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .hourly)
        rule.weekdays = [.nth(-1, .sunday)]
        rule.hours = [11]
        rule.end = .afterOccurrences(4) 
        let results = Array(rule.recurrences(of: start))
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1590922800.0), // 2020-05-31T11:00:00-0000
            Date(timeIntervalSince1970: 1593342000.0), // 2020-06-28T11:00:00-0000
            Date(timeIntervalSince1970: 1595761200.0), // 2020-07-26T11:00:00-0000
            Date(timeIntervalSince1970: 1598785200.0), // 2020-08-30T11:00:00-0000
        ]

        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func dailyRecurrenceWithHourlyExpansions() {
        // Repeat hourly, filter to 10am on the last Sunday of the month
        let start = Date(timeIntervalSince1970: 1590307200.0) // 2020-05-24T08:00:00-0000
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .daily)
        rule.hours = [9, 10]
        rule.minutes = [0, 30]
        rule.seconds = [0, 30]
        rule.end = .afterOccurrences(10)
        let results = Array(rule.recurrences(of: start))
        let expectedResults: [Date] = [
            Date(timeIntervalSince1970: 1590310800.0), // 2020-05-24T09:00:00-0000
            Date(timeIntervalSince1970: 1590310830.0), // 2020-05-24T09:00:30-0000
            Date(timeIntervalSince1970: 1590312600.0), // 2020-05-24T09:30:00-0000
            Date(timeIntervalSince1970: 1590312630.0), // 2020-05-24T09:30:30-0000
            Date(timeIntervalSince1970: 1590314400.0), // 2020-05-24T10:00:00-0000
            Date(timeIntervalSince1970: 1590314430.0), // 2020-05-24T10:00:30-0000
            Date(timeIntervalSince1970: 1590316200.0), // 2020-05-24T10:30:00-0000
            Date(timeIntervalSince1970: 1590316230.0), // 2020-05-24T10:30:30-0000
            Date(timeIntervalSince1970: 1590397200.0), // 2020-05-25T09:00:00-0000
            Date(timeIntervalSince1970: 1590397230.0), // 2020-05-25T09:00:30-0000
        ]
        expect(results == expectedResults, "results \(results) expected \(expectedResults)")
    }

    func emptySequence() {
        // Construct a recurrence rule which requests matches on the 32nd of May
        let start = Date(timeIntervalSince1970: 1704067200.0) // 2024-01-01T00:00:00-0000
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .yearly)
        rule.months = [5]
        rule.daysOfTheMonth = [32]
        rule.matchingPolicy = .strict

        for _ in rule.recurrences(of: start) {
            Issue.record("Recurrence rule is not expected to produce results")
        }
        // If we get here, there isn't an infinite loop
    }

    func outOfRangeComponents() {
        let start = Date(timeIntervalSince1970: 1695304800.0) // 2023-09-21T14:00:00-0000
        let end   = Date(timeIntervalSince1970: 1729519200.0) // 2024-10-21T14:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .monthly)
        rule.daysOfTheMonth = [32, -32]
        
        let eventStart = Date(timeIntervalSince1970: 1285077600.0) // 2010-09-21T14:00:00-0000
        let results = Array(rule.recurrences(of: eventStart, in: start..<end))
        
        expect(results == [])
    }

    func firstMondaysStrictMatching() {
        let startDate = Date(timeIntervalSince1970: 1706659200.0) // 2024-01-31T00:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .monthly, matchingPolicy: .strict)
        rule.weekdays = [.nth(1, .monday)]
        
        var dates = rule.recurrences(of: startDate).makeIterator()
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1707091200.0)) // 2024-02-05T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1709510400.0)) // 2024-03-04T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1711929600.0)) // 2024-04-01T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1714953600.0)) // 2024-05-06T00:00:00-0000
    }

    func fifthFridaysStrictMatching() {
        let startDate = Date(timeIntervalSince1970: 1706659200.0) // 2024-01-31T00:00:00-0000
        
        var rule = Calendar.RecurrenceRule(calendar: gregorian, frequency: .monthly, matchingPolicy: .strict)
        rule.weekdays = [.nth(5, .friday)]
        
        var dates = rule.recurrences(of: startDate).makeIterator()
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1711670400.0)) // 2024-03-29T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1717113600.0)) // 2024-05-31T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1724976000.0)) // 2024-08-30T00:00:00-0000
        expectEqual(dates.next(), Date(timeIntervalSince1970: 1732838400.0)) // 2024-11-29T00:00:00-0000
    }

let cases: [(String, () -> Void)] = [
    ("weeklyRecurrenceWithDaysOfWeek", weeklyRecurrenceWithDaysOfWeek),
    ("weeklyRecurrenceWithDaysOfWeekAndMonth", weeklyRecurrenceWithDaysOfWeekAndMonth),
    ("weeklyRecurrenceWithDaysOfWeekAndSetPositions", weeklyRecurrenceWithDaysOfWeekAndSetPositions),
    ("monthlyRecurrenceWithWeekdays", monthlyRecurrenceWithWeekdays),
    ("yearlyRecurrenceOnLeapDay", yearlyRecurrenceOnLeapDay),
    ("yearlyRecurrenceMovingToFeb29", yearlyRecurrenceMovingToFeb29),
    ("hourlyRecurrenceWithWeekdayFilter", hourlyRecurrenceWithWeekdayFilter),
    ("hourlyRecurrenceWithHourAndWeekdayFilter", hourlyRecurrenceWithHourAndWeekdayFilter),
    ("dailyRecurrenceWithHourlyExpansions", dailyRecurrenceWithHourlyExpansions),
    ("emptySequence", emptySequence),
    ("outOfRangeComponents", outOfRangeComponents),
    ("firstMondaysStrictMatching", firstMondaysStrictMatching),
    ("fifthFridaysStrictMatching", fifthFridaysStrictMatching),
]
for (name, run) in cases {
    let before = failures
    run()
    print(failures == before ? "ok \(name)" : "FAILED \(name)")
}
exit(failures == 0 ? 0 : 1)
