// SPDX-License-Identifier: Apache-2.0

import Foundation

extension OptionalColumnProtocol {
	var presentElements: [WrappedElement] { compactMap { $0 } }
}

extension OptionalColumnProtocol where Index == Int, WrappedElement: Comparable {
	func extremeIndex(_ isBetter: (WrappedElement, WrappedElement) -> Bool) -> Int? {
		var best: (index: Int, value: WrappedElement)?
		for index in indices {
			guard let value = self[index] else { continue }
			// Measured: a leading NaN stays, since nothing compares below or above it; a later one is passed over.
			if best == nil || isBetter(value, best!.value) { best = (index, value) }
		}
		return best?.index
	}
}

extension OptionalColumnProtocol where WrappedElement: AdditiveArithmetic {
	func sumOfElements() -> WrappedElement { presentElements.reduce(.zero, +) }
}

extension OptionalColumnProtocol where WrappedElement: BinaryInteger {
	func integerMean() -> Double? {
		let values = presentElements
		guard !values.isEmpty else { return nil }
		return values.reduce(0.0) { $0 + Double($1) } / Double(values.count)
	}

	func integerStandardDeviation(_ degrees: Int) -> Double? {
		let values = presentElements.map { Double($0) }
		guard values.count > degrees, values.count > 0 else { return nil }
		let mean = values.reduce(0, +) / Double(values.count)
		let squares = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
		return (squares / Double(values.count - degrees)).squareRoot()
	}
}

extension OptionalColumnProtocol where WrappedElement: FloatingPoint {
	func floatingMean() -> WrappedElement? {
		let values = presentElements
		guard !values.isEmpty else { return nil }
		return values.reduce(.zero, +) / WrappedElement(values.count)
	}

	func floatingStandardDeviation(_ degrees: Int) -> WrappedElement? {
		let values = presentElements
		guard values.count > degrees, values.count > 0 else { return nil }
		let mean = values.reduce(.zero, +) / WrappedElement(values.count)
		let squares = values.reduce(WrappedElement.zero) { $0 + ($1 - mean) * ($1 - mean) }
		return (squares / WrappedElement(values.count - degrees)).squareRoot()
	}
}

extension Column where WrappedElement: Comparable {
	public func min() -> Column<WrappedElement>.Element { extremeIndex(<).map { self[$0] } ?? nil }
	public func max() -> Column<WrappedElement>.Element { extremeIndex(>).map { self[$0] } ?? nil }
	public func argmin() -> Int? { extremeIndex(<) }
	public func argmax() -> Int? { extremeIndex(>) }
}

extension DiscontiguousColumnSlice where WrappedElement: Comparable {
	public func min() -> DiscontiguousColumnSlice<WrappedElement>.Element { extremeIndex(<).map { self[$0] } ?? nil }
	public func max() -> DiscontiguousColumnSlice<WrappedElement>.Element { extremeIndex(>).map { self[$0] } ?? nil }
	public func argmin() -> Int? { extremeIndex(<) }
	public func argmax() -> Int? { extremeIndex(>) }
}

extension ColumnSlice where WrappedElement: Comparable {
	public func min() -> ColumnSlice<WrappedElement>.Element { extremeIndex(<).map { self[$0] } ?? nil }
	public func max() -> ColumnSlice<WrappedElement>.Element { extremeIndex(>).map { self[$0] } ?? nil }
	public func argmin() -> Int? { extremeIndex(<) }
	public func argmax() -> Int? { extremeIndex(>) }
}

extension Column where WrappedElement: AdditiveArithmetic {
	public func sum() -> WrappedElement { sumOfElements() }
}

extension DiscontiguousColumnSlice where WrappedElement: AdditiveArithmetic {
	public func sum() -> WrappedElement { sumOfElements() }
}

extension ColumnSlice where WrappedElement: AdditiveArithmetic {
	public func sum() -> WrappedElement { sumOfElements() }
}

