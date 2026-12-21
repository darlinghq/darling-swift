// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public var isEmpty: Bool { shape.rows == 0 }

	var rowMap: RangeMap {
		(self as? DataFrame.Slice)?.rangeMap ?? RangeMap([0 ..< shape.rows])
	}

	public subscript(range: Range<Int>) -> DataFrame.Slice {
		get {
			precondition(range.lowerBound >= 0 && range.upperBound <= shape.rows, "Range out of bounds")
			return DataFrame.Slice(base: base, rangeMap: rowMap.sub(range))
		}
		set {
			precondition(newValue.shape.rows == range.count, "A range of rows can only be replaced by one of the same length")
			var updated = rows
			for (offset, row) in newValue.rows.enumerated() { updated[range.lowerBound + offset] = row }
			if var slice = self as? DataFrame.Slice {
				slice.rows = updated
				self = slice as! Self
			} else {
				self = updated.base as! Self
			}
		}
	}

	public subscript<R>(r: R) -> DataFrame.Slice where R: RangeExpression, R.Bound == Int {
		get { self[r.relative(to: 0 ..< shape.rows)] }
		set { self[r.relative(to: 0 ..< shape.rows)] = newValue }
	}
}

extension DataFrame {
	func rowValues(at index: Int) -> [Any?] { storage.map { $0[index] } }

	public mutating func append(row: DataFrame.Row) {
		precondition(row.count == storage.count, "The row has \(row.count) values but the DataFrame has \(storage.count) columns.")
		for column in 0 ..< storage.count { storage[column].append(row[column]) }
	}

	public mutating func append(row: Any?...) {
		precondition(row.count == storage.count, "The row has \(row.count) values but the DataFrame has \(storage.count) columns.")
		for column in 0 ..< storage.count { storage[column].append(row[column]) }
	}

	public mutating func append(valuesByColumn dictionary: [String: Any?]) {
		for name in dictionary.keys {
			precondition(indexOfColumn(name) != nil, "There is no column named '\(name)' in the DataFrame.")
		}
		for column in 0 ..< storage.count {
			storage[column].append(dictionary[storage[column].name] ?? nil)
		}
	}

	public mutating func appendEmptyRow() {
		for column in 0 ..< storage.count { storage[column].append(nil) }
	}

	public mutating func insert(row: DataFrame.Row, at index: Int) {
		precondition(row.count == storage.count, "The row has \(row.count) values but the DataFrame has \(storage.count) columns.")
		precondition(index >= 0 && index <= shape.rows, "Row index out of range")
		for column in 0 ..< storage.count {
			var values = Array(storage[column])
			values.insert(row[column], at: index)
			var replacement = storage[column].prototype.makeColumn(capacity: values.count)
			replacement.append(contentsOf: values)
			storage[column] = replacement
		}
	}

	public mutating func removeRow(at index: Int) {
		precondition(index >= 0 && index < shape.rows, "Row index out of range")
		for column in 0 ..< storage.count { storage[column].remove(at: index) }
	}

	public func prefix(_ maxLength: Int) -> DataFrame.Slice {
		precondition(maxLength >= 0, "Can't take a prefix of negative length")
		return DataFrame.Slice(base: self, rangeMap: RangeMap([0 ..< Swift.min(maxLength, shape.rows)]))
	}

	public func suffix(_ maxLength: Int) -> DataFrame.Slice {
		precondition(maxLength >= 0, "Can't take a suffix of negative length")
		return DataFrame.Slice(base: self, rangeMap: RangeMap([Swift.max(0, shape.rows - maxLength) ..< shape.rows]))
	}

	public mutating func append(rowsOf other: DataFrame) {
		append(other)
	}

	public mutating func append(_ other: DataFrame) {
		if storage.isEmpty {
			self = other
			return
		}
		for index in 0 ..< storage.count {
			let name = storage[index].name
			guard let source = other.indexOfColumn(name) else {
				fatalError("The DataFrame to append has no column named '\(name)'.")
			}
			precondition(
				other.storage[source].wrappedElementType == storage[index].wrappedElementType,
				"The column '\(name)' has type \(storage[index].wrappedElementType) but the DataFrame to append has \(other.storage[source].wrappedElementType)."
			)
			storage[index].append(contentsOf: other.storage[source])
		}
	}

	public mutating func append(_ other: DataFrame.Slice) {
		append(DataFrame(other))
	}

	public func filter<T>(on columnName: String, _ type: T.Type, _ isIncluded: (T?) throws -> Bool) rethrows -> DataFrame.Slice {
		let column = self[columnName, T.self]
		var kept = [Int]()
		for index in 0 ..< column.count where try isIncluded(column[index]) { kept.append(index) }
		return DataFrame.Slice(base: self, rangeMap: RangeMap(indices: kept))
	}

	public func filter<T>(on columnID: ColumnID<T>, _ isIncluded: (T?) throws -> Bool) rethrows -> DataFrame.Slice {
		try filter(on: columnID.name, T.self, isIncluded)
	}

	public func filter(_ isIncluded: (DataFrame.Row) throws -> Bool) rethrows -> DataFrame.Slice {
		var kept = [Int]()
		for index in 0 ..< shape.rows where try isIncluded(Row(base: self, index: index)) { kept.append(index) }
		return DataFrame.Slice(base: self, rangeMap: RangeMap(indices: kept))
	}

	public subscript(row index: Int) -> DataFrame.Row {
		get {
			precondition(index >= 0 && index < shape.rows, "Row index out of range")
			return Row(base: self, index: index)
		}
		set {
			precondition(index >= 0 && index < shape.rows, "Row index out of range")
			for column in 0 ..< storage.count { storage[column][index] = newValue[column] }
		}
	}
}
