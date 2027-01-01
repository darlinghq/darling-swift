// SPDX-License-Identifier: Apache-2.0

import Foundation

protocol AnyColumnStorage {
	var name: String { get set }
	var count: Int { get }
	var missingCount: Int { get }
	var wrappedElementType: any Any.Type { get }
	var prototype: any AnyColumnPrototype { get }
	func isNil(at index: Int) -> Bool
	func element(at index: Int) -> Any?
	mutating func set(_ value: Any?, at index: Int)
	mutating func append(_ value: Any?)
	mutating func append(contentsOf other: any AnyColumnSliceStorage)
	mutating func remove(at index: Int)
	func slice(_ range: Range<Int>) -> any AnyColumnSliceStorage
	func slice(rows: RangeMap) -> any AnyColumnSliceStorage
	func gather(_ indices: [Int?]) -> AnyColumn
	func isEqual(to other: any AnyColumnStorage) -> Bool
	func hash(into hasher: inout Hasher)
}

protocol AnyColumnSliceStorage {
	var name: String { get set }
	var rows: RangeMap { get }
	var missingCount: Int { get }
	var wrappedElementType: any Any.Type { get }
	func isNil(at index: Int) -> Bool
	func element(at index: Int) -> Any?
	mutating func set(_ value: Any?, at index: Int)
	func slice(_ range: Range<Int>) -> any AnyColumnSliceStorage
	func slice(rows: RangeMap) -> any AnyColumnSliceStorage
	func distinct() -> any AnyColumnSliceStorage
	func column() -> AnyColumn
	func isEqual(to other: any AnyColumnSliceStorage) -> Bool
	func hash(into hasher: inout Hasher)
}

// A column of the prototype's element type. Every value has that type.
func makeColumn(like prototype: any AnyColumnPrototype, name: String, values: [Any?]) -> AnyColumn {
	var column = prototype.makeColumn(capacity: values.count)
	column.name = name
	for value in values { column.append(value) }
	return column
}

func castElement<T>(_ value: Any?, to type: T.Type) -> T? {
	guard let value else { return nil }
	guard let typed = value as? T else {
		fatalError("Cannot store a value of type \(Swift.type(of: value)) in a column of \(T.self)")
	}
	return typed
}

func hashAny(_ value: Any?, into hasher: inout Hasher) {
	guard let value else { hasher.combine(0 as UInt8); return }
	hasher.combine(1 as UInt8)
	if let hashable = value as? AnyHashable { hasher.combine(hashable) }
}

func equalAny(_ lhs: Any?, _ rhs: Any?) -> Bool {
	switch (lhs, rhs) {
	case (nil, nil): return true
	case let (l?, r?):
		if let lh = l as? AnyHashable, let rh = r as? AnyHashable { return lh == rh }
		if let list = l as? [Any?], let other = r as? [Any?] {
			return list.count == other.count && zip(list, other).allSatisfy { equalAny($0, $1) }
		}
		if let map = l as? [String: Any?], let other = r as? [String: Any?] {
			return map.count == other.count && map.allSatisfy { key, value in other[key].map { equalAny(value, $0) } ?? false }
		}
		return false
	default: return false
	}
}

struct ColumnStorage<T>: AnyColumnStorage {
	var column: Column<T>

	var name: String {
		get { column.name }
		set { column.name = newValue }
	}
	var count: Int { column.count }
	var missingCount: Int { column.missingCount }
	var wrappedElementType: any Any.Type { T.self }
	var prototype: any AnyColumnPrototype { column.prototype }

	func isNil(at index: Int) -> Bool { column.isNil(at: index) }
	func element(at index: Int) -> Any? { column[index] as Any? }
	mutating func set(_ value: Any?, at index: Int) { column[index] = castElement(value, to: T.self) }
	mutating func append(_ value: Any?) { column.append(castElement(value, to: T.self)) }

	mutating func append(contentsOf other: any AnyColumnSliceStorage) {
		precondition(other.wrappedElementType == T.self, "Cannot append a column of \(other.wrappedElementType) to a column of \(T.self)")
		for index in other.rows.allBaseIndices { column.append(castElement(other.element(at: index), to: T.self)) }
	}

	mutating func remove(at index: Int) { column.remove(at: index) }

	func slice(_ range: Range<Int>) -> any AnyColumnSliceStorage {
		SliceStorage(slice: DiscontiguousColumnSlice(column: column, ranges: [range]))
	}

	func slice(rows: RangeMap) -> any AnyColumnSliceStorage {
		SliceStorage(slice: DiscontiguousColumnSlice(column: column, rangeMap: rows))
	}

