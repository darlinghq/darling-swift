// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrame {
	// Each row becomes one row per element of the collection in the column, the other columns repeated; a missing or empty
	// collection leaves one row with a missing element.
	public mutating func explodeColumn<T>(_ id: ColumnID<T>) where T: Collection {
		self = explodingColumn(id.name, T.self)
	}

	public mutating func explodeColumn<T>(_ name: String, _ type: T.Type) where T: Collection {
		self = explodingColumn(name, T.self)
	}

	public func explodingColumn<T>(_ name: String, _ type: T.Type) -> DataFrame where T: Collection {
		guard let target = indexOfColumn(name) else { fatalError("There is no column named '\(name)' in the DataFrame.") }
		let source = storage[target].assumingType(T.self)
		var rowSources = [Int?]()
		var elements = [T.Element?]()
		for row in 0 ..< source.count {
			if let collection = source[row], !collection.isEmpty {
				for element in collection { rowSources.append(row); elements.append(element) }
			} else {
				rowSources.append(row)
				elements.append(nil)
			}
		}
		var result = DataFrame()
		for (index, column) in storage.enumerated() {
			result.append(column: index == target ? Column<T.Element>(name: name, contents: elements).eraseToAnyColumn() : column.gather(rowSources))
		}
		return result
	}

	public func explodingColumn<T>(_ id: ColumnID<T>) -> DataFrame where T: Collection {
		explodingColumn(id.name, T.self)
	}

	public mutating func combineColumns<E1, E2, R>(_ columnName1: String, _ columnName2: String, into newColumnName: String, transform: (E1?, E2?) throws -> R?) rethrows {
		let first = self[columnName1, E1.self]
		let second = self[columnName2, E2.self]
		var values = [R?]()
		for row in 0 ..< first.count { values.append(try transform(first[row], second[row])) }
		append(column: Column(name: newColumnName, contents: values))
	}

	public mutating func combineColumns<E1, E2, R>(_ columnID1: ColumnID<E1>, _ columnID2: ColumnID<E2>, into newColumnName: String, transform: (E1?, E2?) throws -> R?) rethrows {
		try combineColumns(columnID1.name, columnID2.name, into: newColumnName, transform: transform)
	}

	public mutating func combineColumns<E1, E2, E3, R>(_ columnName1: String, _ columnName2: String, _ columnName3: String, into newColumnName: String, transform: (E1?, E2?, E3?) throws -> R?) rethrows {
		let first = self[columnName1, E1.self]
		let second = self[columnName2, E2.self]
		let third = self[columnName3, E3.self]
		var values = [R?]()
		for row in 0 ..< first.count { values.append(try transform(first[row], second[row], third[row])) }
		append(column: Column(name: newColumnName, contents: values))
	}

	public mutating func combineColumns<E1, E2, E3, R>(_ columnID1: ColumnID<E1>, _ columnID2: ColumnID<E2>, _ columnID3: ColumnID<E3>, into newColumnName: String, transform: (E1?, E2?, E3?) throws -> R?) rethrows {
		try combineColumns(columnID1.name, columnID2.name, columnID3.name, into: newColumnName, transform: transform)
	}
}

public enum SFrameReadingError: Error {
	case missingArchive
	case badArchive(String)
	case unsupportedArchive(String)
	case unsupportedType(Int)
	case unsupportedLayout(String)
	case badEncoding(String)
	case missingColumn(String)
}

extension SFrameReadingError: CustomStringConvertible {
	public var description: String {
		switch self {
		case .missingArchive: return "There is no SFrame archive at the given location."
		case let .badArchive(reason): return "The SFrame archive is malformed: \(reason)."
		case let .unsupportedArchive(reason): return "The SFrame archive is not supported: \(reason)."
		case let .unsupportedType(code): return "The SFrame column type \(code) is not supported."
		case let .unsupportedLayout(reason): return "The SFrame layout is not supported: \(reason)."
		case let .badEncoding(reason): return "The SFrame text is not valid UTF-8: \(reason)."
		case let .missingColumn(name): return "The SFrame has no column named '\(name)'."
		}
	}
}

extension SFrameReadingError: LocalizedError {
	public var errorDescription: String? { description }
}

extension DataFrame {
	// The SFrame file format is not documented publicly, so this reports a missing archive and otherwise that the
	// archive cannot be read.
	public init(contentsOfSFrameDirectory url: URL, columns: [String]? = nil, rows: Range<Int>? = nil) throws {
		var isDirectory: ObjCBool = false
		guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
			throw SFrameReadingError.missingArchive
		}
		throw SFrameReadingError.unsupportedArchive("reading SFrame directories is not implemented")
	}
}
