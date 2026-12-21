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

// An ordered set of disjoint-or-not ranges addressed as one contiguous index space.
struct RangeMap: Equatable {
	var ranges: [Range<Int>]
	private var starts: [Int]
	let count: Int

	init(_ ranges: [Range<Int>]) {
		self.ranges = ranges
		var running = 0
		var starts = [Int]()
		starts.reserveCapacity(ranges.count)
		for range in ranges {
			starts.append(running)
			running += range.count
		}
		self.starts = starts
		self.count = running
	}

	init(indices: [Int]) {
		var ranges = [Range<Int>]()
		for index in indices {
			if let last = ranges.last, last.upperBound == index {
				ranges[ranges.count - 1] = last.lowerBound ..< index + 1
			} else {
				ranges.append(index ..< index + 1)
			}
		}
		self.init(ranges)
	}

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

	var allBaseIndices: [Int] { ranges.flatMap { Array($0) } }

	func sub(_ bounds: Range<Int>) -> RangeMap {
		precondition(bounds.lowerBound >= 0 && bounds.upperBound <= count, "Range out of bounds")
		return RangeMap(allBaseIndices[bounds].isEmpty ? [] : RangeMap(indices: Array(allBaseIndices[bounds])).ranges)
	}
}