	func gather(_ indices: [Int?]) -> AnyColumn {
		Column<T>(name: column.name, contents: indices.map { $0.flatMap { column[$0] } }).eraseToAnyColumn()
	}

	func isEqual(to other: any AnyColumnStorage) -> Bool {
		guard other.wrappedElementType == T.self, other.name == name, other.count == count else { return false }
		return (0 ..< count).allSatisfy { equalAny(element(at: $0), other.element(at: $0)) }
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(name)
		hasher.combine(count)
		for index in 0 ..< count { hashAny(element(at: index), into: &hasher) }
	}
}

struct SliceStorage<T>: AnyColumnSliceStorage {
	var slice: DiscontiguousColumnSlice<T>

	var name: String {
		get { slice.name }
		set { slice.name = newValue }
	}
	var rows: RangeMap { slice.rangeMap }
	var missingCount: Int { slice.missingCount }
	var wrappedElementType: any Any.Type { T.self }

	func isNil(at index: Int) -> Bool { slice.isNil(at: index) }
	func element(at index: Int) -> Any? { slice.column[index] as Any? }  // any base row: a gap reads through
	mutating func set(_ value: Any?, at index: Int) { slice[index] = castElement(value, to: T.self) }

	func slice(_ range: Range<Int>) -> any AnyColumnSliceStorage {
		SliceStorage(slice: slice[range])
	}

	func slice(rows: RangeMap) -> any AnyColumnSliceStorage {
		SliceStorage(slice: DiscontiguousColumnSlice(column: slice.column, rangeMap: rows))
	}

	func distinct() -> any AnyColumnSliceStorage {
		var seen = Set<AnyHashable?>()
		var kept = [Int]()
		for index in rows.allBaseIndices {
			let value = element(at: index)
			let hashable = value.flatMap { $0 as? AnyHashable }
			// Values that cannot be compared (not hashable, NaN) are all kept.
			if value != nil, hashable.map({ !isFindable($0) }) ?? true {
				kept.append(index)
				continue
			}
			if seen.insert(hashable).inserted { kept.append(index) }
		}
		return slice(rows: RangeMap(indices: kept))
	}

	func column() -> AnyColumn { Column(name: slice.name, contents: Array(slice)).eraseToAnyColumn() }

	func isEqual(to other: any AnyColumnSliceStorage) -> Bool {
		guard other.wrappedElementType == T.self, other.name == name, other.rows.count == rows.count else { return false }
		return zip(rows.allBaseIndices, other.rows.allBaseIndices).allSatisfy { equalAny(element(at: $0), other.element(at: $1)) }
	}

	func hash(into hasher: inout Hasher) {
		hasher.combine(name)
		hasher.combine(rows.count)
		for index in rows.allBaseIndices { hashAny(element(at: index), into: &hasher) }
	}
}

public struct AnyColumn: AnyColumnProtocol, Hashable {
	var storage: any AnyColumnStorage

	init<T>(_ column: Column<T>) {
		self.storage = ColumnStorage(column: column)
	}

	public var name: String {
		get { storage.name }
		set { storage.name = newValue }
	}

	public var wrappedElementType: any Any.Type { storage.wrappedElementType }
	public var prototype: any AnyColumnPrototype { storage.prototype }
	public var count: Int { storage.count }
	public var missingCount: Int { storage.missingCount }

	public func assumingType<T>(_ type: T.Type) -> Column<T> {
		guard let typed = storage as? ColumnStorage<T> else {
			fatalError("The column '\(name)' holds \(wrappedElementType), not \(T.self)")
		}
		return typed.column
	}

	public func isNil(at index: Int) -> Bool { storage.isNil(at: index) }

	public mutating func append(_ element: Any?) { storage.append(element) }

	public mutating func append(contentsOf other: AnyColumn) {
		storage.append(contentsOf: other.storage.slice(0 ..< other.count))
	}

	public mutating func append(contentsOf other: AnyColumnSlice) {
		storage.append(contentsOf: other.storage)
	}

	public mutating func remove(at index: Int) { storage.remove(at: index) }

