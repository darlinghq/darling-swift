// SPDX-License-Identifier: Apache-2.0

import Foundation

struct SeededGenerator: RandomNumberGenerator {
	var state: UInt64

	init(seed: Int?) {
		state = UInt64(bitPattern: Int64(seed ?? Int.random(in: Int.min ... Int.max)))
	}

	mutating func next() -> UInt64 {
		state &+= 0x9E37_79B9_7F4A_7C15
		var z = state
		z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
		z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
		return z ^ (z >> 31)
	}
}

func groupRows<K: Hashable, D: DataFrameProtocol>(of source: D, keys: [K?]) -> [(K?, DataFrame.Slice)] {
	// keys are in the order of the source's rows, whose numbers the groups keep
	var groups = [(key: K?, rows: [Int])]()
	var positions = [K?: Int]()
	for (row, key) in zip(source.rows.indices, keys) {
		if let position = positions[key] {
			groups[position].rows.append(row)
			continue
		}
		// A NaN key is its own group (measured).
		if isFindable(key) { positions[key] = groups.count }
		groups.append((key, [row]))
	}
	return groups.map { ($0.key, DataFrame.Slice(base: source.base, rangeMap: RangeMap(indices: $0.rows))) }
}

extension RowGroupingProtocol {
	public func counts() -> DataFrame { counts(order: nil) }

	func aggregate<N, R>(_ name: String, _ prefix: String, _ type: N.Type, order: Order?, _ transform: (DiscontiguousColumnSlice<N>) -> R?) -> DataFrame {
		let result = aggregated(on: [name], naming: { Defaults.aggregateColumnName(prefix, of: $0) }, transform: transform)
		guard let order else { return result }
		return result.sorted(on: Defaults.aggregateColumnName(prefix, of: name), order: order)
	}

	public func sums<N>(_ columnName: String, _ type: N.Type, order: Order? = nil) -> DataFrame where N: AdditiveArithmetic, N: Comparable {
		aggregate(columnName, "sum", N.self, order: order) { $0.sum() }
	}

	public func sums<N>(_ columnID: ColumnID<N>, order: Order? = nil) -> DataFrame where N: AdditiveArithmetic, N: Comparable {
		sums(columnID.name, N.self, order: order)
	}

	public func means<N>(_ columnName: String, _ type: N.Type, order: Order? = nil) -> DataFrame where N: FloatingPoint {
		aggregate(columnName, "mean", N.self, order: order) { $0.mean() }
	}

	public func means<N>(_ columnID: ColumnID<N>, order: Order? = nil) -> DataFrame where N: FloatingPoint {
		means(columnID.name, N.self, order: order)
	}

	public func quantiles<N>(_ columnName: String, _ type: N.Type, quantile: N, order: Order? = nil) -> DataFrame where N: BinaryFloatingPoint {
		aggregate(columnName, "quantile", N.self, order: order) { slice -> N? in
			let present = slice.compactMap { $0 }.sorted()
			return Defaults.quantile(present, quantile)
		}
	}

	public func quantiles<N>(_ columnID: ColumnID<N>, quantile: N, order: Order? = nil) -> DataFrame where N: BinaryFloatingPoint {
		quantiles(columnID.name, N.self, quantile: quantile, order: order)
	}

	public func minimums<N>(_ columnName: String, _ type: N.Type, order: Order? = nil) -> DataFrame where N: Comparable {
		aggregate(columnName, "min", N.self, order: order) { $0.min() }
	}

	public func minimums<N>(_ columnID: ColumnID<N>, order: Order? = nil) -> DataFrame where N: Comparable {
		minimums(columnID.name, N.self, order: order)
	}

	public func maximums<N>(_ columnName: String, _ type: N.Type, order: Order? = nil) -> DataFrame where N: Comparable {
		aggregate(columnName, "max", N.self, order: order) { $0.max() }
	}

	public func maximums<N>(_ columnID: ColumnID<N>, order: Order? = nil) -> DataFrame where N: Comparable {
		maximums(columnID.name, N.self, order: order)
	}

	public func aggregated<Element, Result>(on columnNames: String..., naming: (String) -> String, transform: (DiscontiguousColumnSlice<Element>) throws -> Result?) rethrows -> DataFrame {
		try aggregated(on: columnNames, naming: naming, transform: transform)
	}

	public func aggregated<Element, Result>(on columnID: ColumnID<Element>, into aggregatedColumnName: String? = nil, transform: (DiscontiguousColumnSlice<Element>) throws -> Result) rethrows -> DataFrame {
		try aggregated(on: [columnID.name], naming: { aggregatedColumnName ?? $0 }) { try transform($0) as Result? }
	}

