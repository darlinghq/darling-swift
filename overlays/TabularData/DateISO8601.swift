// SPDX-License-Identifier: Apache-2.0

import Foundation

private func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
	let y = month <= 2 ? year - 1 : year
	let era = (y >= 0 ? y : y - 399) / 400
	let yearOfEra = y - era * 400
	let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
	let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
	return era * 146_097 + dayOfEra - 719_468
}

private func civilFromDays(_ days: Int) -> (year: Int, month: Int, day: Int) {
	let z = days + 719_468
	let era = (z >= 0 ? z : z - 146_096) / 146_097
	let dayOfEra = z - era * 146_097
	let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
	let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
	let mp = (5 * dayOfYear + 2) / 153
	let day = dayOfYear - (153 * mp + 2) / 5 + 1
	let month = mp < 10 ? mp + 3 : mp - 9
	return (yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month, day)
}

// Days since 1970 of a date in the Julian calendar.
private func daysFromJulian(year: Int, month: Int, day: Int) -> Int {
	let y = month <= 2 ? year - 1 : year
	let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
	return 365 * y + (y >> 2) + dayOfYear - 719_470
}

private func julianFromDays(_ days: Int) -> (year: Int, month: Int, day: Int) {
	let z = days + 719_470
	let y = (4 * z + 3 - ((4 * z + 3) % 1461 + 1461) % 1461) / 1461
	let dayOfYear = z - (365 * y + (y >> 2))
	let mp = (5 * dayOfYear + 2) / 153
	let month = mp < 10 ? mp + 3 : mp - 9
	return (y + (month <= 2 ? 1 : 0), month, dayOfYear - (153 * mp + 2) / 5 + 1)
}

// As on macOS the calendar is Julian before 1582-10-15.
private func daysFromDate(year: Int, month: Int, day: Int) -> Int {
	(year, month, day) < (1582, 10, 15) ? daysFromJulian(year: year, month: month, day: day) : daysFromCivil(year: year, month: month, day: day)
}

private func dateFromDays(_ days: Int) -> (year: Int, month: Int, day: Int) {
	days < -141_427 ? julianFromDays(days) : civilFromDays(days)
}

private func daysInMonth(year: Int, month: Int) -> Int {
	switch month {
	case 2: return (year % 4 == 0 && (year <= 1582 || year % 100 != 0 || year % 400 == 0)) ? 29 : 28
	case 4, 6, 9, 11: return 30
	default: return 31
	}
}

// Parses an ISO 8601 date (yyyy-MM-dd) optionally followed by a time (THH:mm[:ss[.fraction]]) and a zone (Z, +hh:mm,
// +hhmm or +hh). A value without a zone is read per Defaults.zonelessDate.
func parseISO8601Date(_ text: String) -> Date? {
	var sawZone = false
	let bytes = Array(text.utf8)
	var index = 0

	func digits(_ count: Int) -> Int? {
		guard index + count <= bytes.count else { return nil }
		var value = 0
		for offset in 0 ..< count {
			let byte = bytes[index + offset]
			guard byte >= 0x30, byte <= 0x39 else { return nil }
			value = value * 10 + Int(byte - 0x30)
		}
		index += count
		return value
	}

	func expect(_ byte: UInt8) -> Bool {
		guard index < bytes.count, bytes[index] == byte else { return false }
		index += 1
		return true
	}

	guard let year = digits(4), expect(0x2D), let month = digits(2), expect(0x2D), let day = digits(2),
		(1 ... 12).contains(month), day >= 1, day <= daysInMonth(year: year, month: month) else { return nil }
	var seconds = Double(daysFromDate(year: year, month: month, day: day)) * 86_400
	if index < bytes.count {
		guard expect(0x54) || expect(0x20), let hour = digits(2), expect(0x3A), let minute = digits(2), hour < 24, minute < 60 else { return nil }
		var second = 0
		var fraction = 0.0
		if expect(0x3A) {
			guard let value = digits(2), value < 61 else { return nil }
			second = value
			if expect(0x2E) || expect(0x2C) {
				var scale = 0.1
				var any = false
				while index < bytes.count, bytes[index] >= 0x30, bytes[index] <= 0x39 {
					fraction += Double(bytes[index] - 0x30) * scale
					scale /= 10
					index += 1
					any = true
				}
				guard any else { return nil }
			}
		}
		seconds += Double(hour * 3600 + minute * 60 + second) + fraction
		if index < bytes.count {
			sawZone = true
			if expect(0x5A) {
				// UTC
			} else {
				let sign: Double
				if expect(0x2B) { sign = 1 } else if expect(0x2D) { sign = -1 } else { return nil }
				guard let zoneHour = digits(2) else { return nil }
				_ = expect(0x3A)
				let zoneMinute = index < bytes.count ? digits(2) : 0
				guard let zoneMinute, zoneHour < 24, zoneMinute < 60 else { return nil }
				seconds -= sign * Double(zoneHour * 3600 + zoneMinute * 60)
			}
		}
		guard index == bytes.count else { return nil }
	}
	return Date(timeIntervalSince1970: sawZone ? seconds : Defaults.zonelessDate(utcSeconds: seconds))
}

