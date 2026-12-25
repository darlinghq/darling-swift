// SPDX-License-Identifier: Apache-2.0

import Foundation

public protocol DataFrameProtocol {
	associatedtype ColumnType: AnyColumnProtocol

	var base: DataFrame { get }
	var rows: DataFrame.Rows { get set }
	var columns: [Self.ColumnType] { get }
	var shape: (rows: Int, columns: Int) { get }
	subscript(range: Range<Int>) -> DataFrame.Slice { get set }
}

@dynamicMemberLookup
public struct DataFrame: DataFrameProtocol {
	var storage: [AnyColumn] = []
	var aliases: [String: [String]] = [:]

	public var columns: [AnyColumn] { storage }

	public var rows: DataFrame.Rows {
		get { Rows(base: self, rangeMap: nil, bounds: 0 ..< shape.rows) }
		set { self = newValue.base }
	}

	public var shape: (rows: Int, columns: Int) { (rows: storage.first?.count ?? 0, columns: storage.count) }

	public init() {}

	public init<S>(columns: S) where S: Sequence, S.Element == AnyColumn {
		for column in columns { append(column: column) }
	}

	public init(_ other: DataFrame.Slice) {
		self.init(columns: other.columns.map { $0.storage.column() })
		aliases = other.base.aliases
	}

	public func indexOfColumn(_ columnName: String) -> Int? {
		storage.firstIndex { $0.name == columnName }
	}

	@inlinable public func containsColumn<T>(_ id: ColumnID<T>) -> Bool {
		guard let index = indexOfColumn(id.name) else { return false }
		return columns[index].wrappedElementType == T.self
	}

	@inlinable public func containsColumn<T>(_ name: String, _ type: T.Type) -> Bool {
		guard let index = indexOfColumn(name) else { return false }
		return columns[index].wrappedElementType == T.self
	}

	@inlinable public func containsColumn(_ name: String) -> Bool {
		indexOfColumn(name) != nil
	}

	public func columnNames(forAlias alias: String) -> [String] { aliases[alias] ?? [] }

	public mutating func addAlias(_ alias: String, forColumn columnName: String) {
		precondition(indexOfColumn(columnName) != nil, "There is no column named '\(columnName)' in the DataFrame.")
		var names = aliases[alias] ?? []
		if !names.contains(columnName) { names.append(columnName) }
		aliases[alias] = names
	}

	public mutating func removeAlias(_ alias: String) {
		aliases[alias] = nil
	}

	func requireRowCount(_ count: Int, forColumn name: String) {
		precondition(storage.isEmpty || count == shape.rows, "The column '\(name)' has \(count) rows but the DataFrame has \(shape.rows).")
	}

	public mutating func append<T>(column: Column<T>) {
		append(column: column.eraseToAnyColumn())
	}

	public mutating func append(column: AnyColumn) {
		requireRowCount(column.count, forColumn: column.name)
		var column = column
		let name = column.name
		var suffix = 0
		while !name.isEmpty, indexOfColumn(column.name) != nil {
			suffix += 1
			column.name = "\(name).\(suffix)"
		}
		storage.append(column)
	}

	public mutating func insert<T>(column: Column<T>, at index: Int) {
		insert(column: column.eraseToAnyColumn(), at: index)
	}

	public mutating func insert(column: AnyColumn, at index: Int) {
		requireRowCount(column.count, forColumn: column.name)
		storage.insert(column, at: index)
	}

	@discardableResult
	public mutating func removeColumn<T>(_ id: ColumnID<T>) -> Column<T> {
		removeColumn(id.name).assumingType(T.self)
	}

	@discardableResult
	public mutating func removeColumn(_ name: String) -> AnyColumn {
		guard let index = indexOfColumn(name) else {
			fatalError("There is no column named '\(name)' in the DataFrame.")
		}
		for (alias, names) in aliases {
			let remaining = names.filter { $0 != name }
			aliases[alias] = remaining.isEmpty ? nil : remaining
		}
		return storage.remove(at: index)
	}

	public mutating func renameColumn(_ name: String, to newName: String) {
		guard let index = indexOfColumn(name) else {
			fatalError("There is no column named '\(name)' in the DataFrame.")
		}
		storage[index].name = newName
		for (alias, names) in aliases { aliases[alias] = names.map { $0 == name ? newName : $0 } }
	}

	public mutating func replaceColumn(_ name: String, with newColumn: AnyColumn) {
		guard let index = indexOfColumn(name) else {
			fatalError("There is no column named '\(name)' in the DataFrame.")
		}
		precondition(newColumn.count == shape.rows, "The replacement column '\(newColumn.name)' has \(newColumn.count) rows but the DataFrame has \(shape.rows).")
		storage[index] = newColumn
	}

	public mutating func replaceColumn<T>(_ id: ColumnID<T>, with newColumn: AnyColumn) {
		replaceColumn(id.name, with: newColumn)
	}

	public mutating func replaceColumn<T>(_ name: String, with newColumn: Column<T>) {
		replaceColumn(name, with: newColumn.eraseToAnyColumn())
	}

	public mutating func replaceColumn<T, U>(_ id: ColumnID<T>, with newColumn: Column<U>) {
		replaceColumn(id.name, with: newColumn.eraseToAnyColumn())
	}

	public mutating func transformColumn<From, To>(_ id: ColumnID<From>, _ transform: (From?) throws -> To?) rethrows {
		try transformColumn(id.name, transform)
	}

