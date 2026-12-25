// SPDX-License-Identifier: Apache-2.0

import Foundation

extension CSVType {
	// The CSV type that stores a Swift value type, or nil when no CSV type does.
	static func forValueType(_ type: Any.Type) -> CSVType? {
		switch type {
		case is Int.Type: return .integer
		case is Bool.Type: return .boolean
		case is Float.Type: return .float
		case is Double.Type: return .double
		case is Date.Type: return .date
		case is String.Type: return .string
		case is Data.Type: return .data
		default: return nil
		}
	}
}

extension DataFrame {
	public init(contentsOfCSVFile url: URL, columns: [String]? = nil, rows: Range<Int>? = nil, types: [String: CSVType] = [:], options: CSVReadingOptions = .init()) throws {
		try self.init(csvData: try Data(contentsOf: url), columns: columns, rows: rows, types: types, options: options)
	}

	public init(csvData data: Data, columns: [String]? = nil, rows: Range<Int>? = nil, types: [String: CSVType] = [:], options: CSVReadingOptions = .init()) throws {
		let records = try CSVParser(options: options).parse(data)
		let headerOffset = options.hasHeaderRow ? 1 : 0
		let expected = records.first?.count ?? 0
		for (row, record) in records.enumerated() where record.count != expected {
			throw CSVReadingError.wrongNumberOfColumns(row: Defaults.csvErrorRow(record: row), columns: record.count, expected: expected)
		}

		var names = [String]()
		if let header = records.first, options.hasHeaderRow {
			for (column, cell) in header.enumerated() {
				guard let name = String(data: cell, encoding: .utf8) else {
					throw CSVReadingError.badEncoding(row: 0, column: column, cellContents: cell)
				}
				names.append(name)
			}
		} else {
			names = (0 ..< expected).map { Defaults.generatedColumnName(at: $0) }
		}

		let dataRecords = Array(records.dropFirst(headerOffset))
		// A range that ends past the data is cut short; the numbers in the error count the header as a row (measured).
		let wanted = rows ?? 0 ..< dataRecords.count
		guard wanted.lowerBound >= 0, wanted.lowerBound <= dataRecords.count else {
			throw CSVReadingError.outOfBounds(requested: wanted.lowerBound + headerOffset, actual: records.count)
		}
		let rowRange = wanted.clamped(to: 0 ..< dataRecords.count)

		var selected = [Int]()
		if let columns {
			for name in columns {
				guard let index = names.firstIndex(of: name) else { throw CSVReadingError.missingColumn(columnName: name) }
				selected.append(index)
			}
		} else {
			selected = Array(names.indices)
		}
		for name in types.keys where !names.contains(name) { throw CSVReadingError.missingColumn(columnName: name) }

		self.init()
		for columnIndex in selected {
			var cells = [String?]()
			cells.reserveCapacity(rowRange.count)
			var undecodable: Int?
			for rowIndex in rowRange {
				let text = String(data: dataRecords[rowIndex][columnIndex], encoding: .utf8)
				if text == nil, undecodable == nil { undecodable = rowIndex }
				cells.append(text.flatMap { options.nilEncodings.contains($0) ? nil : $0 })
			}
			let name = names[columnIndex]
			// A column with a cell that is not UTF-8 holds the bytes of its cells (measured).
			if let rowIndex = undecodable {
				guard types[name] == nil || types[name] == .data else {
					throw CSVReadingError.badEncoding(row: Defaults.csvErrorRow(record: rowIndex + headerOffset), column: columnIndex, cellContents: dataRecords[rowIndex][columnIndex])
				}
				let bytes: [Data?] = rowRange.map { row in
					let raw = dataRecords[row][columnIndex]
					let isMissing = String(data: raw, encoding: .utf8).map { options.nilEncodings.contains($0) } ?? false
					return isMissing ? nil : raw
				}
				append(column: Column<Data>(name: name, contents: bytes))
				continue
			}
			let type = types[name] ?? CSVReader.inferType(cells, options: options)
			append(column: try CSVReader.makeColumn(
				name: name, type: type, cells: cells, options: options,
				location: { (Defaults.csvErrorRow(record: rowRange.lowerBound + $0 + headerOffset), columnIndex) }))
		}
	}

