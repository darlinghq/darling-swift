// SPDX-License-Identifier: Apache-2.0

import Foundation

public protocol GroupSummaries: CustomStringConvertible {
	subscript(keys: Any?...) -> DataFrame? { get }
	var description: String { get }
	func description(options: FormattingOptions) -> String
}

public protocol RowGroupingProtocol: CustomStringConvertible {
	var count: Int { get }
	func ungrouped() -> DataFrame
	func counts(order: Order?) -> DataFrame
	func aggregated<Element, Result>(on columnNames: [String], naming: (String) -> String, transform: (DiscontiguousColumnSlice<Element>) throws -> Result?) rethrows -> DataFrame
	func filter(_ isIncluded: (DataFrame.Slice) throws -> Bool) rethrows -> Self
	func mapGroups(_ transform: (DataFrame.Slice) throws -> DataFrame) rethrows -> Self
	func randomSplit(by proportion: Double, seed: Int?) -> (Self, Self)
	func summary() -> any GroupSummaries
	func summary(of columnNames: [String]) -> any GroupSummaries
	subscript(keys: Any?...) -> DataFrame.Slice? { get }
}

// The key of a grouping by several columns; each component is nil for a missing value.
struct CompositeKey: Hashable {
	var parts: [AnyHashable?]
}

public struct RowGrouping<GroupingKey>: RowGroupingProtocol where GroupingKey: Hashable {
	var groups: [(key: GroupingKey?, group: DataFrame.Slice)]
	var keyColumnNames: [String]
	var keyPrototypes: [any AnyColumnPrototype] = []  // of the key columns, when GroupingKey does not tell their type

	public init<D>(groups: [(GroupingKey?, D)], groupKeysColumnName: String) where D: DataFrameProtocol {
		self.init(groups: groups, keyColumnNames: [groupKeysColumnName])
	}

	init<D>(groups: [(GroupingKey?, D)], keyColumnNames: [String], keyPrototypes: [any AnyColumnPrototype] = []) where D: DataFrameProtocol {
		self.groups = groups.map { (key: $0.0, group: DataFrame.Slice(base: $0.1.base, rangeMap: $0.1.rowMap)) }
		self.keyColumnNames = keyColumnNames
		self.keyPrototypes = keyPrototypes
	}

	public var description: String {
		groups.map { "\($0.key.map { String(describing: $0) } ?? "nil"):\n\($0.group)" }.joined(separator: "\n\n")
	}

	// The columns that hold each group's key, repeated for `repeating` rows per group.
	func keyColumns(_ counts: [Int]) -> [AnyColumn] {
		let keys = zip(groups, counts).flatMap { Array(repeating: $0.key, count: $1) }
		if GroupingKey.self == CompositeKey.self {
			return keyColumnNames.indices.map { part in
				makeColumn(like: keyPrototypes[part], name: keyColumnNames[part], values: keys.map { ($0 as! CompositeKey?)?.parts[part].map { $0.base } })
			}
		}
		if GroupingKey.self == AnyHashable.self {
			let values = keys.map { $0.map { AnyHashable($0).base } }
			// a grouping that an app makes from its own groups has no key column to follow
			return [keyPrototypes.first.map { makeColumn(like: $0, name: keyColumnNames[0], values: values) } ?? makeAnyColumn(name: keyColumnNames[0], values: values)]
		}
		return [Column<GroupingKey>(name: keyColumnNames[0], contents: keys).eraseToAnyColumn()]
	}

	public func ungrouped() -> DataFrame {
		var result = DataFrame()
		for column in keyColumns(groups.map { $0.group.shape.rows }) { result.append(column: column) }
		var body = DataFrame()
		for group in groups { body.append(DataFrame(group.group)) }
		for column in body.columns where !keyColumnNames.contains(column.name) { result.append(column: column) }
		return result
	}

	func frame(keys: [AnyColumn], values: [AnyColumn], order: Order?, by orderColumn: Int?) -> DataFrame {
		var result = DataFrame(columns: keys + values)
		if let order, let orderColumn {
			result = result.sorted(on: result.columns[keys.count + orderColumn].name, order: order)
		}
		return result
	}

