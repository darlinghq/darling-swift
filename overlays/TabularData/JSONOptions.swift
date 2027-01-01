// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct JSONReadingOptions {
	public var dateParsers: [(String) -> Date?]

	public init() {
		dateParsers = [parseJSONDateTime, parseISO8601DateOnly]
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
		dateFormatter = formatWrittenDate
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
			return "The JSON must be an array of objects, one for each row."
		case let .wrongType(row, column, expectedType, value):
			return "Row \(row), column '\(column)': '\(value)' is not of the type \(expectedType)."
		case let .incompatibleValues(column):
			return "Column '\(column)' mixes values of different types."
		case let .failedToParse(row, column, type, contents):
			return "Row \(row), column '\(column)': '\(contents)' cannot be read as \(type)."
		}
	}
}

extension JSONReadingError: LocalizedError {
	public var errorDescription: String? { description }
}
