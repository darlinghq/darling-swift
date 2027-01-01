// SPDX-License-Identifier: Apache-2.0

import Foundation

// Values the public interface does not state, most of them measured on macOS 26.1 (probe ids in the comments, open ones
// in README.md).
enum Defaults {
	// X140 measured: names of the columns of a CSV file without a header row.
	static func generatedColumnName(at index: Int) -> String { "Column \(index)" }

	// X140 measured for ragged rows: the row number in CSV errors, from the record index (the header row is record 0).
	static func csvErrorRow(record: Int) -> Int { record }

	// Unmeasured: how a date and time without a zone is read. The seconds are given as if the text were UTC.
	static func zonelessDate(utcSeconds: Double) -> Double { utcSeconds }

	// X141, X142 measured: the zone dates are written in by default.
	static let writtenDateTimeZone = TimeZone(identifier: "UTC")!

	// X142 measured: the JSON text of a missing value. Unmeasured: of a number that is NaN or infinite.
	static let jsonNil = "null"
	static let jsonNonFiniteNumber = "null"

	// X143 measured: the quantile of already sorted values, linear interpolation between order statistics at position (n - 1) * p.
	static func quantile<T: BinaryFloatingPoint>(_ sorted: [T], _ p: T) -> T {
		guard !sorted.isEmpty else { return emptyQuantile() }
		let position = T(sorted.count - 1) * p
		let lower = Int(position.rounded(.down))
		let upper = Swift.min(lower + 1, sorted.count - 1)
		return sorted[lower] + (sorted[upper] - sorted[lower]) * (position - T(lower))
	}

	// Unmeasured: the deviation of a single value.
	static func standardDeviationOfOneValue<T: BinaryFloatingPoint>() -> T { .nan }

	// X144, X153 measured: count, sum(x), mean(x) and quantile(x). Unmeasured: the names for minimum and maximum.
	static func aggregateColumnName(_ function: String, of column: String) -> String { "\(function)(\(column))" }
	static let groupCountColumnName = "count"

	// X153 measured: the quantile of no values and every statistic of a column with no present values are NaN.
	static func emptyQuantile<T: BinaryFloatingPoint>() -> T { .nan }

	static func emptyNumericSummary<T: BinaryFloatingPoint>(noneCount: Int) -> NumericSummary<T> {
		NumericSummary(someCount: 0, noneCount: noneCount, mean: .nan, standardDeviation: .nan, min: .nan, max: .nan, median: .nan, firstQuartile: .nan, thirdQuartile: .nan)
	}

	// X154 measured: the names of the columns of a summary frame.
	enum SummaryColumnNames {
		static let columnName = "column"
		static let mean = "mean"
		static let standardDeviation = "std"
		static let minimum = "min"
		static let maximum = "max"
		static let median = "median"
		static let firstQuartile = "Q1"
		static let thirdQuartile = "Q3"
		static let mode = "mode"
		static let uniqueCount = "uniqueCount"
		static let noneCount = "noneCount"
		static let someCount = "someCount"
	}

	// X155 measured: the defaults of FormattingOptions not stated by the interface (maximumCellWidth 50, maximumRowCount 20 and
	// includesColumnTypes true are, at swiftinterface line 2633), and the text used for a missing value and for a cut-off cell.
	static let maximumLineWidth = 200
	static let includesRowIndices = true
	static let includesRowAndColumnCounts = true
	static var floatingPointFormatStyle: FloatingPointFormatStyle<Double> { FloatingPointFormatStyle<Double>().precision(.fractionLength(1...6)) }
	static var integerFormatStyle: IntegerFormatStyle<Int> { IntegerFormatStyle<Int>() }
	static var dateFormatStyle: Date.FormatStyle { Date.FormatStyle(date: .numeric, time: .shortened) }
	static let missingValueText = "nil"
	static let truncationMarker = "\u{2026}"

	// X156 measured: the order in which CSV column types are tried.
	enum CSVInferenceStep { case integer, floatingPoint, boolean, date }
	static let csvInferenceOrder: [CSVInferenceStep] = [.integer, .floatingPoint, .boolean, .date]

	// X157 measured: the stored value of a cell in a column read as the data type.
	static func csvDataValue(_ text: String) -> Data { Data(text.utf8) }
}
