// SPDX-License-Identifier: Apache-2.0

import Combine
import Foundation

public struct ColumnDecodingError: Error, LocalizedError, CustomDebugStringConvertible {
	public var columnName: String
	public var rowIndex: Int
	public var decodingError: DecodingError

	public init(columnName: String, rowIndex: Int, decodingError: DecodingError) {
		self.columnName = columnName
		self.rowIndex = rowIndex
		self.decodingError = decodingError
	}

	public var debugDescription: String {
		"Failed to decode row \(rowIndex) of column '\(columnName)': \(decodingError)"
	}

	public var errorDescription: String? { debugDescription }
}

public struct ColumnEncodingError: Error, LocalizedError, CustomDebugStringConvertible {
	public var columnName: String
	public var rowIndex: Int
	public var encodingError: EncodingError

	public init(columnName: String, rowIndex: Int, encodingError: EncodingError) {
		self.columnName = columnName
		self.rowIndex = rowIndex
		self.encodingError = encodingError
	}

	public var debugDescription: String {
		"Failed to encode row \(rowIndex) of column '\(columnName)': \(encodingError)"
	}

	public var errorDescription: String? { debugDescription }
}

extension Column {
	public func decoded<T, Decoder>(_ type: T.Type, using decoder: Decoder) throws -> Column<T> where WrappedElement == Decoder.Input, T: Decodable, Decoder: Combine.TopLevelDecoder {
		var result = Column<T>(name: name, capacity: count)
		for (row, element) in enumerated() {
			guard let element else { result.append(nil); continue }
			do {
				result.append(try decoder.decode(T.self, from: element))
			} catch let error as DecodingError {
				throw ColumnDecodingError(columnName: name, rowIndex: row, decodingError: error)
			}
		}
		return result
	}
}

extension Column where WrappedElement: Encodable {
	public func encoded<Encoder>(using encoder: Encoder) throws -> Column<Encoder.Output> where Encoder: Combine.TopLevelEncoder {
		var result = Column<Encoder.Output>(name: name, capacity: count)
		for (row, element) in enumerated() {
			guard let element else { result.append(nil); continue }
			do {
				result.append(try encoder.encode(element))
			} catch let error as EncodingError {
				throw ColumnEncodingError(columnName: name, rowIndex: row, encodingError: error)
			}
		}
		return result
	}
}

extension AnyColumn {
	public func decoded<T, Decoder>(_ type: T.Type, using decoder: Decoder) throws -> AnyColumn where T: Decodable, Decoder: Combine.TopLevelDecoder {
		try assumingType(Decoder.Input.self).decoded(T.self, using: decoder).eraseToAnyColumn()
	}

	public mutating func decode<T, Decoder>(_ type: T.Type, using decoder: Decoder) throws where T: Decodable, Decoder: Combine.TopLevelDecoder {
		self = try decoded(T.self, using: decoder)
	}

	public func encoded<T, Encoder>(_ type: T.Type, using encoder: Encoder) throws -> AnyColumn where T: Encodable, Encoder: Combine.TopLevelEncoder {
		try assumingType(T.self).encoded(using: encoder).eraseToAnyColumn()
	}

	public mutating func encode<T, Encoder>(_ type: T.Type, using encoder: Encoder) throws where T: Encodable, Encoder: Combine.TopLevelEncoder {
		self = try encoded(T.self, using: encoder)
	}
}

extension DataFrame {
	public mutating func decode<T, Decoder>(_ type: T.Type, inColumn columnName: String, using decoder: Decoder) throws where T: Decodable, Decoder: Combine.TopLevelDecoder {
		replaceColumn(columnName, with: try self[columnName].decoded(T.self, using: decoder))
	}

	public mutating func decode<T, Decoder>(_ type: T.Type, inColumn id: ColumnID<Decoder.Input>, using decoder: Decoder) throws where T: Decodable, Decoder: Combine.TopLevelDecoder {
		try decode(T.self, inColumn: id.name, using: decoder)
	}

	public mutating func encodeColumn<T, Encoder>(_ columnName: String, _ type: T.Type, using encoder: Encoder) throws where T: Encodable, Encoder: Combine.TopLevelEncoder {
		replaceColumn(columnName, with: try self[columnName].encoded(T.self, using: encoder))
	}

	public mutating func encodeColumn<T, Encoder>(_ id: ColumnID<T>, using encoder: Encoder) throws where T: Encodable, Encoder: Combine.TopLevelEncoder {
		try encodeColumn(id.name, T.self, using: encoder)
	}
}