extension Column where WrappedElement: FloatingPoint {
	public func mean() -> Column<WrappedElement>.Element { floatingMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Column<WrappedElement>.Element {
		floatingStandardDeviation(deltaDegreesOfFreedom)
	}
}

extension DiscontiguousColumnSlice where WrappedElement: FloatingPoint {
	public func mean() -> DiscontiguousColumnSlice<WrappedElement>.Element { floatingMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> DiscontiguousColumnSlice<WrappedElement>.Element {
		floatingStandardDeviation(deltaDegreesOfFreedom)
	}
}

extension ColumnSlice where WrappedElement: FloatingPoint {
	public func mean() -> ColumnSlice<WrappedElement>.Element { floatingMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> ColumnSlice<WrappedElement>.Element {
		floatingStandardDeviation(deltaDegreesOfFreedom)
	}
}

extension Column where WrappedElement: BinaryInteger {
	public func mean() -> Double? { integerMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Double? { integerStandardDeviation(deltaDegreesOfFreedom) }
}

extension DiscontiguousColumnSlice where WrappedElement: BinaryInteger {
	public func mean() -> Double? { integerMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Double? { integerStandardDeviation(deltaDegreesOfFreedom) }
}

extension ColumnSlice where WrappedElement: BinaryInteger {
	public func mean() -> Double? { integerMean() }
	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Double? { integerStandardDeviation(deltaDegreesOfFreedom) }
}

// MARK: FilledColumn

extension OptionalColumnProtocol {
	public func filled(with value: Self.WrappedElement) -> FilledColumn<Self> {
		FilledColumn(base: self, defaultValue: value)
	}
}

public struct FilledColumn<Base>: ColumnProtocol where Base: OptionalColumnProtocol {
	public typealias Element = Base.WrappedElement
	public typealias WrappedElement = Base.WrappedElement

	@usableFromInline
	var base: Base
	@usableFromInline
	let defaultValue: Base.WrappedElement

	init(base: Base, defaultValue: Base.WrappedElement) {
		self.base = base
		self.defaultValue = defaultValue
	}

	public var name: String {
		get { base.name }
		set { base.name = newValue }
	}

	@inlinable public var startIndex: Base.Index { base.startIndex }
	@inlinable public var endIndex: Base.Index { base.endIndex }
	@inlinable public func index(after i: Base.Index) -> Base.Index { base.index(after: i) }
	@inlinable public func index(before i: Base.Index) -> Base.Index { base.index(before: i) }

	@inlinable public subscript(position: Base.Index) -> Base.WrappedElement { base[position] ?? defaultValue }

	public typealias Index = Base.Index
	public typealias Indices = DefaultIndices<FilledColumn<Base>>
	public typealias Iterator = IndexingIterator<FilledColumn<Base>>
	public typealias SubSequence = Slice<FilledColumn<Base>>
}

extension FilledColumn: Sendable where Base: Sendable, Base.WrappedElement: Sendable {}

extension FilledColumn where Base.WrappedElement: Comparable {
	// The default counts too, also when no element is missing, measured on macOS 26.
	public func min() -> FilledColumn<Base>.Element? { isEmpty ? nil : Swift.min(defaultValue, base.lazy.compactMap { $0 }.min() ?? defaultValue) }
	public func max() -> FilledColumn<Base>.Element? { isEmpty ? nil : Swift.max(defaultValue, base.lazy.compactMap { $0 }.max() ?? defaultValue) }
	public func argmin() -> Base.Index? { indices.min { self[$0] < self[$1] } }
	public func argmax() -> FilledColumn<Base>.Index? {
		var best: Base.Index?
		for index in indices where best == nil || self[index] > self[best!] { best = index }
		return best
	}
}

extension FilledColumn where Base.WrappedElement: BinaryInteger {
	public func sum() -> FilledColumn<Base>.Element { reduce(0, +) }

	public func mean() -> Double? {
		isEmpty ? nil : reduce(0.0) { $0 + Double($1) } / Double(count)
	}

	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Double? {
		let values = map { Double($0) }
		guard values.count > deltaDegreesOfFreedom, !values.isEmpty else { return nil }
		let mean = values.reduce(0, +) / Double(values.count)
		let squares = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
		return (squares / Double(values.count - deltaDegreesOfFreedom)).squareRoot()
	}
}

extension FilledColumn where Base.WrappedElement: FloatingPoint {
	public func sum() -> FilledColumn<Base>.Element { reduce(.zero, +) }

	public func mean() -> FilledColumn<Base>.Element? {
		isEmpty ? nil : reduce(.zero, +) / Base.WrappedElement(count)
	}

	public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> FilledColumn<Base>.Element? {
		guard count > deltaDegreesOfFreedom, !isEmpty else { return nil }
		let mean = reduce(.zero, +) / Base.WrappedElement(count)
		let squares = reduce(Base.WrappedElement.zero) { $0 + ($1 - mean) * ($1 - mean) }
		return (squares / Base.WrappedElement(count - deltaDegreesOfFreedom)).squareRoot()
	}
}
