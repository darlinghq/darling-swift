// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public func joined<R>(_ other: R, on columnName: String, kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol {
		join(other, left: columnName, right: columnName, kind: kind)
	}

	public func joined<R, T>(_ other: R, on columnID: ColumnID<T>, kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol, T: Hashable {
		join(other, left: columnID.name, right: columnID.name, kind: kind)
	}

	public func joined<R>(_ other: R, on columnNames: (left: String, right: String), kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol {
		join(other, left: columnNames.left, right: columnNames.right, kind: kind)
	}

	public func joined<R, T>(_ other: R, on columnIDs: (left: ColumnID<T>, right: ColumnID<T>), kind: JoinKind = .inner) -> DataFrame where R: DataFrameProtocol, T: Hashable {
		join(other, left: columnIDs.left.name, right: columnIDs.right.name, kind: kind)
	}

	// Rows pair up where the key columns, which have the same type (measured), hold equal values; a row with a missing key is dropped by every join (measured). Inner and left joins keep the left
	// row order, right joins the right row order, and a full join appends the unmatched right rows. The result has one key
	// column with the left name, filled from the right for right-only rows. The other columns are prefixed "left." and
	// "right.", whether or not the names collide (measured).
	func join<R: DataFrameProtocol>(_ other: R, left leftName: String, right rightName: String, kind: JoinKind) -> DataFrame {
		let leftFrame = frameValue
		let rightFrame = other.frameValue
		guard let leftIndex = leftFrame.indexOfColumn(leftName) else { fatalError("There is no column named '\(leftName)' in the left DataFrame.") }
		guard let rightIndex = rightFrame.indexOfColumn(rightName) else { fatalError("There is no column named '\(rightName)' in the right DataFrame.") }
		precondition(leftFrame.columns[leftIndex].wrappedElementType == rightFrame.columns[rightIndex].wrappedElementType,
			"Left and right columns must have the same type when joining.")
		let leftKeys = (0 ..< leftFrame.shape.rows).map { leftFrame.columns[leftIndex][$0] as? AnyHashable }
		let rightKeys = (0 ..< rightFrame.shape.rows).map { rightFrame.columns[rightIndex][$0] as? AnyHashable }
		var rightRows = [AnyHashable: [Int]]()
		for (row, key) in rightKeys.enumerated() { if let key, isFindable(key) { rightRows[key, default: []].append(row) } }
		var leftRows = [AnyHashable: [Int]]()
		for (row, key) in leftKeys.enumerated() { if let key, isFindable(key) { leftRows[key, default: []].append(row) } }

		var pairs = [(left: Int?, right: Int?)]()
		switch kind {
		case .inner, .left, .full:
			var matchedRight = Set<Int>()
			for (row, key) in leftKeys.enumerated() {
				if let key, let matches = rightRows[key] {
					for match in matches { pairs.append((row, match)); matchedRight.insert(match) }
				} else if kind != .inner, !leftFrame.columns[leftIndex].isNil(at: row) {
					pairs.append((row, nil))
				}
			}
			if kind == .full { for row in rightKeys.indices where !matchedRight.contains(row) && !rightFrame.columns[rightIndex].isNil(at: row) { pairs.append((nil, row)) } }
		case .right:
			for (row, key) in rightKeys.enumerated() {
				if let key, let matches = leftRows[key] {
					for match in matches { pairs.append((match, row)) }
				} else if !rightFrame.columns[rightIndex].isNil(at: row) {
					pairs.append((nil, row))
				}
			}
		}

		var result = DataFrame()
		let leftGather = pairs.map(\.left)
		let rightGather = pairs.map(\.right)
		for (index, column) in leftFrame.columns.enumerated() {
			var gathered = column.gather(leftGather)
			if index == leftIndex, pairs.contains(where: { $0.left == nil }) {
				let rightKey = rightFrame.columns[rightIndex]
				gathered = makeColumn(like: column.prototype, name: column.name, values: pairs.map { pair in
					pair.left.map { column[$0] } ?? pair.right.flatMap { rightKey[$0] }
				})
			}
			if index != leftIndex { gathered.name = "left.\(column.name)" }
			result.append(column: gathered)
		}
		for (index, column) in rightFrame.columns.enumerated() where index != rightIndex {
			var gathered = column.gather(rightGather)
			gathered.name = "right.\(column.name)"
			result.append(column: gathered)
		}
		return result
	}
}