	mutating func append(contentsOf values: [Any?]) {
		for value in values { append(value) }
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension AnyColumn: RandomAccessCollection, MutableCollection {
	public var startIndex: Int { 0 }
	public var endIndex: Int { count }

	public func index(after i: Int) -> Int { i + 1 }
	public func index(before i: Int) -> Int { i - 1 }

	public subscript(position: Int) -> Any? {
		get { storage.element(at: position) }
		set { storage.set(newValue, at: position) }
	}

	public subscript(range: Range<Int>) -> AnyColumnSlice {
		get {
			precondition(range.lowerBound >= 0 && range.upperBound <= count, "Range out of bounds")
			return AnyColumnSlice(storage: storage.slice(range))
		}
		set {
			precondition(newValue.count == range.count, "A column slice can only be replaced by one of the same length")
			for (offset, value) in newValue.enumerated() { storage.set(value, at: range.lowerBound + offset) }
		}
	}

	public subscript<C>(mask: C) -> AnyColumnSlice where C: Collection, C.Element == Bool {
		precondition(mask.count == count, "The mask must have one entry per element")
		return AnyColumnSlice(storage: storage.slice(rows: RangeMap(indices: mask.enumerated().filter { $0.element }.map { $0.offset })))
	}

	public static func == (lhs: AnyColumn, rhs: AnyColumn) -> Bool { lhs.storage.isEqual(to: rhs.storage) }
	public func hash(into hasher: inout Hasher) { storage.hash(into: &hasher) }

	public typealias Element = Any?
	public typealias Index = Int
	public typealias Indices = Range<Int>
	public typealias Iterator = IndexingIterator<AnyColumn>
	public typealias SubSequence = AnyColumnSlice
}

extension AnyColumn {
	// A column of the same type whose element at i is this column's element at indices[i], or nil when indices[i] is nil.
	func gather(_ indices: [Int?]) -> AnyColumn { storage.gather(indices) }

	public func distinct() -> AnyColumnSlice {
		AnyColumnSlice(storage: storage.slice(0 ..< count).distinct())
	}
}

public struct AnyColumnSlice: AnyColumnProtocol, Hashable {
	var storage: any AnyColumnSliceStorage

	init(storage: any AnyColumnSliceStorage) {
		self.storage = storage
	}

	init<T>(_ slice: DiscontiguousColumnSlice<T>) {
		self.storage = SliceStorage(slice: slice)
	}

	public var name: String {
		get { storage.name }
		set { storage.name = newValue }
	}

	public var wrappedElementType: any Any.Type { storage.wrappedElementType }
	public var count: Int { storage.rows.count }
	public var missingCount: Int { storage.missingCount }

	public func assumingType<T>(_ type: T.Type) -> DiscontiguousColumnSlice<T> {
		guard let typed = storage as? SliceStorage<T> else {
			fatalError("The column slice '\(name)' holds \(wrappedElementType), not \(T.self)")
		}
		return typed.slice
	}

	public func isNil(at index: Int) -> Bool { storage.isNil(at: index) }

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension AnyColumnSlice: RandomAccessCollection, MutableCollection {
	public var startIndex: Int { storage.rows.startIndex }
	public var endIndex: Int { storage.rows.endIndex }

	public func index(after i: Int) -> Int { storage.rows.index(after: i) }
	public func index(before i: Int) -> Int { storage.rows.index(before: i) }
	// Measured: unlike index(after:), these count in plain integers, gaps included.
	public func index(_ i: Int, offsetBy distance: Int) -> Int { i + distance }
	public func distance(from start: Int, to end: Int) -> Int { end - start }

	public subscript(position: Int) -> Any? {
		get {
			// Measured: any row of the table up to the end reads, before the start and in gaps too.
			precondition(position >= 0 && position < endIndex, "Index out of range")
			return storage.element(at: position)
		}
		set { storage.set(newValue, at: storage.rows.require(position)) }
	}

	public subscript(range: Range<Int>) -> AnyColumnSlice {
		get {
			AnyColumnSlice(storage: storage.slice(rows: storage.rows.within(range)))
		}
		set {
			let rows = storage.rows.within(range)
			precondition(newValue.count == rows.count, "A column slice can only be replaced by one of the same length")
			for (index, value) in zip(rows.allBaseIndices, newValue) { storage.set(value, at: index) }
		}
	}

	public static func == (lhs: AnyColumnSlice, rhs: AnyColumnSlice) -> Bool { lhs.storage.isEqual(to: rhs.storage) }
	public func hash(into hasher: inout Hasher) { storage.hash(into: &hasher) }

	public typealias Element = Any?
	public typealias Index = Int
	public typealias Indices = Range<Int>
	public typealias Iterator = IndexingIterator<AnyColumnSlice>
	public typealias SubSequence = AnyColumnSlice
}

extension AnyColumnSlice {
	public func distinct() -> AnyColumnSlice { AnyColumnSlice(storage: storage.distinct()) }
}
