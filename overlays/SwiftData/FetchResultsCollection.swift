// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A fetch result that loads its elements a batch at a time.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public struct FetchResultsCollection<Element>: RandomAccessCollection {
	private let elementCount: Int
	private let batchSize: Int
	private let loader: (Range<Int>) -> [Element]
	private let cache = BatchCache<Element>()

	/// A collection of `count` elements, `loader` giving those of a range of positions.
	init(count: Int, batchSize: Int, loader: @escaping (Range<Int>) -> [Element]) {
		precondition(batchSize > 0, "SwiftData: a batch size must be positive")
		self.elementCount = count
		self.batchSize = batchSize
		self.loader = loader
	}

	public var startIndex: Int {
		return 0
	}

	public var endIndex: Int {
		return elementCount
	}

	public subscript(position: Int) -> Element {
		precondition(position >= 0 && position < elementCount, "SwiftData: index \(position) is out of range 0..<\(elementCount)")
		let start = position / batchSize * batchSize
		return cache.element(at: position, in: start..<Swift.min(start + batchSize, elementCount), loader: loader)
	}

	@available(swift 5.9)
	@available(iOS 17, tvOS 17, watchOS 10, macOS 14, *)
	public typealias Index = Int
	@available(swift 5.9)
	@available(iOS 17, tvOS 17, watchOS 10, macOS 14, *)
	public typealias Indices = Range<Int>
	@available(swift 5.9)
	@available(iOS 17, tvOS 17, watchOS 10, macOS 14, *)
	public typealias Iterator = IndexingIterator<FetchResultsCollection<Element>>
	@available(swift 5.9)
	@available(iOS 17, tvOS 17, watchOS 10, macOS 14, *)
	public typealias SubSequence = Slice<FetchResultsCollection<Element>>
}

/// The last batch a collection loaded; copies of the collection share it.
final class BatchCache<Element>: @unchecked Sendable {
	private let lock = NSLock()
	private var range: Range<Int> = 0..<0
	private var elements: [Element] = []

	func element(at position: Int, in batch: Range<Int>, loader: (Range<Int>) -> [Element]) -> Element {
		lock.lock()
		defer { lock.unlock() }
		if range != batch {
			let loaded = loader(batch)
			precondition(loaded.count == batch.count, "SwiftData: a batch loader returned \(loaded.count) elements for \(batch.count) positions")
			range = batch
			elements = loaded
		}
		return elements[position - batch.lowerBound]
	}
}