	public init<each T>(contentsOfCSVFile url: URL, columns: repeat ColumnID<each T>, rows: Range<Int>? = nil, options: CSVReadingOptions = .init()) throws {
		try self.init(csvData: try Data(contentsOf: url), columns: repeat each columns, rows: rows, options: options)
	}

	public init<each T>(csvData data: Data, columns: repeat ColumnID<each T>, rows: Range<Int>? = nil, options: CSVReadingOptions = .init()) throws {
		var names = [String]()
		var types = [String: CSVType]()
		var index = 0
		for (name, type) in CSVReader.pack(repeat each columns) {
			guard let csvType = CSVType.forValueType(type) else {
				throw CSVReadingError.unsupportedColumnType(columnIndex: index, columnName: name, type: String(describing: type))
			}
			names.append(name)
			types[name] = csvType
			index += 1
		}
		try self.init(csvData: data, columns: names, rows: rows, types: types, options: options)
	}
}

enum CSVReader {
	static func pack<each T>(_ ids: repeat ColumnID<each T>) -> [(String, Any.Type)] {
		var result = [(String, Any.Type)]()
		repeat result.append(((each ids).name, (each T).self))
		return result
	}

	static func parseInteger(_ text: String) -> Int? { Int(text) }

	static func parseFloatingPoint(_ text: String) -> Double? {
		if let value = Double(text), !value.isFinite { return value }
		guard let first = text.utf8.first, first == 0x2B || first == 0x2D || first == 0x2E || (first >= 0x30 && first <= 0x39) else { return nil }
		guard text.utf8.allSatisfy({ ($0 >= 0x30 && $0 <= 0x39) || $0 == 0x2B || $0 == 0x2D || $0 == 0x2E || $0 == 0x65 || $0 == 0x45 }) else { return nil }
		return Double(text)
	}

	// The first step of Defaults.csvInferenceOrder that parses every non-missing cell, else string.
	static func inferType(_ cells: [String?], options: CSVReadingOptions) -> CSVType {
		let present = cells.compactMap { $0 }
		guard !present.isEmpty else { return .string }
		for step in Defaults.csvInferenceOrder {
			switch step {
			case .integer: if present.allSatisfy({ parseInteger($0) != nil }) { return .integer }
			case .floatingPoint: if present.allSatisfy({ parseFloatingPoint($0) != nil }) { return options.floatingPointType == .float ? .float : .double }
			case .boolean: if present.allSatisfy({ options.trueEncodings.contains($0) || options.falseEncodings.contains($0) }) { return .boolean }
			case .date: if present.allSatisfy({ text in options.dateParsers.contains { $0(text) != nil } }) { return .date }
			}
		}
		return .string
	}

	static func makeColumn(name: String, type: CSVType, cells: [String?], options: CSVReadingOptions, location: (Int) -> (row: Int, column: Int)) throws -> AnyColumn {
		func convert<T>(_ parse: (String) -> T?) throws -> AnyColumn {
			var values = [T?]()
			values.reserveCapacity(cells.count)
			for (offset, cell) in cells.enumerated() {
				guard let cell else { values.append(nil); continue }
				guard let value = parse(cell) else {
					let place = location(offset)
					throw CSVReadingError.failedToParse(row: place.row, column: place.column, type: type, cellContents: Data(cell.utf8))
				}
				values.append(value)
			}
			return Column<T>(name: name, contents: values).eraseToAnyColumn()
		}

		switch type {
		case .integer: return try convert(parseInteger)
		case .float: return try convert { parseFloatingPoint($0).map { Float($0) } }
		case .double: return try convert(parseFloatingPoint)
		case .boolean:
			return try convert { text in
				if options.trueEncodings.contains(text) { return true }
				if options.falseEncodings.contains(text) { return false }
				return nil
			}
		case .date:
			return try convert { text in
				for parser in options.dateParsers { if let date = parser(text) { return date } }
				return nil
			}
		case .string: return try convert { $0 }
		case .data: return try convert(Defaults.csvDataValue)
		}
	}
}
