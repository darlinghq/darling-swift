// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public func randomSplit(by proportion: Double, seed: Int? = nil) -> (DataFrame.Slice, DataFrame.Slice) {
		var generator = SeededGenerator(seed: seed)
		return randomSplit(by: proportion, using: &generator)
	}

	public func randomSplit<G>(by proportion: Double, using generator: inout G) -> (DataFrame.Slice, DataFrame.Slice) where G: RandomNumberGenerator {
		precondition((0 ... 1).contains(proportion), "The proportion must be between 0 and 1")
		let frame = frameValue
		var rows = Array(0 ..< frame.shape.rows)
		rows.shuffle(using: &generator)
		let cut = Int((Double(rows.count) * proportion).rounded())
		return (
			DataFrame.Slice(base: frame, rangeMap: RangeMap(indices: Array(rows[..<cut]))),
			DataFrame.Slice(base: frame, rangeMap: RangeMap(indices: Array(rows[cut...])))
		)
	}

	// Splits each group of rows that share the key columns' values by the proportion, then joins the parts.
	func stratified(by names: [String], proportion: Double, seed: Int?) -> (DataFrame, DataFrame) {
		var generator = SeededGenerator(seed: seed)
		var first = DataFrame()
		var second = DataFrame()
		for (_, group) in groupedByComposite(names).groups {
			let (head, tail) = group.randomSplit(by: proportion, using: &generator)
			first.append(DataFrame(head))
			second.append(DataFrame(tail))
		}
		if first.shape.columns == 0 { return (frameValue.prefix(0).frameValue, frameValue.prefix(0).frameValue) }
		return (first, second)
	}

	public func stratifiedSplit(on columnName: String, by proportion: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) {
		stratified(by: [columnName], proportion: proportion, seed: randomSeed)
	}

	public func stratifiedSplit(on columnNames: String..., by proportion: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) {
		stratified(by: columnNames, proportion: proportion, seed: randomSeed)
	}

	public func stratifiedSplit<T>(on columnID: ColumnID<T>, by proportion: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) where T: Hashable {
		stratified(by: [columnID.name], proportion: proportion, seed: randomSeed)
	}

	public func stratifiedSplit<T0, T1>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, by proportion: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) where T0: Hashable, T1: Hashable {
		stratified(by: [columnID0.name, columnID1.name], proportion: proportion, seed: randomSeed)
	}

	public func stratifiedSplit<T0, T1, T2>(on columnID0: ColumnID<T0>, _ columnID1: ColumnID<T1>, _ columnID2: ColumnID<T2>, by proportion: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) where T0: Hashable, T1: Hashable, T2: Hashable {
		stratified(by: [columnID0.name, columnID1.name, columnID2.name], proportion: proportion, seed: randomSeed)
	}
}
