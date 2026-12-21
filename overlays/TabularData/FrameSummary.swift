// SPDX-License-Identifier: Apache-2.0

import Foundation

private struct SummaryRow {
	var name: String
	var numeric: NumericSummary<Double>?
	var categorical: AnyCategoricalSummary?
}

private func summarize(_ column: AnyColumnSlice) -> SummaryRow {
	switch column.wrappedElementType {
	case is Int.Type: return SummaryRow(name: column.name, numeric: column.assumingType(Int.self).numericSummary())
	case is Double.Type: return SummaryRow(name: column.name, numeric: column.assumingType(Double.self).numericSummary())
	case is Float.Type:
		let summary = column.assumingType(Float.self).numericSummary()
		return SummaryRow(name: column.name, numeric: NumericSummary(
			someCount: summary.someCount, noneCount: summary.noneCount, mean: Double(summary.mean), standardDeviation: Double(summary.standardDeviation),
			min: Double(summary.min), max: Double(summary.max), median: Double(summary.median),
			firstQuartile: Double(summary.firstQuartile), thirdQuartile: Double(summary.thirdQuartile)))
	default: return SummaryRow(name: column.name, categorical: column.summary())
	}
}

// One row per summarized column; the numeric statistics are missing for categorical columns and the categorical ones
// (mode, unique count) are missing for numeric columns.
private func summaryFrame(_ columns: [AnyColumnSlice]) -> DataFrame {
	let rows = columns.map(summarize)
	func numeric(_ pick: (NumericSummary<Double>) -> Double) -> [Double?] { rows.map { $0.numeric.map(pick) } }
	var frame = DataFrame()
	frame.append(column: Column(name: SummaryColumnIDs.columnName.name, contents: rows.map(\.name)))
	frame.append(column: Column(name: SummaryColumnIDs.mean.name, contents: numeric(\.mean)))
	frame.append(column: Column(name: SummaryColumnIDs.standardDeviation.name, contents: numeric(\.standardDeviation)))
	frame.append(column: Column(name: SummaryColumnIDs.minimum.name, contents: numeric(\.min)))
	frame.append(column: Column(name: SummaryColumnIDs.maximum.name, contents: numeric(\.max)))
	frame.append(column: Column(name: SummaryColumnIDs.median.name, contents: numeric(\.median)))
	frame.append(column: Column(name: SummaryColumnIDs.firstQuartile.name, contents: numeric(\.firstQuartile)))
	frame.append(column: Column(name: SummaryColumnIDs.thirdQuartile.name, contents: numeric(\.thirdQuartile)))
	frame.append(column: Column(name: SummaryColumnIDs.mode.name, contents: rows.map { $0.categorical?.mode }))
	frame.append(column: Column(name: SummaryColumnIDs.uniqueCount.name, contents: rows.map { $0.categorical?.uniqueCount }))
	frame.append(column: Column(name: SummaryColumnIDs.noneCount.name, contents: rows.map { $0.numeric?.noneCount ?? $0.categorical?.noneCount }))
	frame.append(column: Column(name: SummaryColumnIDs.someCount.name, contents: rows.map { $0.numeric?.someCount ?? $0.categorical?.someCount }))
	return frame
}

extension DataFrameProtocol {
	func summaryColumns() -> [AnyColumnSlice] {
		let frame = frameValue
		return frame.columns.map { $0[0 ..< frame.shape.rows] }
	}

	func summaryOfColumns(named names: [String]) -> DataFrame {
		let frame = frameValue
		return summaryFrame(names.map { name in
			guard let index = frame.indexOfColumn(name) else { fatalError("There is no column named '\(name)' in the DataFrame.") }
			return frame.columns[index][0 ..< frame.shape.rows]
		})
	}

	func summaryOfColumns(at indices: [Int]) -> DataFrame {
		let frame = frameValue
		return summaryFrame(indices.map { frame.columns[$0][0 ..< frame.shape.rows] })
	}
}

extension DataFrame {
	public func summary() -> DataFrame { summaryFrame(summaryColumns()) }
	public func summary(of columnNames: String...) -> DataFrame { summaryOfColumns(named: columnNames) }
	public func summary(ofColumns columnIndices: Int...) -> DataFrame { summaryOfColumns(at: columnIndices) }
}

extension DataFrame.Slice {
	public func summary() -> DataFrame { summaryFrame(summaryColumns()) }
	public func summary(of columnNames: String...) -> DataFrame { summaryOfColumns(named: columnNames) }
	public func summary(ofColumns columnIndices: Int...) -> DataFrame { summaryOfColumns(at: columnIndices) }
}
