// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct ColumnSlice<WrappedElement>: OptionalColumnProtocol {
	public typealias Element = WrappedElement?
	public typealias Index = Int

	@usableFromInline
	var slice: Slice<Column<WrappedElement>>

	@inlinable public var name: String {
		get { slice.base.name }
		set {
			var newBase = slice.base
			newBase.name = newValue
			slice = Slice(base: newBase, bounds: slice.startIndex ..< slice.endIndex)
		}
	}

	@inlinable public var wrappedElementType: any Any.Type { WrappedElement.self }

	public var prototype: any AnyColumnPrototype { ColumnPrototype<WrappedElement>(name: name) }

	@usableFromInline
	init(_ slice: Slice<Column<WrappedElement>>) {
		self.slice = slice
	}

	@usableFromInline
	init(base: Column<WrappedElement>, bounds: Range<Int>) {
		self.slice = Slice(base: base, bounds: bounds)
	}

	@inlinable public init(_ column: Column<WrappedElement>) {
		self.init(base: column, bounds: 0 ..< column.count)
	}

	@inlinable public func map<T>(_ transform: (ColumnSlice<WrappedElement>.Element) throws -> T?) rethrows -> Column<T> {
		try Column<T>(name: name, contents: slice.map(transform))
	}

	public func filter(_ isIncluded: (ColumnSlice<WrappedElement>.Element) throws -> Bool) rethrows -> DiscontiguousColumnSlice<WrappedElement> {
		var kept = [Int]()
		for index in slice.indices where try isIncluded(slice.base[index]) { kept.append(index) }
		return DiscontiguousColumnSlice(column: slice.base, rangeMap: RangeMap(indices: kept))
	}

	public func eraseToAnyColumn() -> AnyColumnSlice {
		AnyColumnSlice(DiscontiguousColumnSlice(column: slice.base, rangeMap: RangeMap([slice.startIndex ..< slice.endIndex])))
	}

	public typealias Indices = Range<ColumnSlice<WrappedElement>.Index>
	public typealias Iterator = IndexingIterator<ColumnSlice<WrappedElement>>
	public typealias SubSequence = ColumnSlice<WrappedElement>
}

extension ColumnSlice: Sendable where WrappedElement: Sendable {}

extension ColumnSlice: RandomAccessCollection, MutableCollection {
	@inlinable public var startIndex: Int { slice.startIndex }
	@inlinable public var endIndex: Int { slice.endIndex }

	@inlinable public func index(after i: Int) -> Int { slice.index(after: i) }
	@inlinable public func index(before i: Int) -> Int { slice.index(before: i) }

	@inlinable public var count: Int { slice.count }

	@inlinable public var missingCount: Int { indices.filter { slice.base.isNil(at: $0) }.count }

	@inlinable public subscript(position: Int) -> WrappedElement? {
		get { slice[position] }
		set { slice[position] = newValue }
	}

	public func isNil(at index: Int) -> Bool { slice.base.isNil(at: index) }

	@inlinable public subscript(range: Range<Int>) -> ColumnSlice<WrappedElement> {
		get { ColumnSlice(slice[range]) }
		set { slice[range] = newValue.slice }
	}
}

extension ColumnSlice: Equatable where WrappedElement: Equatable {
	public static func == (lhs: ColumnSlice<WrappedElement>, rhs: ColumnSlice<WrappedElement>) -> Bool {
		lhs.name == rhs.name && lhs.elementsEqual(rhs)
	}
}

extension ColumnSlice: Hashable where WrappedElement: Hashable {
	public func hash(into hasher: inout Hasher) {
		hasher.combine(name)
		hasher.combine(count)
		for element in self { hasher.combine(element) }
	}

