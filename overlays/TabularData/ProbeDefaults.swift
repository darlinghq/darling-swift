// SPDX-License-Identifier: Apache-2.0

import Foundation

// Every default below is a placeholder for a value that has to be measured on a Mac; none is known. Each is used from a
// single place, so a probe answer changes one line here. The ids refer to ~/.claude/handovers/cl-xcode-mac-requests.md.
@usableFromInline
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
		guard !sorted.isEmpty else { return emptyQuantile() }
		let position = T(sorted.count - 1) * p
		let lower = Int(position.rounded(.down))
		let upper = Swift.min(lower + 1, sorted.count - 1)
		return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - T(lower))
	}

	static func standardDeviationOfOneValue<T: BinaryFloatingPoint>() -> T { .nan }

	// X144: the generated names of grouped aggregates, e.g. sum(x), and of the group count column.
	static func aggregateColumnName(_ function: String, of column: String) -> String { "\(function)(\(column))" }
	static let groupCountColumnName = "count"

	// X153: the quantile of no values, and the summary of a column with no present values.
	static func emptyQuantile<T: BinaryFloatingPoint>() -> T { 0 }

	static func emptyNumericSummary<T: BinaryFloatingPoint>(noneCount: Int) -> NumericSummary<T> {
		NumericSummary(someCount: 0, noneCount: noneCount, mean: 0, standardDeviation: 0, min: 0, max: 0, median: 0, firstQuartile: 0, thirdQuartile: 0)
	}

	// X154: the names of the columns of a summary frame.
	enum SummaryColumnNames {
		static let columnName = "Column"
		static let mean = "Mean"
		static let standardDeviation = "Standard Deviation"
		static let minimum = "Minimum"
		static let maximum = "Maximum"
		static let median = "Median"
		static let firstQuartile = "First Quartile"
		static let thirdQuartile = "Third Quartile"
		static let mode = "Mode"
		static let uniqueCount = "Unique Items Count"
		static let noneCount = "None Count"
		static let someCount = "Some Count"
	}

	// X155: the defaults of FormattingOptions, and the text used for a missing value and for a cut-off cell.
	static let maximumLineWidth = 240
	@usableFromInline static let maximumCellWidth = 50
	@usableFromInline static let maximumRowCount = 20
	@usableFromInline static let includesColumnTypes = true
	static let includesRowIndices = true
	static let includesRowAndColumnCounts = true
	static var floatingPointFormatStyle: FloatingPointFormatStyle<Double> { FloatingPointFormatStyle<Double>() }
	static var integerFormatStyle: IntegerFormatStyle<Int> { IntegerFormatStyle<Int>() }
	static var dateFormatStyle: Date.FormatStyle { Date.FormatStyle(date: .numeric, time: .standard) }
	static let missingValueText = "nil"
	static let truncationMarker = "\u{2026}"

	// X156: the order in which CSV column types are tried, and whether the literals nan and inf read as floating point.
	enum CSVInferenceStep { case integer, floatingPoint, boolean, date }
	static let csvInferenceOrder: [CSVInferenceStep] = [.integer, .floatingPoint, .boolean, .date]
	static let csvReadsNonFiniteLiterals = false

	// X157: the stored value of a cell in a column read as the data type.
	static func csvDataValue(_ text: String) -> Data { Data(text.utf8) }

	// X158: whether missing values sort before present ones in the given order.
	static func missingValuesSortFirst(_ order: Order) -> Bool { order == .ascending }

	// X159: the key of a joined row that only the right side has, and the name of a right-hand join column whose name is
	// taken. Open question: does Apple prefix the two sides ("left." and "right.")? Not implemented until probed.
	static func joinedKeyValue(left: Any?, right: Any?) -> Any? { left ?? right }

	static func joinedRightColumnName(_ name: String, isTaken: (String) -> Bool) -> String {
		var candidate = name
		repeat { candidate += ".1" } while isTaken(candidate)
		return candidate
	}
}
