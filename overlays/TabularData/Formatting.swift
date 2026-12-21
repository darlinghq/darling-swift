// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct FormattingOptions {
	public var maximumLineWidth: Int
	public var maximumCellWidth: Int
	public var maximumRowCount: Int
	public var includesColumnTypes: Bool
	public var includesRowIndices: Bool
	public var includesRowAndColumnCounts: Bool
	public var floatingPointFormatStyle: FloatingPointFormatStyle<Double>
	public var integerFormatStyle: IntegerFormatStyle<Int>
	public var dateFormatStyle: Date.FormatStyle
	public var locale: Locale {
		didSet {
			floatingPointFormatStyle = floatingPointFormatStyle.locale(locale)
			integerFormatStyle = integerFormatStyle.locale(locale)
			dateFormatStyle = dateFormatStyle.locale(locale)
		}
	}

	public init() {
		self.init(locale: .autoupdatingCurrent)
	}

	public init(locale: Locale) {
		self.init(maximumLineWidth: ProbeDefaults.maximumLineWidth, maximumCellWidth: ProbeDefaults.maximumCellWidth, maximumRowCount: ProbeDefaults.maximumRowCount, includesColumnTypes: ProbeDefaults.includesColumnTypes)
		self.locale = locale
	}

	public init(maximumLineWidth: Int, maximumCellWidth: Int = ProbeDefaults.maximumCellWidth, maximumRowCount: Int = ProbeDefaults.maximumRowCount, includesColumnTypes: Bool = ProbeDefaults.includesColumnTypes) {
		self.maximumLineWidth = maximumLineWidth
		self.maximumCellWidth = maximumCellWidth
		self.maximumRowCount = maximumRowCount
		self.includesColumnTypes = includesColumnTypes
		self.includesRowIndices = ProbeDefaults.includesRowIndices
		self.includesRowAndColumnCounts = ProbeDefaults.includesRowAndColumnCounts
		self.floatingPointFormatStyle = ProbeDefaults.floatingPointFormatStyle
		self.integerFormatStyle = ProbeDefaults.integerFormatStyle
		self.dateFormatStyle = ProbeDefaults.dateFormatStyle
		self.locale = .autoupdatingCurrent
	}

	func text(for value: Any?) -> String {
		switch value {
		case nil: return ProbeDefaults.missingValueText
		case let value as Int: return value.formatted(integerFormatStyle)
		case let value as Double: return value.formatted(floatingPointFormatStyle)
		case let value as Float: return Double(value).formatted(floatingPointFormatStyle)
		case let value as Date: return value.formatted(dateFormatStyle)
		case let value?: return String(describing: value)
		}
	}

	func fit(_ text: String) -> String {
		let flat = text.replacingOccurrences(of: "\n", with: " ")
		guard flat.count > maximumCellWidth, maximumCellWidth > 1 else { return flat }
		return String(flat.prefix(maximumCellWidth - 1)) + ProbeDefaults.truncationMarker
	}
}

func formatTable(names: [String], types: [String], cells: [[String]], rowIndices: [Int]?, totalRows: Int, options: FormattingOptions) -> String {
	var header = names.map(options.fit)
	let typeRow = options.includesColumnTypes ? types.map(options.fit) : nil
	var table = cells.map { $0.map(options.fit) }
	if let rowIndices {
		header.insert("", at: 0)
		table = zip(rowIndices, table).map { [String($0)] + $1 }
	}
	let typeLine = typeRow.map { (rowIndices == nil ? [] : [""]) + $0 }
	var widths = header.map(\.count)
	for line in table + (typeLine.map { [$0] } ?? []) {
		for (index, cell) in line.enumerated() { widths[index] = max(widths[index], cell.count) }
	}
	func line(_ cells: [String]) -> String {
		var result = ""
		for (index, cell) in cells.enumerated() {
			result += "| " + cell + String(repeating: " ", count: widths[index] - cell.count) + " "
		}
		var text = result + "|"
		if text.count > options.maximumLineWidth, options.maximumLineWidth > 1 { text = String(text.prefix(options.maximumLineWidth - 1)) + ProbeDefaults.truncationMarker }
		return text
	}
	var lines = [line(header)]
	if let typeLine { lines.append(line(typeLine)) }
	lines.append("|" + widths.map { String(repeating: "-", count: $0 + 2) }.joined(separator: "+") + "|")
	lines.append(contentsOf: table.map(line))
	if totalRows > table.count { lines.append("... \(totalRows - table.count) more rows") }
	if options.includesRowAndColumnCounts { lines.append("\(totalRows) rows, \(names.count) columns") }
	return lines.joined(separator: "\n")
}

extension DataFrameProtocol {
	public func description(options: FormattingOptions) -> String {
		let shown = Swift.min(shape.rows, options.maximumRowCount)
		let columns = self.columns
		let cells = (0 ..< shown).map { row in columns.map { options.text(for: $0[row]) } }
		return formatTable(
			names: columns.map(\.name), types: columns.map { String(describing: $0.wrappedElementType) }, cells: cells,
			rowIndices: options.includesRowIndices ? Array(0 ..< shown) : nil, totalRows: shape.rows, options: options)
	}
}

extension DataFrame: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["shape": shape, "columns": columns], displayStyle: .struct) }
}

extension DataFrame.Slice: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["shape": shape, "columns": columns], displayStyle: .struct) }
}

extension DataFrame.Row: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }

	public func description(options: FormattingOptions) -> String {
		DataFrame.Slice(base: frame, rangeMap: RangeMap([index ..< index + 1])).description(options: options)
	}

	public var debugDescription: String { description }
	public var customMirror: Mirror {
		Mirror(self, children: zip(frame.storage, self).map { (label: $0.name, value: $1 as Any) }, displayStyle: .struct)
	}
}

extension OptionalColumnProtocol {
	public func description(options: FormattingOptions) -> String {
		var frame = DataFrame()
		frame.append(column: Column<WrappedElement>(name: name, contents: Array(self)).eraseToAnyColumn())
		return frame.description(options: options)
	}
}

extension Column: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}

extension ColumnSlice: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}

extension DiscontiguousColumnSlice: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}

extension FilledColumn: CustomStringConvertible {
	public var description: String { description(options: FormattingOptions()) }
	public var debugDescription: String { description }

	public func description(options: FormattingOptions) -> String {
		Column<Base.WrappedElement>(name: name, contents: Array(self)).description(options: options)
	}
}

extension AnyColumn: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { DataFrame(columns: [self]).description }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}

extension AnyColumnSlice: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { DataFrame(columns: [storage.column()]).description }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}
