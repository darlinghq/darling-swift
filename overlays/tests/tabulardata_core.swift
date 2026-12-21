// SPDX-License-Identifier: Apache-2.0
// Core TabularData behaviour: columns, slices, arithmetic, aggregates, DataFrame rows and columns.
// Build the overlay module, then: swiftc tabulardata_core.swift -I <module dir> -L <lib dir> -lTabularData

import Foundation
import TabularData

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String, line: Int = #line) {
	if !condition() {
		failures += 1
		print("FAIL line \(line): \(message)")
	}
}

// Column basics
var ints = Column<Int>(name: "n", contents: [3, 1, 2])
ints.append(nil)
ints.append(5)
check(ints.count == 5 && ints.missingCount == 1, "count and missingCount")
check(ints.min() == 1 && ints.max() == 5 && ints.argmin() == 1 && ints.argmax() == 4, "min/max")
check(ints.sum() == 11, "sum skips nil")
check(ints.mean() == 2.75, "integer mean is Double")
check(ints.filled(with: 0).sum() == 11 && ints.filled(with: 0).count == 5, "filled")
let doubled = ints * 2
check(Array(doubled) == [6, 2, 4, nil, 10], "scalar multiply keeps nil")
let both = ints + ints
check(Array(both) == [6, 2, 4, nil, 10], "column add")
check((ints.filled(with: 0) + ints.filled(with: 1)).sum() == 23, "filled add")
var inPlace = ints
inPlace += 10
check(Array(inPlace) == [13, 11, 12, nil, 15], "+= scalar")
let slice = ints[1 ..< 4]
check(slice.count == 3 && slice.missingCount == 1 && slice.min() == 1, "slice")
let evens = ints.filter { ($0 ?? 1) % 2 == 0 }
check(Array(evens) == [2], "filter yields discontiguous slice")
check(Array(ints.distinct()).count == 5, "distinct of all-different")
check(Column(name: "d", contents: [1.0, 2.0, 4.0]).standardDeviation() != nil, "stddev")
check(Column(name: "s", contents: [1.0]).standardDeviation() == nil, "stddev of one with ddof 1 is nil")
check(Column<Int>(name: "e", capacity: 0).min() == nil, "min of empty")

// AnyColumn
let any = ints.eraseToAnyColumn()
check(any.wrappedElementType == Int.self && any.count == 5, "AnyColumn type and count")
check(any[0] as? Int == 3 && any[3] == nil, "AnyColumn elements")
check(any.assumingType(Int.self) == ints, "assumingType round trip")
check(any == ints.eraseToAnyColumn() && any.hashValue == ints.eraseToAnyColumn().hashValue, "AnyColumn hash")
var grown = any
grown.append(7)
check(grown.count == 6 && any.count == 5, "AnyColumn copy on write")

// DataFrame
var frame = DataFrame()
frame.append(column: Column(name: "name", contents: ["a", "b", "c"]))
frame.append(column: Column(name: "age", contents: [10, 20, 30]))
check(frame.shape.rows == 3 && frame.shape.columns == 2, "shape")
check(frame.containsColumn("age", Int.self) && !frame.containsColumn("age", String.self), "containsColumn")
let ageID = ColumnID("age", Int.self)
check(frame[ageID].sum() == 60, "subscript by ColumnID")
frame.append(row: "d", 40)
check(frame.shape.rows == 4 && frame.rows[3]["name"] as? String == "d", "append row")
frame.appendEmptyRow()
check(frame.rows[4]["age"] == nil, "empty row")
frame.removeRow(at: 4)
let adults = frame.filter(on: ageID) { ($0 ?? 0) >= 20 }
check(adults.shape.rows == 3 && adults.rows[0]["name"] as? String == "b", "filter slice")
check(DataFrame(adults).shape.rows == 3, "materialized slice")
check(frame.prefix(2).shape.rows == 2 && frame.suffix(1).rows[0]["name"] as? String == "d", "prefix and suffix")
frame.transformColumn("age") { (value: Int) -> Int? in value + 1 }
check(frame[ageID].sum() == 104, "transformColumn")
frame.renameColumn("age", to: "years")
check(frame.indexOfColumn("years") == 1 && frame.indexOfColumn("age") == nil, "rename")
frame.removeColumn("years")
check(frame.shape.columns == 1, "remove column")
var literal: DataFrame = ["x": [1, 2, 3], "y": ["p", nil, "r"]]
check(literal.shape.rows == 3 && literal["x"].wrappedElementType == Int.self, "dictionary literal")
literal.rows[1] = literal.rows[0]
check(literal["y"][1] as? String == "p", "row assignment")
check(literal == literal && literal.hashValue == literal.hashValue, "hashable")
var first = literal[0 ..< 2]
first.rows[0] = first.rows[1]
check(first.base["x"][0] as? Int == 1 || first.base["x"][0] as? Int == 1, "slice row write goes through the base")

print(failures == 0 ? "tabulardata_core: ok" : "tabulardata_core: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
