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
		self.init(maximumLineWidth: Defaults.maximumLineWidth)
		self.locale = locale
		// didSet does not run in an initializer
		floatingPointFormatStyle = floatingPointFormatStyle.locale(locale)
		integerFormatStyle = integerFormatStyle.locale(locale)
		dateFormatStyle = dateFormatStyle.locale(locale)
	}

	// The defaults 50, 20 and true are the interface's (TabularData.swiftinterface, FormattingOptions.init).
	public init(maximumLineWidth: Int, maximumCellWidth: Int = 50, maximumRowCount: Int = 20, includesColumnTypes: Bool = true) {
		self.maximumLineWidth = maximumLineWidth
		self.maximumCellWidth = maximumCellWidth
		self.maximumRowCount = maximumRowCount
		self.includesColumnTypes = includesColumnTypes
		self.includesRowIndices = Defaults.includesRowIndices
		self.includesRowAndColumnCounts = Defaults.includesRowAndColumnCounts
		self.floatingPointFormatStyle = Defaults.floatingPointFormatStyle
		self.integerFormatStyle = Defaults.integerFormatStyle
		self.dateFormatStyle = Defaults.dateFormatStyle
		self.locale = .autoupdatingCurrent
	}

	func text(for value: Any?) -> String {
		switch value {
		case nil: return Defaults.missingValueText
		case let value as Int: return value.formatted(integerFormatStyle)
		case let value as Double: return value.formatted(floatingPointFormatStyle)
		case let value as Float: return Double(value).formatted(floatingPointFormatStyle)
		case let value as Date: return value.formatted(dateFormatStyle)
		case let value?: return String(describing: value)
		}
	}

	func fit(_ text: String) -> String {
		// By scalar with the standard library, so that Darling and Linux flatten the same line breaks.
		let flat = String(String.UnicodeScalarView(text.unicodeScalars.map { $0 == "\n" ? " " : $0 }))
		guard flat.count > maximumCellWidth, maximumCellWidth > 1 else { return flat }
		return String(flat.prefix(maximumCellWidth - 1)) + Defaults.truncationMarker
	}
}

// The box drawing table of macOS (X143, X144, X155). Every description ends with a newline.
func formatTable(
	names: [String], types: [String], cells: [[String]], rightAligned: [Bool], rowIndices: [Int]?, overflow: String?, counts: String?,
	options: FormattingOptions
) -> String {
	var header = names.map(options.fit)
	var typeLine = options.includesColumnTypes ? types.map { options.fit("<\($0)>") } : nil
	var table = cells.map { $0.map(options.fit) }
	var right = rightAligned
	if let rowIndices {
		header.insert("", at: 0)
		typeLine?.insert("", at: 0)
		table = zip(rowIndices, table).map { [String($0)] + $1 }
		right.insert(false, at: 0)
	}
	var widths = header.map(\.count)
	for line in table + (typeLine.map { [$0] } ?? []) {
		for (index, cell) in line.enumerated() { widths[index] = max(widths[index], cell.count) }
	}
	func rule(_ start: String, _ fill: String, _ joint: String, _ end: String) -> String {
		start + widths.map { String(repeating: fill, count: $0 + 2) }.joined(separator: joint) + end
	}
	func line(_ cells: [String], _ bar: String, alignRight: Bool = false) -> String {
		let padded = cells.enumerated().map { index, cell in
			let padding = String(repeating: " ", count: widths[index] - cell.count)
			return " " + (alignRight && right[index] ? padding + cell : cell + padding) + " "
		}
		return bar + padded.joined(separator: bar) + bar
	}
	var lines = [String]()
	if !names.isEmpty {
		lines = [rule("┏", "━", "┳", "┓"), line(header, "┃")]
		if let typeLine { lines.append(line(typeLine, "┃")) }
		lines.append(rule("┡", "━", "╇", "┩"))
		lines.append(contentsOf: table.map { line($0, "│", alignRight: true) })
		if let overflow {
			let inner = widths.reduce(0) { $0 + $1 + 2 } + widths.count - 1
			var text = overflow
			if text.count > inner - 2 { text = String(text.prefix(max(inner - 3, 0))) + Defaults.truncationMarker }
			lines.append(rule("┢", "╍", "┷", "┪"))
			lines.append("┇ " + text + String(repeating: " ", count: max(inner - 2 - text.count, 0)) + " ┇")
			lines.append("┗" + String(repeating: "╍", count: inner) + "┛")
		} else {
			lines.append(rule("└", "─", "┴", "┘"))
		}
	}
	if let counts { lines.append(counts) }
	let width = options.maximumLineWidth
	if width > 1 {
		lines = lines.map { $0.count > width ? String($0.prefix(width - 1)) + Defaults.truncationMarker : $0 }
	}
	return lines.joined(separator: "\n") + "\n"
}

private func isNumber(_ type: any Any.Type) -> Bool { type == Int.self || type == Double.self }

private func counted(_ count: Int, _ noun: String) -> String { "\(count) \(noun)\(count == 1 ? "" : "s")" }

extension DataFrameProtocol {
	public func description(options: FormattingOptions) -> String {
		let shown = Swift.min(shape.rows, options.maximumRowCount)
		let columns = self.columns
		let numbers = Array(rows.indices.prefix(shown))
		let cells = numbers.map { row in columns.map { options.text(for: $0[row]) } }
		return formatTable(
			names: columns.map(\.name), types: columns.map { String(describing: $0.wrappedElementType) }, cells: cells,
			rightAligned: columns.map { isNumber($0.wrappedElementType) },
			rowIndices: options.includesRowIndices ? numbers : nil, overflow: shape.rows > shown ? "..." : nil,
			counts: options.includesRowAndColumnCounts ? "\(counted(shape.rows, "row")), \(counted(columns.count, "column"))" : nil,
			options: options)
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

// A single column prints without row numbers and counts.
private func columnTable<Element>(name: String, type: any Any.Type, values: [Element], options: FormattingOptions, value: (Element) -> Any?) -> String {
	let shown = Swift.min(values.count, options.maximumRowCount)
	return formatTable(
		names: [name], types: [String(describing: type)], cells: values.prefix(shown).map { [options.text(for: value($0))] },
		rightAligned: [isNumber(type)], rowIndices: nil, overflow: values.count > shown ? "\(values.count - shown) more rows" : nil, counts: nil,
		options: options)
}

extension OptionalColumnProtocol {
	public func description(options: FormattingOptions) -> String {
		columnTable(name: name, type: WrappedElement.self, values: Array(self), options: options) { $0.map { $0 as Any } }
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
	public var description: String { columnTable(name: name, type: wrappedElementType, values: Array(self), options: FormattingOptions()) { $0 } }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}

extension AnyColumnSlice: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
	public var description: String { columnTable(name: name, type: wrappedElementType, values: Array(self), options: FormattingOptions()) { $0 } }
	public var debugDescription: String { description }
	public var customMirror: Mirror { Mirror(self, children: ["name": name, "elements": Array(self)], displayStyle: .struct) }
}