// The date and time forms macOS reads in JSON (measured): y-M-dTH:m:s or yyyyMMddTHHmmss, then Z, +hh, +hhmm or
// +hh:mm, with leading spaces allowed. A day up to 31 and hour 24 roll over; before 1582-10-15 the calendar is Julian.
func parseJSONDate(_ text: String) -> Date? {
	let bytes = Array(text.utf8.drop { $0 == 0x20 })
	var index = 0

	func number(_ width: ClosedRange<Int>) -> Int? {
		var value = 0
		let start = index
		while index < bytes.count, index - start < width.upperBound, bytes[index] >= 0x30, bytes[index] <= 0x39 {
			value = value * 10 + Int(bytes[index] - 0x30)
			index += 1
		}
		return index - start >= width.lowerBound ? value : nil
	}

	func expect(_ byte: UInt8) -> Bool {
		guard index < bytes.count, bytes[index] == byte else { return false }
		index += 1
		return true
	}

	guard let year = number(4 ... 4) else { return nil }
	let extended = expect(0x2D)
	let width = extended ? 1 ... 2 : 2 ... 2
	guard let month = number(width), !extended || expect(0x2D), let day = number(width), expect(0x54),
		let hour = number(width), !extended || expect(0x3A), let minute = number(width), !extended || expect(0x3A), let second = number(width),
		(1 ... 12).contains(month), (1 ... 31).contains(day), hour <= 24, minute < 60, second < 60 else { return nil }
	var offset = 0
	if !expect(0x5A) {
		let sign: Int
		if expect(0x2B) { sign = 1 } else if expect(0x2D) { sign = -1 } else { return nil }
		guard let zoneHour = number(2 ... 2) else { return nil }
		let hasMinutes = expect(0x3A) || index < bytes.count
		guard let zoneMinute = hasMinutes ? number(2 ... 2) : 0, zoneHour < 24, zoneMinute < 60 else { return nil }
		offset = sign * (zoneHour * 3600 + zoneMinute * 60)
	}
	guard index == bytes.count else { return nil }
	let seconds = daysFromDate(year: year, month: month, day: day) * 86_400 + hour * 3600 + minute * 60 + second - offset
	return Date(timeIntervalSince1970: Double(seconds))
}

// Two parsers because JSONReadingOptions has two and CSVReadingOptions one, which leaves a bare date as text (X140).
func parseISO8601DateTime(_ text: String) -> Date? { text.utf8.count > 10 ? parseISO8601Date(text) : nil }
func parseISO8601DateOnly(_ text: String) -> Date? { text.utf8.count == 10 ? parseISO8601Date(text) : nil }
func parseJSONDateTime(_ text: String) -> Date? { parseJSONDate(text) ?? parseISO8601DateTime(text) }

// The default text of a date written to CSV or JSON: yyyy-MM-ddTHH:mm:ss in Defaults.writtenDateTimeZone, without the
// fraction of a second. Years below 0 have a sign, years above 9999 more digits (measured).
func formatWrittenDate(_ date: Date) -> String {
	let zoneOffset = Defaults.writtenDateTimeZone.secondsFromGMT(for: date)
	let seconds = Int(date.timeIntervalSince1970.rounded(.down)) + zoneOffset
	let days = Int((Double(seconds) / 86_400).rounded(.down))
	let remainder = seconds - days * 86_400
	let (year, month, day) = dateFromDays(days)
	func pad(_ value: Int, _ width: Int) -> String {
		let text = String(abs(value))
		return (value < 0 ? "-" : "") + String(repeating: "0", count: max(0, width - text.count)) + text
	}
	let text = "\(pad(year, 4))-\(pad(month, 2))-\(pad(day, 2))T\(pad(remainder / 3600, 2)):\(pad(remainder % 3600 / 60, 2)):\(pad(remainder % 60, 2))"
	if zoneOffset == 0 { return text + "Z" }
	let magnitude = abs(zoneOffset)
	return text + (zoneOffset < 0 ? "-" : "+") + pad(magnitude / 3600, 2) + ":" + pad(magnitude % 3600 / 60, 2)
}
