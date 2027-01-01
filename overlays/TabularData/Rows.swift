// SPDX-License-Identifier: Apache-2.0

import Foundation

private struct ColumnOfValues {
	let name: String
	let values: [Any?]

	func build<T>(_ prototype: T) -> AnyColumn? {
		var contents = [T?]()
		for value in values {
			guard let value else { contents.append(nil); continue }
			guard let typed = value as? T else { return nil }
			contents.append(typed)
		}
		return Column<T>(name: name, contents: contents).eraseToAnyColumn()
	}
}

// A column of the value type shared by every non-nil value, or of Any when the values mix types or the type is not a
// common one (swiftc 6.3 aborts when an existential of Any is opened here, so the types are listed).
func makeAnyColumn(name: String, values: [Any?]) -> AnyColumn {
	let builder = ColumnOfValues(name: name, values: values)
	if let first = values.lazy.compactMap({ $0 }).first {
		let column: AnyColumn?
		switch first {
		case is Int: column = builder.build(0 as Int)
		case is Double: column = builder.build(0 as Double)
		case is String: column = builder.build("")
		case is Bool: column = builder.build(false)
		case is Date: column = builder.build(Date())
		case is Data: column = builder.build(Data())
		case is Float: column = builder.build(0 as Float)
		case is Int8: column = builder.build(0 as Int8)
		case is Int16: column = builder.build(0 as Int16)
		case is Int32: column = builder.build(0 as Int32)
		case is Int64: column = builder.build(0 as Int64)
		case is UInt: column = builder.build(0 as UInt)
		case is UInt8: column = builder.build(0 as UInt8)
		case is UInt16: column = builder.build(0 as UInt16)
		case is UInt32: column = builder.build(0 as UInt32)
		case is UInt64: column = builder.build(0 as UInt64)
		case is URL: column = builder.build(URL(fileURLWithPath: "/"))
		case is UUID: column = builder.build(UUID())
		case is Decimal: column = builder.build(Decimal())
		default: column = nil
		}
		if let column { return column }
	}
	return Column<Any>(name: name, contents: values).eraseToAnyColumn()
}

extension DataFrame {
	public struct Row {
		var frame: DataFrame
		public let index: Int

		public var base: DataFrame { frame }

		init(base: DataFrame, index: Int) {
			self.frame = base
			self.index = index
		}

		public subscript<T>(position: Int, type: T.Type) -> T? {
			get { frame.columns[position].assumingType(T.self)[index] }
			set { frame.storage[position][index] = newValue }
		}

		public subscript<T>(columnName: String, type: T.Type) -> T? {
			get { frame[columnName, T.self][index] }
			set { frame.storage[requireColumn(columnName)][index] = newValue }
		}

		public subscript(columnName: String) -> Any? {
			get { frame[columnName][index] }
			set { frame.storage[requireColumn(columnName)][index] = newValue }
		}

		public subscript<T>(columnID: ColumnID<T>) -> T? {
			get { frame[columnID][index] }
			set { frame.storage[requireColumn(columnID.name)][index] = newValue }
		}

		func requireColumn(_ name: String) -> Int {
			guard let position = frame.indexOfColumn(name) else {
				fatalError("There is no column named '\(name)' in the DataFrame.")
			}
			return position
		}
	}

	public struct Rows: BidirectionalCollection, MutableCollection {
		var base: DataFrame
		var rangeMap: RangeMap

		init(base: DataFrame, rangeMap: RangeMap) {
			self.base = base
			self.rangeMap = rangeMap
		}

		public var startIndex: Int { rangeMap.startIndex }
		public var endIndex: Int { rangeMap.endIndex }
		public var count: Int { rangeMap.count }

		public func index(after i: Int) -> Int { rangeMap.index(after: i) }
		public func index(before i: Int) -> Int { rangeMap.index(before: i) }
		public func index(_ i: Int, offsetBy distance: Int) -> Int { rangeMap.index(i, offsetBy: distance) }
		public func distance(from start: Int, to end: Int) -> Int { rangeMap.distance(from: start, to: end) }

		public subscript(position: Int) -> DataFrame.Row {
			get {
				// Measured: a position in a gap reads the row of the table.
				precondition(position >= startIndex && position < endIndex, "Index out of range")
				return Row(base: base, index: position)
			}
			set {
				guard rangeMap.contains(position) else {
					// Measured: a row written into a gap is dropped.
					precondition(position >= startIndex && position < endIndex, "Index out of range")
					return
				}
				let target = position
				for column in 0 ..< base.storage.count { base.storage[column][target] = newValue[column] }
			}
		}

		public subscript(bounds: Range<Int>) -> DataFrame.Rows {
			get { Rows(base: base, rangeMap: rangeMap.within(bounds)) }
			set {
				let targets = rangeMap.within(bounds)
				precondition(newValue.count == targets.count, "A slice of rows can only be replaced by one of the same length")
				for (index, row) in zip(targets.allBaseIndices, newValue) { self[index] = row }
			}
		}

		public typealias Element = DataFrame.Row
		public typealias Index = Int
		public typealias Indices = DefaultIndices<DataFrame.Rows>
		public typealias Iterator = IndexingIterator<DataFrame.Rows>
		public typealias SubSequence = DataFrame.Rows
	}
}

extension DataFrame.Row: RandomAccessCollection, MutableCollection {
	public var startIndex: Int { 0 }
	public var endIndex: Int { frame.storage.count }

	public func index(after i: Int) -> Int { i + 1 }
	public func index(before i: Int) -> Int { i - 1 }