	public mutating func transformColumn<From, To>(_ id: ColumnID<From>, _ transform: (From) throws -> To?) rethrows {
		try transformColumn(id.name, transform)
	}

	public mutating func transformColumn<From, To>(_ name: String, _ transform: (From?) throws -> To?) rethrows {
		let source = columnForTransform(name, From.self)
		replaceColumn(name, with: try source.map(transform).eraseToAnyColumn())
	}

	public mutating func transformColumn<From, To>(_ name: String, _ transform: (From) throws -> To?) rethrows {
		let source = columnForTransform(name, From.self)
		replaceColumn(name, with: try source.mapNonNil(transform).eraseToAnyColumn())
	}

	func columnForTransform<From>(_ name: String, _ type: From.Type) -> Column<From> {
		guard let index = indexOfColumn(name) else {
			fatalError("There is no column named '\(name)' in the DataFrame.")
		}
		return storage[index].assumingType(From.self)
	}

	public func selecting<S>(columnNames: S) -> DataFrame where S: Sequence, S.Element == String {
		var result = DataFrame()
		for name in columnNames {
			guard let index = indexOfColumn(name) else {
				fatalError("There is no column named '\(name)' in the DataFrame.")
			}
			result.append(column: storage[index])
		}
		return result
	}

	public func selecting(columnNames: String...) -> DataFrame {
		selecting(columnNames: columnNames)
	}

	public typealias ColumnType = AnyColumn
}

extension DataFrame {
	public var base: DataFrame { self }

	public subscript(dynamicMember columnName: String) -> AnyColumn {
		get { self[columnName] }
		set { self[columnName] = newValue }
	}

	public subscript(columnName: String) -> AnyColumn {
		get {
			guard let columnIndex = indexOfColumn(columnName) else {
				fatalError("There is no column named '\(columnName)' in the DataFrame.")
			}
			return columns[columnIndex]
		}
		set {
			if indexOfColumn(columnName) != nil {
				replaceColumn(columnName, with: newValue)
			} else {
				var newColumn = newValue
				newColumn.name = columnName
				append(column: newColumn)
			}
		}
	}

	@_disfavoredOverload
	public subscript<T>(columnName: String, type: T.Type = T.self) -> [T?] {
		get {
			guard let columnIndex = indexOfColumn(columnName) else {
				fatalError("There is no column named '\(columnName)' in the DataFrame.")
			}
			return Array(self[column: columnIndex, T.self])
		}
		set {
			if indexOfColumn(columnName) != nil {
				replaceColumn(columnName, with: Column(name: columnName, contents: newValue).eraseToAnyColumn())
			} else {
				append(column: Column(name: columnName, contents: newValue))
			}
		}
	}

	public subscript<T>(columnName: String, type: T.Type) -> Column<T> {
		get {
			guard let columnIndex = indexOfColumn(columnName) else {
				fatalError("There is no column named '\(columnName)' in the DataFrame.")
			}
			return self[column: columnIndex, T.self]
		}
		set {
			if indexOfColumn(columnName) != nil {
				replaceColumn(columnName, with: newValue.eraseToAnyColumn())
			} else {
				var newColumn = newValue
				newColumn.name = columnName
				append(column: newColumn)
			}
		}
	}

	public subscript<T>(id: ColumnID<T>) -> Column<T> {
		get { self[id.name, T.self] }
		set {
			if indexOfColumn(id.name) != nil {
				replaceColumn(id.name, with: newValue.eraseToAnyColumn())
			} else {
				var newColumn = newValue
				newColumn.name = id.name
				append(column: newColumn)
			}
		}
	}

	public subscript<S>(columnNames: S) -> DataFrame where S: Sequence, S.Element == String {
		selecting(columnNames: columnNames)
	}

	public subscript(column index: Int) -> AnyColumn {
		get { columns[index] }
		set {
			precondition(newValue.count == shape.rows, "The replacement column has \(newValue.count) rows but the DataFrame has \(shape.rows).")
			storage[index] = newValue
		}
	}

	public subscript<T>(column index: Int, type: T.Type) -> Column<T> {
		get { columns[index].assumingType(T.self) }
		set {
			precondition(newValue.count == shape.rows, "The replacement column has \(newValue.count) rows but the DataFrame has \(shape.rows).")
			storage[index] = newValue.eraseToAnyColumn()
		}
	}

	public subscript<C>(mask: C) -> DataFrame.Slice where C: Collection, C.Element == Bool {
		precondition(mask.count == shape.rows, "The mask must have one entry per row")
		let kept = mask.enumerated().filter { $0.element }.map { $0.offset }
		return Slice(base: self, rangeMap: RangeMap(indices: kept))
	}
}

extension DataFrame: Hashable {
	public static func == (lhs: DataFrame, rhs: DataFrame) -> Bool { lhs.storage == rhs.storage }

	public func hash(into hasher: inout Hasher) {
		hasher.combine(storage.count)
		for column in storage { hasher.combine(column) }
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension DataFrame: ExpressibleByDictionaryLiteral {
	public init(dictionaryLiteral elements: (String, [Any?])...) {
		self.init()
		for (name, values) in elements { append(column: makeAnyColumn(name: name, values: values)) }
	}

	public typealias Key = String
	public typealias Value = [Any?]
}