	public func counts(order: Order? = nil) -> DataFrame {
		let sizes = groups.map { $0.group.shape.rows }
		return frame(keys: keyColumns(Array(repeating: 1, count: groups.count)), values: [Column(name: Defaults.groupCountColumnName, contents: sizes).eraseToAnyColumn()], order: order, by: 0)
	}

	public func aggregated<Element, Result>(on columnNames: [String], naming: (String) -> String, transform: (DiscontiguousColumnSlice<Element>) throws -> Result?) rethrows -> DataFrame {
		var values = [AnyColumn]()
		for name in columnNames {
			var results = [Result?]()
			for group in groups { results.append(try transform(group.group[name, Element.self])) }
			values.append(Column<Result>(name: naming(name), contents: results).eraseToAnyColumn())
		}
		return DataFrame(columns: keyColumns(Array(repeating: 1, count: groups.count)) + values)
	}

	public func filter(_ isIncluded: (DataFrame.Slice) throws -> Bool) rethrows -> RowGrouping<GroupingKey> {
		var copy = self
		copy.groups = try groups.filter { try isIncluded($0.group) }
		return copy
	}

	public func mapGroups(_ transform: (DataFrame.Slice) throws -> DataFrame) rethrows -> RowGrouping<GroupingKey> {
		var copy = self
		copy.groups = try groups.map { entry in
			let frame = try transform(entry.group)
			return (key: entry.key, group: DataFrame.Slice(base: frame, rangeMap: RangeMap([0 ..< frame.shape.rows])))
		}
		return copy
	}

	public func summary() -> any GroupSummaries { summary(of: nonKeyColumnNames) }

	var nonKeyColumnNames: [String] {
		(groups.first?.group.base.columns.map(\.name) ?? []).filter { !keyColumnNames.contains($0) }
	}

	public func summary(of columnNames: [String]) -> any GroupSummaries {
		GroupSummariesStorage(entries: groups.map { (key: $0.key as Any?, summary: $0.group.summaryOfColumns(named: columnNames)) })
	}

	public subscript(keys: Any?...) -> DataFrame.Slice? {
		groups.first { matches($0.key, keys) }?.group
	}

	func matches(_ key: GroupingKey?, _ given: [Any?]) -> Bool {
		if let composite = key as? CompositeKey {
			return composite.parts.count == given.count && zip(composite.parts, given).allSatisfy { equalAny($0.map { $0.base }, $1) }
		}
		guard given.count == 1 else { return false }
		switch (key as Any?, given[0]) {
		case (nil, nil): return true
		case let (k?, g?): return equalAny(k, g)
		default: return false
		}
	}
}

extension RowGrouping: RandomAccessCollection {
	public var startIndex: Int { 0 }
	public var endIndex: Int { groups.count }
	public func index(after i: Int) -> Int { i + 1 }
	public func index(before i: Int) -> Int { i - 1 }
	public var count: Int { groups.count }

	public subscript(position: Int) -> (key: GroupingKey?, group: DataFrame.Slice) { groups[position] }

	public typealias Element = (key: GroupingKey?, group: DataFrame.Slice)
	public typealias Index = Int
	public typealias Indices = Range<Int>
	public typealias Iterator = IndexingIterator<RowGrouping<GroupingKey>>
	public typealias SubSequence = Slice<RowGrouping<GroupingKey>>
}

struct GroupSummariesStorage: GroupSummaries {
	var entries: [(key: Any?, summary: DataFrame)]

	var description: String { description(options: FormattingOptions()) }

	func description(options: FormattingOptions) -> String {
		entries.map { "\($0.key.map { String(describing: $0) } ?? "nil"):\n\($0.summary.description(options: options))" }.joined(separator: "\n\n")
	}

	subscript(keys: Any?...) -> DataFrame? {
		entries.first { entry in
			if let composite = entry.key as? CompositeKey {
				return composite.parts.count == keys.count && zip(composite.parts, keys).allSatisfy { equalAny($0.map { $0.base }, $1) }
			}
			return keys.count == 1 && equalAny(entry.key, keys[0])
		}?.summary
	}
}