	public func randomSplit(by proportion: Double) -> (Self, Self) {
		randomSplit(by: proportion, seed: nil)
	}

	public func summary(of columnNames: String...) -> any GroupSummaries {
		summary(of: columnNames)
	}
}

extension RowGrouping {
	public func randomSplit(by proportion: Double, seed: Int? = nil) -> (RowGrouping<GroupingKey>, RowGrouping<GroupingKey>) {
		precondition((0 ... 1).contains(proportion), "The proportion must be between 0 and 1")
		var generator = SeededGenerator(seed: seed)
		var shuffled = groups
		shuffled.shuffle(using: &generator)
		let cut = Int((Double(shuffled.count) * proportion).rounded())
		var first = self
		var second = self
		first.groups = Array(shuffled[..<cut])
		second.groups = Array(shuffled[cut...])
		return (first, second)
	}

	public init<D>(frame: D, columnName: String, timeUnit: Calendar.Component) where GroupingKey == Int, D: DataFrameProtocol {
		let dates = frame.frameValue[columnName, Date.self]
		let keys = dates.map { $0.map { Calendar.current.component(timeUnit, from: $0) } }
		self.init(groups: groupRows(of: frame, keys: Array(keys)), groupKeysColumnName: columnName)
	}
}

extension DataFrame {
	public func grouped(by columnName: String) -> any RowGroupingProtocol { groupedByErased(columnName) }
}

extension DataFrame.Slice {
	public func grouped(by columnName: String) -> any RowGroupingProtocol { groupedByErased(columnName) }
}

extension DataFrameProtocol {
	func groupedByErased(_ columnName: String) -> RowGrouping<AnyHashable> {
		let column = frameValue[columnName]
		let keys: [AnyHashable?] = (0 ..< column.count).map { column[$0] as? AnyHashable }
		return RowGrouping(groups: groupRows(of: self, keys: keys), keyColumnNames: [columnName], keyPrototypes: [column.prototype])
	}

	public func grouped<GroupingKey>(by columnID: ColumnID<GroupingKey>) -> RowGrouping<GroupingKey> where GroupingKey: Hashable {
		RowGrouping(groups: groupRows(of: self, keys: Array(frameValue[columnID])), groupKeysColumnName: columnID.name)
	}

	public func grouped<InputKey, GroupingKey>(by columnName: String, transform: (InputKey?) -> GroupingKey?) -> RowGrouping<GroupingKey> where GroupingKey: Hashable {
		let keys = Array(frameValue[columnName, InputKey.self]).map(transform)
		return RowGrouping(groups: groupRows(of: self, keys: keys), groupKeysColumnName: columnName)
	}

	public func grouped<InputKey, GroupingKey>(by columnID: ColumnID<InputKey>, transform: (InputKey?) -> GroupingKey?) -> RowGrouping<GroupingKey> where GroupingKey: Hashable {
		grouped(by: columnID.name, transform: transform)
	}

	public func grouped(by columnName: String, timeUnit: Calendar.Component) -> RowGrouping<Int> {
		RowGrouping(frame: self, columnName: columnName, timeUnit: timeUnit)
	}

	public func grouped(by columnID: ColumnID<Date>, timeUnit: Calendar.Component) -> RowGrouping<Int> {
		RowGrouping(frame: self, columnName: columnID.name, timeUnit: timeUnit)
	}

	func groupedByComposite(_ names: [String]) -> RowGrouping<CompositeKey> {
		let frame = frameValue
		let columns = names.map { frame[$0] }
		let keys: [CompositeKey?] = (0 ..< frame.shape.rows).map { row in CompositeKey(parts: columns.map { $0[row] as? AnyHashable }) }
		return RowGrouping(groups: groupRows(of: self, keys: keys), keyColumnNames: names, keyPrototypes: columns.map(\.prototype))
	}

	public func grouped(by columnNames: String...) -> some RowGroupingProtocol {
		groupedByComposite(columnNames)
	}

	@_disfavoredOverload
	public func grouped<T>(by columnIDs: ColumnID<T>...) -> some RowGroupingProtocol where T: Hashable {
		groupedByComposite(columnIDs.map(\.name))
	}

	public func grouped<T0, T1>(by column0: ColumnID<T0>, _ column1: ColumnID<T1>) -> some RowGroupingProtocol where T0: Hashable, T1: Hashable {
		groupedByComposite([column0.name, column1.name])
	}

	public func grouped<T0, T1, T2>(by column0: ColumnID<T0>, _ column1: ColumnID<T1>, _ column2: ColumnID<T2>) -> some RowGroupingProtocol where T0: Hashable, T1: Hashable, T2: Hashable {
		groupedByComposite([column0.name, column1.name, column2.name])
	}
}
