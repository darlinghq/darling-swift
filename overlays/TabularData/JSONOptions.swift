// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct JSONReadingOptions {
	public var dateParsers: [(String) -> Date?]

	public init() {
		dateParsers = [parseISO8601DateTime, parseISO8601DateOnly]
	}

	public mutating func addDateParseStrategy<T>(_ strategy: T) where T: ParseStrategy, T.ParseInput == String, T.ParseOutput == Date {
		dateParsers.append { try? strategy.parse($0) }
	}
}

public struct JSONWritingOptions {
	public var sortKeys: Bool
	public var prettyPrint: Bool
	public var dateFormatter: (Date) -> String

	public init() {
		sortKeys = false
		prettyPrint = false
		dateFormatter = formatISO8601Date
	}
}

public enum JSONReadingError: Error {
	case unsupportedStructure
	case wrongType(row: Int, column: String, expectedType: JSONType, value: any Sendable)
	case incompatibleValues(column: String)
	case failedToParse(row: Int, column: String, type: JSONType, contents: String)
}

extension JSONReadingError: CustomStringConvertible {
	public var description: String {
		switch self {
		case .unsupportedStructure:
			return "Usupported JSON structure. Top-level object must be a sequence."  // sic, as measured (X142)
		case let .wrongType(row, column, expectedType, value):
			// macOS says "boolean" when an integer was expected (measured).
			let expected = expectedType == .integer ? "boolean" : "\(expectedType)"
			return "Wrong type for value '\(value)' at row \(row), column '\(column)'. Expected a value of type \(expected)."
		case let .incompatibleValues(column):
			return "Incompatible values in column '\(column)'. All values in a given column must have the same type."
		case let .failedToParse(row, column, type, contents):
			return "Failed to parse value at row \(row) column '\(column)' as \(type). Cell contents are '\(contents)'."
		}
	}
}

extension JSONReadingError: LocalizedError {
	public var errorDescription: String? { description }
}
