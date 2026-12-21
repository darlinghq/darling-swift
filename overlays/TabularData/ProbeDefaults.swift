// SPDX-License-Identifier: Apache-2.0

import Foundation

// Every default below is a placeholder for a value that has to be measured on a Mac; none is known. Each is used from a
// single place, so a probe answer changes one line here. The ids refer to ~/.claude/handovers/cl-xcode-mac-requests.md.
enum ProbeDefaults {
	// X140: names given to the columns of a CSV file without a header row.
	static func generatedColumnName(at index: Int) -> String { "Column \(index)" }

	// X140: the row number reported in CSV errors, from the index of the record (the header row is record 0).
	static func csvErrorRow(record: Int) -> Int { record }

	// X140: how a date text that carries no zone is read. The seconds are given as if the text were UTC.
	static func zonelessDate(utcSeconds: Double) -> Double { utcSeconds }

	// X141, X142: the zone dates are written in by default.
	static let writtenDateTimeZone = TimeZone(identifier: "UTC")!

	// X142: the JSON text of a missing value, and of a floating point number that is NaN or infinite.
	static let jsonNil = "null"
	static let jsonNonFiniteNumber = "null"

	// X143: the quantile of already sorted values, and the deviation of a single value.
	// Linear interpolation between order statistics at position (n - 1) * p.
	static func quantile<T: BinaryFloatingPoint>(_ sorted: [T], _ p: T) -> T {
		guard !sorted.isEmpty else { return 0 }
		let position = T(sorted.count - 1) * p
		let lower = Int(position.rounded(.down))
		let upper = Swift.min(lower + 1, sorted.count - 1)
		return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - T(lower))
	}

	static func standardDeviationOfOneValue<T: BinaryFloatingPoint>() -> T { .nan }

	// X144: the generated names of grouped aggregates, e.g. sum(x), and of the group count column.
	static func aggregateColumnName(_ function: String, of column: String) -> String { "\(function)(\(column))" }
	static let groupCountColumnName = "count"

	// X144: appended to a right-hand join column whose name is already taken.
	static let joinNameSuffix = ".1"
}
