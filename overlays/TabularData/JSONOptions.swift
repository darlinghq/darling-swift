// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct JSONReadingOptions {
	public var dateParsers: [(String) -> Date?]

	public init() {
		dateParsers = [parseISO8601Date]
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
			return "The JSON must be an array of objects."
		case let .wrongType(row, column, expectedType, value):
			return "The value \(value) in row \(row), column '\(column)' is not of type \(expectedType)."
		case let .incompatibleValues(column):
			return "The values in column '\(column)' have incompatible types."
		case let .failedToParse(row, column, type, contents):
			return "Failed to parse '\(contents)' in row \(row), column '\(column)' as \(type)."
		}
	}
}

extension JSONReadingError: LocalizedError {
	public var errorDescription: String? { description }
}