	public var count: Int { frame.storage.count }

	public subscript(position: Int) -> Any? {
		get { frame.storage[position][index] }
		set { frame.storage[position][index] = newValue }
	}

	public subscript(bounds: Range<Int>) -> Slice<DataFrame.Row> {
		get { Slice(base: self, bounds: bounds) }
		set { for (offset, value) in newValue.enumerated() { self[bounds.lowerBound + offset] = value } }
	}

	public typealias Element = Any?
	public typealias Index = Int
	public typealias Indices = Range<Int>
	public typealias Iterator = IndexingIterator<DataFrame.Row>
	public typealias SubSequence = Slice<DataFrame.Row>
}

extension DataFrame.Row: Hashable {
	public static func == (lhs: DataFrame.Row, rhs: DataFrame.Row) -> Bool {
		lhs.count == rhs.count && zip(lhs, rhs).allSatisfy { equalAny($0, $1) }
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(count)
		for value in self { hashAny(value, into: &hasher) }
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension DataFrame {
	@dynamicMemberLookup
	public struct Slice: DataFrameProtocol {
		var frame: DataFrame
		var rangeMap: RangeMap

		init(base: DataFrame, rangeMap: RangeMap) {
			self.frame = base
			self.rangeMap = rangeMap
		}

		public var base: DataFrame { frame }

		public var rows: DataFrame.Rows {
			get { Rows(base: frame, rangeMap: rangeMap) }
			set { frame = newValue.base }
		}

		public var columns: [AnyColumnSlice] {
			frame.storage.map { AnyColumnSlice(storage: $0.storage.slice(rows: rangeMap)) }
		}

		public var shape: (rows: Int, columns: Int) { (rows: rangeMap.count, columns: frame.storage.count) }

		public typealias ColumnType = AnyColumnSlice
	}
}

extension DataFrame.Slice {
	func columnSlice(_ index: Int) -> AnyColumnSlice {
		AnyColumnSlice(storage: frame.storage[index].storage.slice(rows: rangeMap))
	}

	func requireColumn(_ name: String) -> Int {
		guard let index = frame.indexOfColumn(name) else {
			fatalError("There is no column named '\(name)' in the DataFrame.")
		}
		return index
	}

	public subscript(dynamicMember columnName: String) -> AnyColumnSlice { self[columnName] }

	public subscript(columnName: String) -> AnyColumnSlice { columnSlice(requireColumn(columnName)) }

	public subscript<T>(columnName: String, type: T.Type) -> DiscontiguousColumnSlice<T> {
		columnSlice(requireColumn(columnName)).assumingType(T.self)
	}

	public subscript<T>(columnID: ColumnID<T>) -> DiscontiguousColumnSlice<T> { self[columnID.name, T.self] }

	public subscript<T>(column index: Int, type: T.Type) -> DiscontiguousColumnSlice<T> {
		columnSlice(index).assumingType(T.self)
	}

	public subscript<S>(columnNames: S) -> DataFrame.Slice where S: Sequence, S.Element == String {
		selecting(columnNames: columnNames)
	}

	public func filter<T>(on columnName: String, _ type: T.Type, _ isIncluded: (T?) throws -> Bool) rethrows -> DataFrame.Slice {
		let column = self[columnName, T.self]
		var kept = [Int]()
		for index in column.indices where try isIncluded(column[index]) { kept.append(index) }
		return DataFrame.Slice(base: frame, rangeMap: RangeMap(indices: kept))
	}

	public func filter<T>(on columnID: ColumnID<T>, _ isIncluded: (T?) throws -> Bool) rethrows -> DataFrame.Slice {
		try filter(on: columnID.name, T.self, isIncluded)
	}

	public func prefix(_ length: Int) -> DataFrame.Slice {
		precondition(length >= 0, "Can't take a prefix of negative length")
		return DataFrame.Slice(base: frame, rangeMap: rangeMap.sub(0 ..< Swift.min(length, rangeMap.count)))
	}

	public func prefix(through position: Int) -> DataFrame.Slice { prefix(upTo: position + 1) }
	public func prefix(upTo position: Int) -> DataFrame.Slice {
		DataFrame.Slice(base: frame, rangeMap: rangeMap.clamped(to: Swift.min(rangeMap.startIndex, position) ..< position))
	}

	public func suffix(_ length: Int) -> DataFrame.Slice {
		precondition(length >= 0, "Can't take a suffix of negative length")
		return DataFrame.Slice(base: frame, rangeMap: rangeMap.sub(Swift.max(0, rangeMap.count - length) ..< rangeMap.count))
	}

	public func suffix(from position: Int) -> DataFrame.Slice {
		DataFrame.Slice(base: frame, rangeMap: rangeMap.clamped(to: position ..< Swift.max(position, rangeMap.endIndex)))
	}

	public func selecting<S>(columnNames: S) -> DataFrame.Slice where S: Sequence, S.Element == String {
		DataFrame.Slice(base: frame.selecting(columnNames: columnNames), rangeMap: rangeMap)
	}

	public func selecting(columnNames: String...) -> DataFrame.Slice { selecting(columnNames: columnNames) }
}

extension DataFrame.Slice: Hashable {
	public static func == (lhs: DataFrame.Slice, rhs: DataFrame.Slice) -> Bool { lhs.columns == rhs.columns }

	public func hash(into hasher: inout Hasher) {
		hasher.combine(shape.rows)
		for column in columns { hasher.combine(column) }
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}
