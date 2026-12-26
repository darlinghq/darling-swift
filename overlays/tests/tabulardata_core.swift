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

// Apple's framework is not held to the checks in here: it writes the keys of a JSON object in no stable order (X142),
// and behaviour without a measurement on a Mac is this overlay's own choice. They run when built on Linux and on Darling.
func darlingOnly(_ body: () throws -> Void) rethrows {
	#if os(Linux)
	try body()
	#else
	if FileManager.default.fileExists(atPath: "/Volumes/SystemRoot") { try body() }
	#endif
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
check(adults.shape.rows == 3 && adults.rows[1]["name"] as? String == "b", "filter slice")
check(DataFrame(adults).shape.rows == 3, "materialized slice")
check(frame.prefix(2).shape.rows == 2 && frame.suffix(1).rows[3]["name"] as? String == "d", "prefix and suffix")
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
var first = literal[1 ..< 3]
first.rows[1] = first.rows[2]
check(first.base["x"][1] as? Int == 3 && first["x"].map { $0 as? Int } == [3, 3], "slice row write goes through the base at the mapped row")

// A slice keeps the row numbers of its table (measured on macOS 26). odd has the rows 1 and 3.
var table = DataFrame()
table.append(column: Column(name: "name", contents: ["a", "b", "c", "d"]))
table.append(column: Column(name: "age", contents: [10, 20, 30, 40]))
let odd = table.filter(on: ColumnID("age", Int.self)) { $0 == 20 || $0 == 40 }
check(Array(odd.rows.indices) == [1, 3] && odd.rows.startIndex == 1 && odd.rows.endIndex == 4 && odd.rows.count == 2, "row indices")
check(odd.rows.index(after: 1) == 3 && odd.rows.map(\.index) == [1, 3], "index after a gap")
check(odd.rows.first?["name"] as? String == "b" && odd.rows.last?["name"] as? String == "d" && odd.rows[3]["age"] as? Int == 40, "row subscript")
let ages = odd["age", Int.self]
check(Array(ages.indices) == [1, 3] && ages.count == 2 && ages[3] == 40 && ages.map { $0 } == [20, 40], "column slice indices")
check(ages.sum() == 60 && ages.missingCount == 0, "column slice aggregates")
check(odd["name"].count == 2 && odd["name"].first as? String == "b" && odd["name"].map { $0 as? String } == ["b", "d"], "erased column slice")
let erased = odd["name"]
check(erased.index(after: 1) == 3 && erased.index(1, offsetBy: 1) == 2 && erased.distance(from: 1, to: 4) == 3, "erased column slice counts in integers")
check(erased[2] as? String == "c", "erased column slice reads through a gap")
check(odd.rows[2]["name"] as? String == "c", "row view reads through a gap")
// Gaps and the start of a slice, measured on macOS 26
check(!odd["name"].isNil(at: 2) && !ages.isNil(at: 2), "isNil in a gap")
check(odd["name"][0] as? String == "a", "erased column slice reads before its start")
var dropped = odd
dropped.rows[2]["age"] = 9
check(dropped.base["age"].map { $0 as? Int } == [10, 20, 30, 40], "a row written into a gap")
var repeated = DataFrame()
repeated.append(column: Column(name: "a", contents: [1, nil, nil, 1, 2, nil]))
check(repeated["a"].distinct().count == 3, "untyped distinct keeps one nil")
let lists = Data(#"[{"a":[1,2],"o":{"b":1}}]"#.utf8)
let parsed = try DataFrame(jsonData: lists), reparsed = try DataFrame(jsonData: lists)
let otherList = try DataFrame(jsonData: Data(#"[{"a":[1,3],"o":{"b":1}}]"#.utf8))
let otherObject = try DataFrame(jsonData: Data(#"[{"a":[1,2],"o":{"b":2}}]"#.utf8))
check(parsed == reparsed, "equal array and object columns")
// Darling only: macOS finds these equal (measured)
darlingOnly { check(parsed != otherList && parsed != otherObject, "different arrays and objects") }
var through = table["age"]
through[0 ..< 4][1] = 21
var part = through[1 ..< 3]
part[2] = 31
check(part.map { $0 as? Int } == [21, 31], "write through an erased slice")
var whole = table["age"]
whole[1 ..< 3] = through[2 ..< 4]
check(whole.map { $0 as? Int } == [10, 30, 40, 40], "range setter of a column")
part[1 ..< 3] = through[0 ..< 2]
check(part.map { $0 as? Int } == [10, 21], "range setter of a column slice")
var ranged = table
ranged.rows[0 ..< 2] = table.rows[2 ..< 4]
// Darling only: the setter changes nothing on macOS (measured)
darlingOnly { check(ranged["age"].map { $0 as? Int } == [30, 40, 30, 40], "range setter of rows") }
// Not measured: the range setter of a frame
var replaced = table
replaced[0 ..< 2] = table[2 ..< 4]
darlingOnly { check(replaced["age"].map { $0 as? Int } == [30, 40, 30, 40], "range setter of a frame") }
check(odd["name"].distinct().count == 2 && odd == table.filter(on: ColumnID("age", Int.self)) { $0 == 20 || $0 == 40 }, "distinct and equality")
check(Array(DataFrame(odd).rows.indices) == [0, 1], "materialized rows count from zero")
check(Array(odd.filter(on: "age", Int.self) { $0 == 40 }.rows.indices) == [3], "filter of a slice")
check(Array(odd.prefix(1).rows.indices) == [1] && Array(odd.suffix(1).rows.indices) == [3], "prefix and suffix of a slice")
check(Array(table.suffix(2).rows.indices) == [2, 3] && Array(table[1 ..< 4].prefix(2).rows.indices) == [1, 2], "slice of a slice")
check(odd.grouped(by: ColumnID("name", String.self)).map { Array($0.group.rows.indices) } == [[1], [3]], "groups of a slice")
let parts = odd.randomSplit(by: 0.5, seed: 1)
check((Array(parts.0.rows.indices) + Array(parts.1.rows.indices)).sorted() == [1, 3], "split of a slice")
let oddCSV = String(decoding: try odd.csvRepresentation(), as: UTF8.self)
check(oddCSV == "name,age\nb,20\nd,40\n", "CSV of a slice")
let json = try DataFrame(jsonData: try odd.jsonRepresentation())
check(json["age"].map { $0 as? Int } == [20, 40], "JSON of a slice")
check(odd.sorted(on: "age", Int.self, order: .descending)["age"].map { $0 as? Int } == [40, 20], "sort of a slice")
check(odd.summary(of: "age")["max", Double.self][0] == 40, "summary of a slice")
check(odd.joined(table, on: "name").shape.rows == 2 && table.joined(odd, on: "name", kind: .left).shape.rows == 4, "join of a slice")
let encoded = try Column(name: "age", contents: ages).encoded(using: JSONEncoder())
check(encoded.count == 2, "Combine encoding of a column slice")
let oddText = "\(odd)"
check(oddText.contains("│ 1 │ b ") && oddText.contains("│ 3 │ d ") && !oddText.contains("│ 0 │"), "printed row numbers: \(oddText)")
var writable = odd
writable.rows[1] = writable.rows[3]
check(writable.base["age"].map { $0 as? Int } == [10, 40, 30, 40], "row write at a base row")

darlingOnly {
	check(odd.rows.index(before: 4) == 3, "index before")
	check(ages.argmin() == 1 && ages.argmax() == 3, "positions of the extremes")
	check(ages.filter { $0 == 40 }.indices.map { $0 } == [3] && ages.distinct().indices.map { $0 } == [1, 3], "filter and distinct of a gap")
	check(ages[2 ..< 4].indices.map { $0 } == [3] && odd["name"][3] as? String == "d", "range and erased element of a column slice")
	check(table[1 ..< 4][2 ..< 4].rows.map { $0["name"] as? String } == ["c", "d"], "a range of a slice takes base rows")
	check(odd.grouped(by: "name", "age").ungrouped().shape.rows == 2, "composite grouping of a slice")
	check(odd.stratifiedSplit(on: "name", by: 1.0).0.shape.rows == 2, "stratified split of a slice")
	var shifted = ages
	shifted += 1
	shifted[3 ..< 4] = shifted[1 ..< 2]
	check(shifted.map { $0 } == [21, 21], "writing through a column slice")
}

// Row subscripts with setters
var rowFrame: DataFrame = ["n": [1, 2, 3], "s": ["a", "b", "c"]]
var row = rowFrame.rows[1]
row["n", Int.self] = 20
row[1, String.self] = nil
row["s"] = "z"
rowFrame.rows[1] = row
check(rowFrame["n"][1] as? Int == 20 && rowFrame["s"][1] as? String == "z", "row subscript setters")
let rowN = ColumnID("n", Int.self)
row[rowN] = nil
check(row["n"] == nil, "row ColumnID setter")

// Scalar operators
let nums = Column(name: "n", contents: [1, 2, nil, 4])
check(Array(nums + 1) == [2, 3, nil, 5] && Array(10 - nums) == [9, 8, nil, 6], "scalar + and - on an optional column")
let filledCol = Column(name: "i", contents: [1, 5, 3]).filled(with: 0)
check((filledCol < 4) == [true, false, true] && (3 == filledCol) == [false, false, true], "scalar comparison")
check((filledCol >= 3) == [false, true, true] && (4 > filledCol) == [true, false, true], "scalar comparison, other side")

print(failures == 0 ? "tabulardata_core: ok" : "tabulardata_core: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
