// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public func joined<R>(_ other: R, on columnName: String, kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol {
		join(other, left: columnName, right: columnName, kind: kind, sharesKey: true)
	}

	public func joined<R, T>(_ other: R, on columnID: ColumnID<T>, kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol, T: Hashable {
		join(other, left: columnID.name, right: columnID.name, kind: kind, sharesKey: true)
	}

	public func joined<R>(_ other: R, on columnNames: (left: String, right: String), kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol {
		join(other, left: columnNames.left, right: columnNames.right, kind: kind, sharesKey: false)
	}

	public func joined<R, T>(_ other: R, on columnIDs: (left: ColumnID<T>, right: ColumnID<T>), kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol, T: Hashable {
		join(other, left: columnIDs.left.name, right: columnIDs.right.name, kind: kind, sharesKey: false)
	}

	// Rows pair up where the key columns hold equal values; a missing key never matches. Inner and left joins keep the left
	// row order, right joins the right row order, and a full join appends the unmatched right rows. A right column whose
	// name is already taken is renamed by ProbeDefaults.joinedRightColumnName. When both sides use one key name the result has a
	// single key column whose value for right-only rows comes from ProbeDefaults.joinedKeyValue.
	func join<R: DataFrameProtocol>(_ other: R, left leftName: String, right rightName: String, kind: JoinKind, sharesKey: Bool) -> DataFrame {
		let leftFrame = frameValue
		let rightFrame = other.frameValue
		guard let leftIndex = leftFrame.indexOfColumn(leftName) else { fatalError("There is no column named '\(leftName)' in the left DataFrame.") }
		guard let rightIndex = rightFrame.indexOfColumn(rightName) else { fatalError("There is no column named '\(rightName)' in the right DataFrame.") }
		let leftKeys = (0 ..< leftFrame.shape.rows).map { leftFrame.columns[leftIndex][$0] as? AnyHashable }
		let rightKeys = (0 ..< rightFrame.shape.rows).map { rightFrame.columns[rightIndex][$0] as? AnyHashable }
		var rightRows = [AnyHashable: [Int]]()
		for (row, key) in rightKeys.enumerated() { if let key { rightRows[key, default: []].append(row) } }
		var leftRows = [AnyHashable: [Int]]()
		for (row, key) in leftKeys.enumerated() { if let key { leftRows[key, default: []].append(row) } }

		var pairs = [(left: Int?, right: Int?)]()
		switch kind {
		case .inner, .left, .full:
			var matchedRight = Set<Int>()
			for (row, key) in leftKeys.enumerated() {
				if let key, let matches = rightRows[key] {
					for match in matches { pairs.append((row, match)); matchedRight.insert(match) }
				} else if kind != .inner {
					pairs.append((row, nil))
				}
			}
			if kind == .full { for row in rightKeys.indices where !matchedRight.contains(row) { pairs.append((nil, row)) } }
		case .right:
			for (row, key) in rightKeys.enumerated() {
				if let key, let matches = leftRows[key] {
					for match in matches { pairs.append((match, row)) }
				} else {
					pairs.append((nil, row))
				}
			}
		}

		var result = DataFrame()
		let leftGather = pairs.map(\.left)
		let rightGather = pairs.map(\.right)
		for (index, column) in leftFrame.columns.enumerated() {
			var gathered = column.gather(leftGather)
			if sharesKey, index == leftIndex, pairs.contains(where: { $0.left == nil }) {
				let fromRight = rightFrame.columns[rightIndex].gather(rightGather)
				gathered = makeAnyColumn(name: column.name, values: (0 ..< pairs.count).map { ProbeDefaults.joinedKeyValue(left: gathered[$0], right: fromRight[$0]) })
				if gathered.wrappedElementType != column.wrappedElementType { gathered = column.gather(leftGather) }
			}
			result.append(column: gathered)
		}
		for (index, column) in rightFrame.columns.enumerated() where !(sharesKey && index == rightIndex) {
			var gathered = column.gather(rightGather)
			var name = column.name
			if result.indexOfColumn(name) != nil { name = ProbeDefaults.joinedRightColumnName(name, isTaken: { result.indexOfColumn($0) != nil }) }
			gathered.name = name
			result.append(column: gathered)
		}
		return result
	}
}
