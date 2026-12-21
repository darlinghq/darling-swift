// SPDX-License-Identifier: Apache-2.0

import Foundation

// Orders two type-erased values of the same dynamic type; nil when the type has no ordering.
func lessThanAny(_ lhs: Any, _ rhs: Any) -> Bool? {
	func compare<T: Comparable>(_ type: T.Type) -> Bool? {
		guard let left = lhs as? T, let right = rhs as? T else { return nil }
		return left < right
	}
	let attempts: [() -> Bool?] = [
		{ compare(Int.self) }, { compare(Double.self) }, { compare(String.self) }, { compare(Date.self) }, { compare(Float.self) },
		{ compare(Int8.self) }, { compare(Int16.self) }, { compare(Int32.self) }, { compare(Int64.self) },
		{ compare(UInt.self) }, { compare(UInt8.self) }, { compare(UInt16.self) }, { compare(UInt32.self) }, { compare(UInt64.self) },
	]
	for attempt in attempts { if let result = attempt() { return result } }
	return nil
}

extension DataFrameProtocol {
	var frameValue: DataFrame {
		if let frame = self as? DataFrame { return frame }
		return DataFrame(DataFrame.Slice(base: base, rangeMap: rowMap))
	}

	func sortedRows(_ precedes: (Int, Int) throws -> Bool) rethrows -> DataFrame {
		let frame = frameValue
		var order = Array(0 ..< frame.shape.rows)
		try order.sort { left, right in
			if try precedes(left, right) { return true }
			if try precedes(right, left) { return false }
			return left < right
		}
		return DataFrame(DataFrame.Slice(base: frame, rangeMap: RangeMap(indices: order)))
	}

	func rowPrecedes<T>(_ column: Column<T>, order: Order, _ areOrdered: @escaping (T, T) throws -> Bool) -> (Int, Int) throws -> Bool {
		{ left, right in
			switch (column[left], column[right]) {
			case (nil, nil): return false
			case (nil, _?): return ProbeDefaults.missingValuesSortFirst(order)
			case (_?, nil): return !ProbeDefaults.missingValuesSortFirst(order)
			case let (l?, r?):
				switch order {
				case .ascending: return try areOrdered(l, r)
				case .descending: return try areOrdered(r, l)
				}
			}
		}
	}

	public func sorted(on columnName: String, order: Order = .ascending) -> DataFrame {
		let frame = frameValue
		let column = frame[columnName]
		return sortedRows { left, right in
			switch (column[left], column[right]) {
			case (nil, nil): return false
			case (nil, _?): return ProbeDefaults.missingValuesSortFirst(order)
			case (_?, nil): return !ProbeDefaults.missingValuesSortFirst(order)
			case let (l?, r?):
				guard let less = lessThanAny(l, r) else { fatalError("The values of column '\(columnName)' (\(column.wrappedElementType)) are not comparable.") }
				return order == .ascending ? less : (lessThanAny(r, l) ?? false)
			}
		}
	}

	public func sorted<T>(on columnName: String, _ type: T.Type, order: Order = .ascending) -> DataFrame where T: Comparable {
		let column = frameValue[columnName, T.self]
		let precedes = rowPrecedes(column, order: order, <)
		return sortedRows { try! precedes($0, $1) }  // `<` never throws
	}

	public func sorted<T>(on columnID: ColumnID<T>, order: Order = .ascending) -> DataFrame where T: Comparable {
		sorted(on: columnID.name, T.self, order: order)
	}

	public func sorted<T0, T1>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, order: Order = .ascending) -> DataFrame where T0: Comparable, T1: Comparable {
		let frame = frameValue
		let first = rowPrecedes(frame[columnID0], order: order, <)
		let second = rowPrecedes(frame[columnID1], order: order, <)
		return sortedRows { left, right in
			if try! first(left, right) { return true }
			if try! first(right, left) { return false }
			return try! second(left, right)
		}
	}

	public func sorted<T0, T1, T2>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, _ columnID2: ColumnID<T2>, order: Order = .ascending) -> DataFrame where T0: Comparable, T1: Comparable, T2: Comparable {
		let frame = frameValue
		let keys = [
			rowPrecedes(frame[columnID0], order: order, <),
			rowPrecedes(frame[columnID1], order: order, <),
			rowPrecedes(frame[columnID2], order: order, <),
		]
		return sortedRows { left, right in
			for key in keys {
				if try! key(left, right) { return true }
				if try! key(right, left) { return false }
			}
			return false
		}
	}

	public func sorted<T>(on columnName: String, _ type: T.Type, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows -> DataFrame {
		let column = frameValue[columnName, T.self]
		return try withoutActuallyEscaping(areInIncreasingOrder) { escaping in
			try sortedRows(rowPrecedes(column, order: .ascending, escaping))
		}
	}

	public func sorted<T>(on columnID: ColumnID<T>, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows -> DataFrame {
		try sorted(on: columnID.name, T.self, by: areInIncreasingOrder)
	}
}

extension DataFrame {
	public mutating func sort(on columnName: String, order: Order = .ascending) {
		self = sorted(on: columnName, order: order)
	}

	public mutating func sort<T>(on columnName: String, _ type: T.Type, order: Order = .ascending) where T: Comparable {
		self = sorted(on: columnName, T.self, order: order)
	}

	public mutating func sort<T>(on columnID: ColumnID<T>, order: Order = .ascending) where T: Comparable {
		self = sorted(on: columnID, order: order)
	}

	public mutating func sort<T0, T1>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, order: Order = .ascending) where T0: Comparable, T1: Comparable {
		self = sorted(on: columnID0, columnID1, order: order)
	}

	public mutating func sort<T0, T1, T2>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, _ columnID2: ColumnID<T2>, order: Order = .ascending) where T0: Comparable, T1: Comparable, T2: Comparable {
		self = sorted(on: columnID0, columnID1, columnID2, order: order)
	}

	public mutating func sort<T>(on columnID: ColumnID<T>, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows {
		self = try sorted(on: columnID, by: areInIncreasingOrder)
	}

	public mutating func sort<T>(on columnName: String, _ type: T.Type, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows {
		self = try sorted(on: columnName, T.self, by: areInIncreasingOrder)
	}
}
