// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct CSVReadingOptions {
	public var hasHeaderRow: Bool
	public var nilEncodings: Set<String>
	public var trueEncodings: Set<String>
	public var falseEncodings: Set<String>
	public var floatingPointType: CSVType
	public var dateParsers: [(String) -> Date?]
	public var ignoresEmptyLines: Bool
	public var usesQuoting: Bool
	public var usesEscaping: Bool
	public private(set) var delimiter: Character
	public private(set) var escapeCharacter: Character

	public init(
		hasHeaderRow: Bool = true,
		nilEncodings: Set<String> = ["", "#N/A", "#N/A N/A", "#NA", "N/A", "NA", "NULL", "n/a", "nil", "null"],
		trueEncodings: Set<String> = ["1", "True", "TRUE", "true"],
		falseEncodings: Set<String> = ["0", "False", "FALSE", "false"],
		floatingPointType: CSVType = .double,
		ignoresEmptyLines: Bool = true,
		usesQuoting: Bool = true,
		usesEscaping: Bool = false,
		delimiter: Character = Character(","),
		escapeCharacter: Character = Character("\\")
	) {
		self.hasHeaderRow = hasHeaderRow
		self.nilEncodings = nilEncodings
		self.trueEncodings = trueEncodings
		self.falseEncodings = falseEncodings
		self.floatingPointType = floatingPointType
		self.dateParsers = [parseISO8601DateTime]
		self.ignoresEmptyLines = ignoresEmptyLines
		self.usesQuoting = usesQuoting
		self.usesEscaping = usesEscaping
		self.delimiter = delimiter
		self.escapeCharacter = escapeCharacter
	}

	public mutating func addDateParseStrategy<T>(_ strategy: T) where T: ParseStrategy, T.ParseInput == String, T.ParseOutput == Date {
		dateParsers.append { try? strategy.parse($0) }
	}
}

public struct CSVWritingOptions {
	public var includesHeader: Bool
	public var dateFormat: String? {
		didSet {
			guard let dateFormat else { return }
			dateFormatter = { date in
				let formatter = DateFormatter()
				formatter.locale = Locale(identifier: "en_US_POSIX")
				formatter.dateFormat = dateFormat
				return formatter.string(from: date)
			}
		}
	}
	public var dateFormatter: (Date) -> String
	public var nilEncoding: String
	public var trueEncoding: String
	public var falseEncoding: String
	public var newline: String
	public var delimiter: Character

	public init() {
		self.init(includesHeader: true, nilEncoding: "", trueEncoding: "true", falseEncoding: "false", newline: "\n", delimiter: ",")
	}

	public init(
		includesHeader: Bool = true,
		dateFormat: String?,
		nilEncoding: String = "",
		trueEncoding: String = "true",
		falseEncoding: String = "false",
		newline: String = "\n",
		delimiter: Character = ","
	) {
		self.init(includesHeader: includesHeader, nilEncoding: nilEncoding, trueEncoding: trueEncoding, falseEncoding: falseEncoding, newline: newline, delimiter: delimiter)
		self.dateFormat = dateFormat
		if let dateFormat {
			dateFormatter = { date in
				let formatter = DateFormatter()
				formatter.locale = Locale(identifier: "en_US_POSIX")
				formatter.dateFormat = dateFormat
				return formatter.string(from: date)
			}
		}
	}

	public init(
		includesHeader: Bool = true,
		nilEncoding: String = "",
		trueEncoding: String = "true",
		falseEncoding: String = "false",
		newline: String = "\n",
		delimiter: Character = ","
	) {
		self.includesHeader = includesHeader
		self.dateFormat = nil
		self.dateFormatter = formatWrittenDate
		self.nilEncoding = nilEncoding
		self.trueEncoding = trueEncoding
		self.falseEncoding = falseEncoding
		// macOS writes "\n" whatever the initializer is given (measured)
		self.newline = "\n"
		self.delimiter = delimiter
	}
}

public enum CSVReadingError: Error {
	case badEncoding(row: Int, column: Int, cellContents: Data)
	case unsupportedEncoding(String)
	case misplacedQuote(row: Int, column: Int)
	case wrongNumberOfColumns(row: Int, columns: Int, expected: Int)
	case failedToParse(row: Int, column: Int, type: CSVType, cellContents: Data)
	case missingColumn(columnName: String)
	case outOfBounds(requested: Int, actual: Int)
	case unsupportedColumnType(columnIndex: Int, columnName: String, type: String)

	public var row: Int {
		switch self {
		case let .badEncoding(row, _, _), let .misplacedQuote(row, _), let .wrongNumberOfColumns(row, _, _), let .failedToParse(row, _, _, _): return row
		case .unsupportedEncoding, .missingColumn, .outOfBounds, .unsupportedColumnType: return 0
		}
	}

	public var column: Int? {
		switch self {
		case let .badEncoding(_, column, _), let .misplacedQuote(_, column), let .failedToParse(_, column, _, _): return column
		case let .unsupportedColumnType(columnIndex, _, _): return columnIndex
		case .unsupportedEncoding, .wrongNumberOfColumns, .missingColumn, .outOfBounds: return nil
		}
	}
}

extension CSVReadingError: CustomStringConvertible {
	public var description: String {
		switch self {
		case let .badEncoding(row, column, contents):
			return "Bad UTF8 encoding at row \(row) column \(column): \([UInt8](contents))."
		case let .unsupportedEncoding(name):
			return "Unsupported encoding: \(name)."
		case let .misplacedQuote(row, column):
			return "Misplaced quote in row \(row), column \(column)."
		case let .wrongNumberOfColumns(row, columns, expected):
			return "Wrong number of columns at row \(row). Expected \(expected) but found \(columns)."
		case let .failedToParse(row, column, type, contents):
			return "Failed to parse row \(row), column \(column) as \(type): '\(String(decoding: contents, as: UTF8.self))'."
		case let .missingColumn(name):
			return "The CSV has no column named '\(name)'."
		case let .outOfBounds(requested, actual):
			return "The requested row \(requested) is beyond the number of rows in the file \(actual)."
		case let .unsupportedColumnType(index, name, type):
			return "The column '\(name)' at index \(index) has an unsupported type: \(type)."
		}
	}
}

extension CSVReadingError: LocalizedError {
	public var errorDescription: String? { description }
}

public enum CSVWritingError: Error {
	case badEncoding(row: Int, column: String, Data)

	public var row: Int {
		switch self {
		case let .badEncoding(row, _, _): return row
		}
	}

	public var column: String? {
		switch self {
		case let .badEncoding(_, column, _): return column
		}
	}
}

extension CSVWritingError: CustomStringConvertible {
	public var description: String {
		switch self {
		case let .badEncoding(row, column, contents):
			return "Bad encoding in row \(row), column '\(column)': \(contents.count) bytes cannot be written as UTF-8."
		}
	}
}