	public func distinct() -> DiscontiguousColumnSlice<WrappedElement> {
		var seen = Set<WrappedElement?>()
		var kept = [Int]()
		for index in indices where !isFindable(slice.base[index]) || seen.insert(slice.base[index]).inserted { kept.append(index) }
		return DiscontiguousColumnSlice(column: slice.base, rangeMap: RangeMap(indices: kept))
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

public struct DiscontiguousColumnSlice<WrappedElement>: OptionalColumnProtocol {
	public typealias Element = WrappedElement?
	public typealias Index = Int

	var column: Column<WrappedElement>
	var rangeMap: RangeMap

	public var name: String {
		get { column.name }
		set { column.name = newValue }
	}

	@inlinable public var wrappedElementType: any Any.Type { WrappedElement.self }

	public var prototype: any AnyColumnPrototype { ColumnPrototype<WrappedElement>(name: name) }

	init(column: Column<WrappedElement>, rangeMap: RangeMap) {
		self.column = column
		self.rangeMap = rangeMap
	}

	public init(_ column: Column<WrappedElement>) {
		self.init(column: column, rangeMap: RangeMap([0 ..< column.count]))
	}

	public init(column: Column<WrappedElement>, ranges: [Range<Int>]) {
		for range in ranges {
			precondition(range.lowerBound >= 0 && range.upperBound <= column.count, "Range out of bounds")
		}
		self.init(column: column, rangeMap: RangeMap(ranges))
	}

	public func map<T>(_ transform: (DiscontiguousColumnSlice<WrappedElement>.Element) throws -> T?) rethrows -> Column<T> {
		try Column<T>(name: name, contents: lazy.map { try transform($0) }.map { $0 })
	}

	public func filter(_ isIncluded: (DiscontiguousColumnSlice<WrappedElement>.Element) throws -> Bool) rethrows -> DiscontiguousColumnSlice<WrappedElement> {
		var kept = [Int]()
		for index in indices where try isIncluded(self[index]) { kept.append(index) }
		return DiscontiguousColumnSlice(column: column, rangeMap: RangeMap(indices: kept))
	}

	public func eraseToAnyColumn() -> AnyColumnSlice {
		AnyColumnSlice(self)
	}
}

extension DiscontiguousColumnSlice: Sendable where WrappedElement: Sendable {}

extension DiscontiguousColumnSlice: BidirectionalCollection, MutableCollection {
	public var startIndex: Int { rangeMap.startIndex }
	public var endIndex: Int { rangeMap.endIndex }

	public func index(after i: Int) -> Int { rangeMap.index(after: i) }
	public func index(before i: Int) -> Int { rangeMap.index(before: i) }
	public func index(_ i: Int, offsetBy distance: Int) -> Int { rangeMap.index(i, offsetBy: distance) }
	public func distance(from start: Int, to end: Int) -> Int { rangeMap.distance(from: start, to: end) }

	public var count: Int { rangeMap.count }

	public var missingCount: Int { rangeMap.allBaseIndices.reduce(0) { $0 + (column.isNil(at: $1) ? 1 : 0) } }

	public subscript(position: Int) -> WrappedElement? {
		get { column[rangeMap.require(position)] }
		set { column[rangeMap.require(position)] = newValue }
	}

	public func isNil(at index: Int) -> Bool {
		// Measured: a position in a gap answers for the table's row.
		precondition(index >= startIndex && index < endIndex, "Index out of range")
		return column.isNil(at: index)
	}

	public subscript(range: Range<Int>) -> DiscontiguousColumnSlice<WrappedElement> {
		get { DiscontiguousColumnSlice(column: column, rangeMap: rangeMap.within(range)) }
		set {
			let rows = rangeMap.within(range)
			precondition(newValue.count == rows.count, "A column slice can only be replaced by one of the same length")
			for (index, value) in zip(rows.allBaseIndices, newValue) { self[index] = value }
		}
	}

	@inlinable public subscript<R>(range: R) -> DiscontiguousColumnSlice<WrappedElement> where R: RangeExpression, R.Bound == Int {
		get { self[range.relative(to: self)] }
		set { self[range.relative(to: self)] = newValue }
	}

	@inlinable public subscript(range: (UnboundedRange_) -> Void) -> DiscontiguousColumnSlice<WrappedElement> {
		get { self }
		set { self = newValue }
	}

	public typealias Indices = DefaultIndices<DiscontiguousColumnSlice<WrappedElement>>
	public typealias Iterator = IndexingIterator<DiscontiguousColumnSlice<WrappedElement>>
	public typealias SubSequence = DiscontiguousColumnSlice<WrappedElement>
}

extension DiscontiguousColumnSlice: Equatable where WrappedElement: Equatable {
	public static func == (lhs: DiscontiguousColumnSlice<WrappedElement>, rhs: DiscontiguousColumnSlice<WrappedElement>) -> Bool {
		lhs.name == rhs.name && lhs.elementsEqual(rhs)
	}
}

extension DiscontiguousColumnSlice: Hashable where WrappedElement: Hashable {
	public func hash(into hasher: inout Hasher) {
		hasher.combine(name)
		hasher.combine(count)
		for element in self { hasher.combine(element) }
	}

	public func distinct() -> DiscontiguousColumnSlice<WrappedElement> {
		var seen = Set<WrappedElement?>()
		var kept = [Int]()
		for index in indices where !isFindable(self[index]) || seen.insert(self[index]).inserted { kept.append(index) }
		return DiscontiguousColumnSlice(column: column, rangeMap: RangeMap(indices: kept))
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}
