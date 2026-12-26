// SPDX-License-Identifier: Apache-2.0

import Combine
import Foundation

public struct Column<WrappedElement>: OptionalColumnProtocol {
	public typealias Element = WrappedElement?

	public var name: String
	var elements: ContiguousArray<WrappedElement?>

	public var count: Int { elements.count }

	public var missingCount: Int { elements.reduce(0) { $0 + ($1 == nil ? 1 : 0) } }

	public var wrappedElementType: any Any.Type { WrappedElement.self }

	public var prototype: any AnyColumnPrototype { ColumnPrototype<WrappedElement>(name: name) }

	public init(name: String, capacity: Int) {
		self.name = name
		self.elements = []
		elements.reserveCapacity(capacity)
	}

	public init(_ id: ColumnID<WrappedElement>, capacity: Int) {
		self.init(name: id.name, capacity: capacity)
	}

	public init<S>(name: String, contents: S) where S: Sequence, S.Element == WrappedElement? {
		self.name = name
		self.elements = ContiguousArray(contents)
	}

	public init<S>(name: String, contents: S) where WrappedElement == S.Element, S: Sequence {
		self.name = name
		self.elements = ContiguousArray(contents.lazy.map { Optional($0) })
	}

	public init<S>(_ id: ColumnID<S.Element>, contents: S) where S: Sequence, S.Element == WrappedElement? {
		self.init(name: id.name, contents: contents)
	}

	public init<S>(_ id: ColumnID<S.Element>, contents: S) where WrappedElement == S.Element, S: Sequence {
		self.init(name: id.name, contents: contents)
	}

	public init(_ slice: ColumnSlice<WrappedElement>) {
		self.init(name: slice.name, contents: slice)
	}

	public mutating func append(_ element: WrappedElement?) {
		elements.append(element)
	}

	public mutating func append(_ element: WrappedElement) {
		elements.append(element)
	}

	public mutating func append<S>(contentsOf sequence: S) where S: Sequence, S.Element == WrappedElement? {
		elements.append(contentsOf: sequence)
	}

	public mutating func append<S>(contentsOf sequence: S) where WrappedElement == S.Element, S: Sequence {
		elements.append(contentsOf: sequence.lazy.map { Optional($0) })
	}

	public mutating func remove(at index: Int) {
		elements.remove(at: index)
	}

	public func map<T>(_ transform: (WrappedElement?) throws -> T?) rethrows -> Column<T> {
		Column<T>(name: name, contents: try elements.map(transform))
	}

	public func mapNonNil<T>(_ transform: (WrappedElement) throws -> T?) rethrows -> Column<T> {
		Column<T>(name: name, contents: try elements.map { try $0.flatMap(transform) })
	}

	public mutating func transform(_ transform: (WrappedElement?) throws -> WrappedElement?) rethrows {
		for index in elements.indices { elements[index] = try transform(elements[index]) }
	}

	public mutating func transform(_ transform: (WrappedElement) throws -> WrappedElement) rethrows {
		for index in elements.indices {
			if let value = elements[index] { elements[index] = try transform(value) }
		}
	}

	public func filter(_ isIncluded: (WrappedElement?) throws -> Bool) rethrows -> DiscontiguousColumnSlice<WrappedElement> {
		var kept = [Int]()
		for index in elements.indices where try isIncluded(elements[index]) { kept.append(index) }
		return DiscontiguousColumnSlice(column: self, rangeMap: RangeMap(indices: kept))
	}

	public func eraseToAnyColumn() -> AnyColumn {
		AnyColumn(self)
	}

	public typealias Index = Int
	public typealias Indices = Range<Int>
	public typealias Iterator = IndexingIterator<Column<WrappedElement>>
	public typealias SubSequence = ColumnSlice<WrappedElement>
}

struct ColumnPrototype<T>: AnyColumnPrototype {
	var name: String

