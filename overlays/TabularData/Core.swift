// SPDX-License-Identifier: Apache-2.0

import Combine
import Foundation

public protocol ColumnProtocol<Element>: BidirectionalCollection {
	var name: String { get set }
}

public protocol OptionalColumnProtocol<WrappedElement>: ColumnProtocol {
	associatedtype WrappedElement where Self.Element == Self.WrappedElement?
}

public protocol AnyColumnProtocol {
	var name: String { get set }
	var count: Int { get }
	var wrappedElementType: any Any.Type { get }
	subscript(position: Int) -> Any? { get }
	subscript(range: Range<Int>) -> AnyColumnSlice { get }
}

public protocol AnyColumnPrototype {
	var name: String { get set }
	func makeColumn(capacity: Int) -> AnyColumn
}

public enum Order: Sendable {
	case ascending
	case descending

	public func areOrdered<T>(_ lhs: T, _ rhs: T) -> Bool where T: Comparable {
		switch self {
		case .ascending: return lhs < rhs
		case .descending: return lhs > rhs
		}
	}
}

public enum JoinKind: Sendable {
	case inner
	case left
	case right
	case full
}

public enum CSVType: Sendable {
	case integer
	case boolean
	case float
	case double
	case date
	case string
	case data
}

public enum JSONType: Sendable {
	case integer
	case boolean
	case double
	case date
	case string
	case array
	case object
}

public struct ColumnID<T>: Sendable {
	public var name: String

	public var type: any Any.Type { T.self }

	public init(_ name: String, _ type: T.Type) {
		self.name = name
	}
}

extension ColumnID: CustomStringConvertible {
	public var description: String { "ColumnID<\(T.self)>(\"\(name)\")" }
}

public struct ShapedData<Element> {
	public let shape: [Int]
	public let strides: [Int]
	public let contents: [Element]

	public init(shape: [Int], strides: [Int], contents: [Element]) {
		precondition(shape.count == strides.count, "shape and strides must have the same number of dimensions")
		self.shape = shape
		self.strides = strides
		self.contents = contents
	}

	public subscript(indices: Int...) -> Element {
		precondition(indices.count == shape.count, "the number of indices must match the number of dimensions")
		var offset = 0
		for (dimension, index) in indices.enumerated() {
			precondition(index >= 0 && index < shape[dimension], "index out of range")
			offset += index * strides[dimension]
		}
		return contents[offset]
	}
}

extension ShapedData: Equatable where Element: Equatable {
	public static func == (a: ShapedData<Element>, b: ShapedData<Element>) -> Bool {
		a.shape == b.shape && a.strides == b.strides && a.contents == b.contents
	}
}

extension ShapedData: Hashable where Element: Hashable {
	public func hash(into hasher: inout Hasher) {
		hasher.combine(shape)
		hasher.combine(strides)
		hasher.combine(contents)
	}
}

extension ShapedData: Sendable where Element: Sendable {}

// Whether a hash table can find the key again. A NaN cannot be found, and all of them hash alike, so keys with one
// stay out of the table. A composite key is asked part by part: an array of NaN equals its own buffer.
func isFindable<K: Equatable>(_ key: K) -> Bool {
	guard let composite = key as? CompositeKey else { return key == key }
	return composite.parts.allSatisfy { part in part.map { $0 == $0 } ?? true }
}

// The rows of a slice, as a sorted set of base row numbers. A slice keeps those numbers as its indices, so most members
// take a base row; `base(_:)` and `ordinal(of:)` convert from and to the position within the set.
struct RangeMap: Equatable {
	private(set) var ranges: [Range<Int>]
	private var starts: [Int]
	let count: Int

	init(_ ranges: [Range<Int>]) {
		var merged = [Range<Int>]()
		for range in ranges.filter({ !$0.isEmpty }).sorted(by: { $0.lowerBound < $1.lowerBound }) {
			if let last = merged.last, range.lowerBound <= last.upperBound {
				merged[merged.count - 1] = last.lowerBound ..< Swift.max(last.upperBound, range.upperBound)
			} else {
				merged.append(range)
			}
		}
		var running = 0
		var starts = [Int]()
		for range in merged {
			starts.append(running)
			running += range.count
		}
		self.ranges = merged
		self.starts = starts
		self.count = running
	}

	init(indices: [Int]) {
		self.init(indices.map { $0 ..< $0 + 1 })
	}

	var startIndex: Int { ranges.first?.lowerBound ?? 0 }
	var endIndex: Int { ranges.last?.upperBound ?? 0 }

	func base(_ position: Int) -> Int {
		precondition(position >= 0 && position < count, "Index out of range")
		var low = 0
		var high = starts.count - 1
		while low < high {
			let mid = (low + high + 1) / 2
			if starts[mid] <= position { low = mid } else { high = mid - 1 }
		}
		return ranges[low].lowerBound + (position - starts[low])
	}

	// The number of rows of the set below a base row.
	func ordinal(of row: Int) -> Int {
		var low = 0
		var high = ranges.count
		while low < high {
			let mid = (low + high) / 2
			if ranges[mid].upperBound <= row { low = mid + 1 } else { high = mid }
		}
		guard low < ranges.count else { return count }
		return starts[low] + Swift.max(0, row - ranges[low].lowerBound)
	}

	func contains(_ row: Int) -> Bool {
		let position = ordinal(of: row)
		return position < count && base(position) == row
	}

	// The base row at a position, or the end index one past the last position.
	func index(at position: Int) -> Int { position == count ? endIndex : base(position) }

	func index(after row: Int) -> Int { index(at: ordinal(of: row + 1)) }
	func index(before row: Int) -> Int { base(ordinal(of: row) - 1) }
	func index(_ row: Int, offsetBy distance: Int) -> Int { index(at: ordinal(of: row) + distance) }
	func distance(from start: Int, to end: Int) -> Int { ordinal(of: end) - ordinal(of: start) }

	func require(_ row: Int) -> Int {
		precondition(contains(row), "Index out of range")
		return row
	}

	// The rows of the set inside bounds given in base rows.
	func clamped(to bounds: Range<Int>) -> RangeMap {
		RangeMap(ranges.map { $0.clamped(to: bounds) })
	}

	func within(_ bounds: Range<Int>) -> RangeMap {
		precondition(bounds.lowerBound >= startIndex && bounds.upperBound <= endIndex, "Range out of bounds")
		return clamped(to: bounds)
	}

	var allBaseIndices: [Int] { ranges.flatMap { Array($0) } }

	// The rows at a range of positions.
	func sub(_ positions: Range<Int>) -> RangeMap {
		precondition(positions.lowerBound >= 0 && positions.upperBound <= count, "Range out of bounds")
		return RangeMap(indices: Array(allBaseIndices[positions]))
	}
}
