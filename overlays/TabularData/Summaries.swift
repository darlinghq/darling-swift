// SPDX-License-Identifier: Apache-2.0

import Foundation

public struct CategoricalSummary<Element>: Hashable, CustomDebugStringConvertible where Element: Hashable {
	public var someCount: Int
	public var noneCount: Int
	public var totalCount: Int { someCount + noneCount }
	public var uniqueCount: Int
	public var mode: [Element]

	public init() {
		self.init(someCount: 0, noneCount: 0, uniqueCount: 0, mode: [])
	}

	public init(someCount: Int, noneCount: Int, uniqueCount: Int, mode: [Element]) {
		self.someCount = someCount
		self.noneCount = noneCount
		self.uniqueCount = uniqueCount
		self.mode = mode
	}

	public var debugDescription: String {
		"CategoricalSummary(someCount: \(someCount), noneCount: \(noneCount), uniqueCount: \(uniqueCount), mode: \(mode))"
	}

	public static func == (a: CategoricalSummary<Element>, b: CategoricalSummary<Element>) -> Bool {
		a.someCount == b.someCount && a.noneCount == b.noneCount && a.uniqueCount == b.uniqueCount && Set(a.mode) == Set(b.mode)
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(someCount)
		hasher.combine(noneCount)
		hasher.combine(uniqueCount)
		hasher.combine(Set(mode))
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension CategoricalSummary: Sendable where Element: Sendable {}

public struct AnyCategoricalSummary: Equatable {
	public var someCount: Int
	public var noneCount: Int
	public var totalCount: Int { someCount + noneCount }
	public var uniqueCount: Int
	public var mode: [Any]
	public var modeType: any Any.Type

	public init<T>(_ summary: CategoricalSummary<T>) where T: Hashable {
		someCount = summary.someCount
		noneCount = summary.noneCount
		uniqueCount = summary.uniqueCount
		mode = summary.mode
		modeType = T.self
	}

	public init(_ summary: CategoricalSummary<AnyHashable>) {
		someCount = summary.someCount
		noneCount = summary.noneCount
		uniqueCount = summary.uniqueCount
		mode = summary.mode.map { $0.base }
		modeType = summary.mode.first.map { type(of: $0.base) } ?? AnyHashable.self
	}

	public static func == (lhs: AnyCategoricalSummary, rhs: AnyCategoricalSummary) -> Bool {
		lhs.someCount == rhs.someCount && lhs.noneCount == rhs.noneCount && lhs.uniqueCount == rhs.uniqueCount
			&& lhs.modeType == rhs.modeType && lhs.mode.count == rhs.mode.count && zip(lhs.mode, rhs.mode).allSatisfy { equalAny($0, $1) }
	}
}

public struct NumericSummary<Element>: Hashable, CustomDebugStringConvertible where Element: BinaryFloatingPoint {
	public var someCount: Int
	public var noneCount: Int
	public var totalCount: Int { someCount + noneCount }
	public var median: Element
	public var firstQuartile: Element
	public var thirdQuartile: Element
	public var mean: Element
	public var standardDeviation: Element
	public var min: Element
	public var max: Element

	public init() {
		self.init(someCount: 0, noneCount: 0, mean: 0, standardDeviation: 0, min: 0, max: 0, median: 0, firstQuartile: 0, thirdQuartile: 0)
	}

	public init(someCount: Int, noneCount: Int, mean: Element, standardDeviation: Element, min: Element, max: Element, median: Element, firstQuartile: Element, thirdQuartile: Element) {
		self.someCount = someCount
		self.noneCount = noneCount
		self.mean = mean
		self.standardDeviation = standardDeviation
		self.min = min
		self.max = max
		self.median = median
		self.firstQuartile = firstQuartile
		self.thirdQuartile = thirdQuartile
	}

	public var debugDescription: String {
		"NumericSummary(someCount: \(someCount), noneCount: \(noneCount), mean: \(mean), standardDeviation: \(standardDeviation), min: \(min), max: \(max), firstQuartile: \(firstQuartile), median: \(median), thirdQuartile: \(thirdQuartile))"
	}

	public static func == (a: NumericSummary<Element>, b: NumericSummary<Element>) -> Bool {
		a.someCount == b.someCount && a.noneCount == b.noneCount && a.mean == b.mean && a.standardDeviation == b.standardDeviation
			&& a.min == b.min && a.max == b.max && a.median == b.median && a.firstQuartile == b.firstQuartile && a.thirdQuartile == b.thirdQuartile
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(someCount)
		hasher.combine(noneCount)
		hasher.combine(mean)
		hasher.combine(standardDeviation)
		hasher.combine(min)
		hasher.combine(max)
		hasher.combine(median)
		hasher.combine(firstQuartile)
		hasher.combine(thirdQuartile)
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

extension NumericSummary: Sendable where Element: Sendable {}

public enum SummaryColumnIDs: Sendable {
	public static let columnName = ColumnID(Defaults.SummaryColumnNames.columnName, String.self)
	public static let mean = ColumnID(Defaults.SummaryColumnNames.mean, Double.self)
	public static let standardDeviation = ColumnID(Defaults.SummaryColumnNames.standardDeviation, Double.self)
	public static let minimum = ColumnID(Defaults.SummaryColumnNames.minimum, Double.self)
	public static let maximum = ColumnID(Defaults.SummaryColumnNames.maximum, Double.self)
	public static let median = ColumnID(Defaults.SummaryColumnNames.median, Double.self)
	public static let firstQuartile = ColumnID(Defaults.SummaryColumnNames.firstQuartile, Double.self)
	public static let thirdQuartile = ColumnID(Defaults.SummaryColumnNames.thirdQuartile, Double.self)
	public static let mode = ColumnID(Defaults.SummaryColumnNames.mode, [Any].self)
	public static let uniqueCount = ColumnID(Defaults.SummaryColumnNames.uniqueCount, Int.self)
	public static let noneCount = ColumnID(Defaults.SummaryColumnNames.noneCount, Int.self)
	public static let someCount = ColumnID(Defaults.SummaryColumnNames.someCount, Int.self)
}

func categoricalSummary<T: Hashable>(_ values: [T?]) -> CategoricalSummary<T> {
	var counts = [T: Int]()
	var order = [T]()
	var none = 0
	var unequal = 0
	for value in values {
		guard let value else { none += 1; continue }
		// Every NaN is its own value and no mode; in the dictionary they would all collide.
		guard value == value else { unequal += 1; continue }
		if counts[value] == nil { order.append(value) }
		counts[value, default: 0] += 1
	}
	let top = counts.values.max() ?? 0
	// uniqueCount counts a missing value as one more value, mode does not (X143, X153).
	return CategoricalSummary(someCount: values.count - none, noneCount: none, uniqueCount: order.count + unequal + (none > 0 ? 1 : 0), mode: order.filter { counts[$0] == top })
}

func numericSummary<T: BinaryFloatingPoint>(_ values: [T?]) -> NumericSummary<T> {
	let present = values.compactMap { $0 }.sorted()
	guard !present.isEmpty else { return Defaults.emptyNumericSummary(noneCount: values.count) }
	let mean = present.reduce(0, +) / T(present.count)
	let deviation: T = present.count > 1 ? (present.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / T(present.count - 1)).squareRoot() : Defaults.standardDeviationOfOneValue()
	// Measured: min and max pass over NaN.
	let numbers = present.filter { !$0.isNaN }
	return NumericSummary(
		someCount: present.count, noneCount: values.count - present.count, mean: mean, standardDeviation: deviation,
		min: numbers.min() ?? present[0], max: numbers.max() ?? present[0], median: Defaults.quantile(present, 0.5),
		firstQuartile: Defaults.quantile(present, 0.25), thirdQuartile: Defaults.quantile(present, 0.75))
}

extension Column where WrappedElement: Hashable {
	public func summary() -> CategoricalSummary<WrappedElement> { categoricalSummary(Array(self)) }
}

extension DiscontiguousColumnSlice where WrappedElement: Hashable {
	public func summary() -> CategoricalSummary<WrappedElement> { categoricalSummary(Array(self)) }
}

extension ColumnSlice where WrappedElement: Hashable {
	public func summary() -> CategoricalSummary<WrappedElement> { categoricalSummary(Array(self)) }
}

extension FilledColumn where Base.WrappedElement: Hashable {
	public func summary() -> CategoricalSummary<FilledColumn<Base>.WrappedElement> { categoricalSummary(Array(self).map { Optional($0) }) }
}

extension AnyColumnSlice {
	public func summary() -> AnyCategoricalSummary {
		AnyCategoricalSummary(categoricalSummary(Array(self).map { $0.flatMap { $0 as? AnyHashable } }))
	}
}

extension Column where WrappedElement: BinaryFloatingPoint {
	public func numericSummary() -> NumericSummary<WrappedElement> { TabularData.numericSummary(Array(self)) }
}

extension ColumnSlice where WrappedElement: BinaryFloatingPoint {
	public func numericSummary() -> NumericSummary<WrappedElement> { TabularData.numericSummary(Array(self)) }
}

extension DiscontiguousColumnSlice where WrappedElement: BinaryFloatingPoint {
	public func numericSummary() -> NumericSummary<WrappedElement> { TabularData.numericSummary(Array(self)) }
}

extension FilledColumn where Base.WrappedElement: BinaryFloatingPoint {
	public func numericSummary() -> NumericSummary<Base.WrappedElement> { TabularData.numericSummary(Array(self).map { Optional($0) }) }
}

extension FilledColumn where Base.WrappedElement: BinaryInteger {
	public func numericSummary() -> NumericSummary<Double> { TabularData.numericSummary(map { Double($0) as Double? }) }
}

extension Column where WrappedElement: BinaryInteger {
	public func numericSummary() -> NumericSummary<Double> { TabularData.numericSummary(Array(self).map { $0.map { Double($0) } }) }
}

extension ColumnSlice where WrappedElement: BinaryInteger {
	public func numericSummary() -> NumericSummary<Double> { TabularData.numericSummary(Array(self).map { $0.map { Double($0) } }) }
}

extension DiscontiguousColumnSlice where WrappedElement: BinaryInteger {
	public func numericSummary() -> NumericSummary<Double> { TabularData.numericSummary(Array(self).map { $0.map { Double($0) } }) }
}