	func makeColumn(capacity: Int) -> AnyColumn {
		Column<T>(name: name, capacity: capacity).eraseToAnyColumn()
	}
}

extension Column: RandomAccessCollection, MutableCollection {
	public var startIndex: Int { 0 }
	public var endIndex: Int { elements.count }

	public func index(after i: Int) -> Int { i + 1 }
	public func index(before i: Int) -> Int { i - 1 }

	public subscript(position: Int) -> WrappedElement? {
		get { elements[position] }
		set { elements[position] = newValue }
	}

	@usableFromInline
	func isNil(at index: Int) -> Bool { elements[index] == nil }

	public subscript(bounds: Range<Int>) -> ColumnSlice<WrappedElement> {
		get { ColumnSlice(base: self, bounds: bounds) }
		set {
			precondition(newValue.count == bounds.count, "A column slice can only be replaced by one of the same length")
			for (offset, value) in newValue.enumerated() { elements[bounds.lowerBound + offset] = value }
		}
	}

	@inlinable public subscript<R>(range: R) -> ColumnSlice<WrappedElement> where R: RangeExpression, R.Bound == Int {
		get { self[range.relative(to: self)] }
		set { self[range.relative(to: self)] = newValue }
	}

	public subscript<C>(mask: C) -> DiscontiguousColumnSlice<WrappedElement> where C: Collection, C.Element == Bool {
		precondition(mask.count == count, "The mask must have one entry per element")
		var kept = [Int]()
		for (index, keep) in mask.enumerated() where keep { kept.append(index) }
		return DiscontiguousColumnSlice(column: self, rangeMap: RangeMap(indices: kept))
	}

	public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<WrappedElement?>) throws -> R) rethrows -> R? {
		try elements.withContiguousStorageIfAvailable(body)
	}

	public mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<WrappedElement?>) throws -> R) rethrows -> R? {
		try elements.withContiguousMutableStorageIfAvailable(body)
	}

	// The non-optional views exist only while no element is missing, since the storage keeps an optional per element.
	public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<WrappedElement>) throws -> R) rethrows -> R? {
		guard missingCount == 0 else { return nil }
		let values = elements.map { $0! }
		return try values.withUnsafeBufferPointer(body)
	}

	public mutating func withContiguousMutableStorageIfAvailable<R>(_ body: (inout UnsafeMutableBufferPointer<WrappedElement>) throws -> R) rethrows -> R? {
		guard missingCount == 0 else { return nil }
		var values = elements.map { $0! }
		let result = try values.withUnsafeMutableBufferPointer(body)
		for index in values.indices { elements[index] = values[index] }
		return result
	}
}

extension Column: Equatable where WrappedElement: Equatable {
	public static func == (a: Column<WrappedElement>, b: Column<WrappedElement>) -> Bool {
		a.name == b.name && a.elements == b.elements
	}
}

extension Column: Hashable where WrappedElement: Hashable {
	public func distinct() -> DiscontiguousColumnSlice<WrappedElement> {
		var seen = Set<WrappedElement?>()
		var kept = [Int]()
		for (index, element) in elements.enumerated() where !isFindable(element) || seen.insert(element).inserted { kept.append(index) }
		return DiscontiguousColumnSlice(column: self, rangeMap: RangeMap(indices: kept))
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(name)
		hasher.combine(elements.count)
		for element in elements { hasher.combine(element) }
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension Column: Encodable where WrappedElement: Encodable {
	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: ColumnCodingKeys.self)
		try container.encode(name, forKey: .name)
		try container.encode(Array(elements), forKey: .elements)
	}
}

extension Column: Decodable where WrappedElement: Decodable {
	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: ColumnCodingKeys.self)
		self.init(name: try container.decode(String.self, forKey: .name), contents: try container.decode([WrappedElement?].self, forKey: .elements))
	}
}

enum ColumnCodingKeys: String, CodingKey {
	case name
	case elements
}

extension Column: Sendable where WrappedElement: Sendable {}
