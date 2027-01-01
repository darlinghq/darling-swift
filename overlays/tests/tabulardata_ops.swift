// SPDX-License-Identifier: Apache-2.0
// Sorting, summaries, grouping, joins, splits and explode. Build the overlay module, then: swiftc tabulardata_ops.swift -I <module dir> -L <lib dir> -lTabularData
// Values commented with an X id were measured on macOS 26.1.

import Foundation
import TabularData

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String, line: Int = #line) {
	if !condition() {
		failures += 1
		print("FAIL line \(line): \(message)")
	}
}

// Apple's framework is not held to the checks in here.
func darlingOnly(_ body: () throws -> Void) rethrows {
	#if os(Linux)
	try body()
	#else
	if FileManager.default.fileExists(atPath: "/Volumes/SystemRoot") { try body() }
	#endif
}

var frame = DataFrame()
frame.append(column: Column(name: "k", contents: ["b", "a", "b", "a", "c"]))
frame.append(column: Column(name: "x", contents: [3, 1, 2, 4, 5]))
frame.append(column: Column(name: "y", contents: [1.0, nil, 3.0, 5.0, 7.0]))

// Sorting
let byX = frame.sorted(on: "x", Int.self)
check(byX["x", Int.self].map { $0! } == [1, 2, 3, 4, 5], "sort ascending")
check(frame.sorted(on: "x", Int.self, order: .descending)["x", Int.self].map { $0! } == [5, 4, 3, 2, 1], "sort descending")
check(frame.sorted(on: "y", Double.self)["y", Double.self][4] == nil, "nil sorts last ascending")
check(frame.sorted(on: "y", Double.self, order: .descending)["y", Double.self][4] == nil, "nil sorts last descending")
let byK = frame.sorted(on: ColumnID("k", String.self), ColumnID("x", Int.self))
check(byK["x", Int.self].map { $0! } == [1, 4, 2, 3, 5], "two-key sort")
check(frame.sorted(on: "k")["k", String.self].map { $0! } == ["a", "a", "b", "b", "c"], "type-erased sort")
let stable = frame.sorted(on: "k", String.self)
check(stable["x", Int.self].map { $0! } == [1, 4, 3, 2, 5], "sort is stable")
check(frame.sorted(on: "x", Int.self, by: { $0 > $1 })["x", Int.self].map { $0! } == [5, 4, 3, 2, 1], "comparator sort")

// Summaries
let xs = frame["x", Int.self].numericSummary()
check(xs.someCount == 5 && xs.noneCount == 0 && xs.min == 1 && xs.max == 5 && xs.mean == 3 && xs.median == 3, "numeric summary: \(xs)")
let ys = frame["y", Double.self].numericSummary()
check(ys.someCount == 4 && ys.noneCount == 1 && ys.mean == 4 && ys.min == 1 && ys.max == 7, "numeric summary with nil: \(ys)")
check(ys.median == 4, "even-count median is the mean of the middle pair: \(ys.median)")
let ks = frame["k", String.self].summary()
check(ks.uniqueCount == 3 && Set(ks.mode) == ["a", "b"] && ks.someCount == 5, "categorical summary with a tie: \(ks)")
let table = frame.summary()
check(table.shape.rows == 3 && table.shape.columns == 12, "frame summary shape \(table.shape)")
check(table.columns.map(\.name) == ["column", "mean", "std", "min", "max", "median", "Q1", "Q3", "mode", "uniqueCount", "noneCount", "someCount"], "summary column names")
check(table["column", String.self].map { $0! } == ["k", "x", "y"], "summary rows")
check(table["mean", Double.self][1] == 3 && table["mean", Double.self][0] == nil, "summary mean and missing mean for text")
check(table["uniqueCount", Int.self][0] == 3 && table["uniqueCount", Int.self][1] == 5, "summary unique count")

// Measured on macOS 26.1: X143, X153 and X154
var measured = DataFrame()
measured.append(column: Column<Int>(name: "i", contents: [1, 2, 2, 3, 3, nil]))
measured.append(column: Column<String>(name: "s", contents: ["b", "a", "b", "a", nil, "c"]))
let summary = measured.summary()
check(summary["uniqueCount", Int.self].map { $0 } == [4, 4], "a missing value counts as unique: \(summary["uniqueCount", Int.self].map { $0 })")
check((summary["mode"][0] as? [Any]) as? [Int] == [2, 3], "numeric columns have a mode: \(String(describing: summary["mode"][0]))")
let numericText = "\(measured["i", Int.self].numericSummary())"
darlingOnly { check(numericText == "NumericSummary(someCount: 5, noneCount: 1, mean: 2.2, standardDeviation: 0.8366600265340756, min: 1.0, max: 3.0, firstQuartile: 2.0, median: 2.0, thirdQuartile: 3.0)", "numeric summary text: \(numericText)") }
let categoricalText = "\(measured["s", String.self].summary())"
darlingOnly { check(categoricalText == "CategoricalSummary(someCount: 5, noneCount: 1, uniqueCount: 4, mode: [\"b\", \"a\"])", "categorical summary text: \(categoricalText)") }
for contents: [Double?] in [[], [nil, nil]] {
	let empty = Column<Double>(name: "x", contents: contents).numericSummary()
	check([empty.mean, empty.standardDeviation, empty.min, empty.max, empty.median, empty.firstQuartile, empty.thirdQuartile].allSatisfy { $0.isNaN }, "empty summary is NaN: \(empty)")
}
var allNil = DataFrame()
allNil.append(column: Column<String>(name: "g", contents: ["none", "none"]))
allNil.append(column: Column<Double>(name: "x", contents: [nil, nil]))
let quantiles = allNil.grouped(by: ColumnID("g", String.self)).quantiles(ColumnID("x", Double.self), quantile: 0.5)
check(quantiles.columns[1].name == "quantile(x)" && (quantiles.columns[1][0] as? Double)?.isNaN == true, "quantile of no values: \(quantiles)")

func col<T>(_ f: DataFrame, _ i: Int, _ t: T.Type) -> [T?] { Array(f.columns[i].assumingType(t)) }

// Grouping
let grouped = frame.grouped(by: "k")
check(grouped.counts().shape == (3, 2), "counts shape \(grouped.counts().shape)")
let counts = frame.grouped(by: ColumnID("k", String.self)).counts()
check(counts["k", String.self].map { $0! } == ["b", "a", "c"], "groups in first-appearance order")
check(col(counts, counts.columns.count - 1, Int.self).map { $0! } == [2, 2, 1], "group counts")
let sums = frame.grouped(by: ColumnID("k", String.self)).sums(ColumnID("x", Int.self))
check(col(sums, 1, Int.self).map { $0! } == [5, 5, 5], "group sums: \(sums)")
let means = frame.grouped(by: ColumnID("k", String.self)).means(ColumnID("y", Double.self))
check(col(means, 1, Double.self)[0] == 2 && col(means, 1, Double.self)[1] == 5, "group means skip nil: \(means)")
let mins = frame.grouped(by: ColumnID("k", String.self)).minimums(ColumnID("x", Int.self))
check(col(mins, 1, Int.self).map { $0! } == [2, 1, 5], "group minimums")
let maxs = frame.grouped(by: ColumnID("k", String.self)).maximums(ColumnID("x", Int.self), order: .descending)
check(col(maxs, 1, Int.self).map { $0! } == [5, 4, 3], "group maximums ordered")
let kept = frame.grouped(by: ColumnID("k", String.self)).filter { $0.shape.rows == 2 }
check(kept.count == 2 && kept.ungrouped().shape.rows == 4, "group filter")
let multi = frame.grouped(by: "k", "x")
check(multi.counts().shape.rows == 5, "composite grouping")

// Joins
var other = DataFrame()
other.append(column: Column(name: "k", contents: ["a", "b", "d"]))
other.append(column: Column(name: "x", contents: [10, 20, 40]))
func keys(_ joined: DataFrame, _ name: String) -> [String?] { joined[name, String.self].map { $0 } }
let inner = frame.joined(other, on: "k")
check(inner.shape.rows == 4, "inner join rows \(inner.shape)")
let leftJoin = frame.joined(other, on: "k", kind: .left)
check(leftJoin.shape.rows == 5 && keys(leftJoin, leftJoin.columns[0].name).contains(nil) == false, "left join keeps every left row")
let rightJoin = frame.joined(other, on: "k", kind: .right)
check(rightJoin.shape.rows == 5, "right join rows \(rightJoin.shape)")
let full = frame.joined(other, on: "k", kind: .full)
check(full.shape.rows == 6, "full join rows \(full.shape)")
check(inner.columns.count == 4 && Set(inner.columns.map(\.name)).count == 4, "overlapping non-key names stay distinct: \(inner.columns.map(\.name))")
var renamed = other
renamed.renameColumn("k", to: "key")
let differentKeys = frame.joined(renamed, on: (left: "k", right: "key"))
check(differentKeys.shape.rows == 4 && differentKeys.columns.map(\.name) == ["k", "left.x", "left.y", "right.x"], "join on different key names \(differentKeys.columns.map(\.name))")

// Measured on macOS 26.1: X144, X158 and X159
func texts(_ f: DataFrame, _ i: Int) -> [String] { (0 ..< f.shape.rows).map { f.columns[i][$0].map { "\($0)" } ?? "nil" } }
var doubles = DataFrame()
doubles.append(column: Column<Double>(name: "x", contents: [3.0, nil, .nan, 1.0, nil, 2.0, .nan]))
check(texts(doubles.sorted(on: "x"), 0) == ["3.0", "nan", "1.0", "2.0", "nan", "nil", "nil"], "nil and NaN ascending: \(texts(doubles.sorted(on: "x"), 0))")
check(texts(doubles.sorted(on: ColumnID("x", Double.self), order: .descending), 0) == ["3.0", "nan", "2.0", "1.0", "nan", "nil", "nil"], "nil and NaN descending")
var left = DataFrame()
left.append(column: Column<Int>(name: "a", contents: [1, 2]))
left.append(column: Column<String>(name: "v", contents: ["L1", "L2"]))
var right = DataFrame()
right.append(column: Column<Int>(name: "b", contents: [2, 3]))
right.append(column: Column<String>(name: "v", contents: ["R2", "R3"]))
right.append(column: Column<Int>(name: "w", contents: [20, 30]))
let byBoth = left.joined(right, on: (left: "a", right: "b"), kind: .full)
check(byBoth.columns.map(\.name) == ["a", "left.v", "right.v", "right.w"], "join names: \(byBoth.columns.map(\.name))")
check(texts(byBoth, 0) == ["1", "2", "3"], "one key column, filled from the right: \(texts(byBoth, 0))")
right.renameColumn("b", to: "a")
check(left.joined(right, on: "a").columns.map(\.name) == ["a", "left.v", "right.v", "right.w"], "same-key join names")

// Splits
var big = DataFrame()
big.append(column: Column(name: "n", contents: Array(0 ..< 100)))
big.append(column: Column(name: "g", contents: (0 ..< 100).map { $0 % 4 == 0 ? "p" : "q" }))
let (head, tail) = big.randomSplit(by: 0.7, seed: 7)
check(head.shape.rows == 70 && tail.shape.rows == 30, "random split sizes")
check(Set(head["n", Int.self].map { $0! }).isDisjoint(with: tail["n", Int.self].map { $0! }), "split parts are disjoint")
let (head2, _) = big.randomSplit(by: 0.7, seed: 7)
check(head["n", Int.self].map { $0! } == head2["n", Int.self].map { $0! }, "same seed, same split")
let (trainFrame, testFrame) = big.stratifiedSplit(on: "g", by: 0.8, randomSeed: 3)
check(trainFrame.shape.rows + testFrame.shape.rows == 100, "stratified split covers every row")
check(trainFrame["g", String.self].filter { $0 == "p" }.count == 20, "stratified keeps the proportion in each stratum")

// Explode
var listed = DataFrame()
listed.append(column: Column(name: "id", contents: [1, 2, 3]))
listed.append(column: Column(name: "v", contents: [[1, 2], [], [3]]))
let flat = listed.explodingColumn(ColumnID("v", [Int].self))
check(flat.shape.rows == 3 && flat["id", Int.self].map { $0! } == [1, 1, 3], "explode drops the row with an empty list")
check(flat["v", Int.self].map { $0 } == [1, 2, 3], "explode values")
var missing = DataFrame()
missing.append(column: Column<Int>(name: "id", contents: [1, 2]))
missing.append(column: Column<[Int]>(name: "v", contents: [nil, [3]]))
check(missing.explodingColumn(ColumnID("v", [Int].self))["id"].map { $0 as? Int } == [2], "explode drops the row with a missing list")

var sides = DataFrame()
sides.append(column: Column(name: "id", contents: [2]))
sides.append(column: Column(name: "w", contents: [1.5]))
var only = DataFrame()
only.append(column: Column(name: "id", contents: [2]))
only.append(column: Column(name: "only", contents: ["b"]))
check(only.joined(sides, on: "id").columns.map(\.name) == ["id", "left.only", "right.w"], "prefixes without a collision")

// A row with a missing key is dropped by every join, measured on macOS 26
var holes = DataFrame()
holes.append(column: Column(name: "k", contents: ["a", nil]))
for kind in [JoinKind.inner, .left, .right, .full] {
	check(holes.joined(holes, on: "k", kind: kind).shape.rows == 1, "nil keys, \(kind)")
}

// The key columns keep a type of the app, measured on macOS 26
enum Letter: Hashable { case a, b, c }
var letters = DataFrame()
letters.append(column: Column(name: "k", contents: [Letter.a, .b]))
letters.append(column: Column(name: "v", contents: [1, 2]))
var others = DataFrame()
others.append(column: Column(name: "k", contents: [Letter.b, .c]))
check(letters.joined(others, on: ColumnID("k", Letter.self), kind: .full)["k", Letter.self].map { $0 } == [.a, .b, .c], "enum keys, full")
check(letters.joined(others, on: "k", kind: .right)["k", Letter.self].map { $0 } == [.b, .c], "enum keys, right")
check(letters.grouped(by: "k").counts(order: nil)["k", Letter.self].map { $0 } == [.a, .b], "enum keys, one group column")
let twoKeys = letters.grouped(by: "k", "v").counts(order: nil)
check(twoKeys["k", Letter.self].map { $0 } == [.a, .b] && twoKeys["v", Int.self].map { $0 } == [1, 2], "enum keys, two group columns")

// NaN keys, joins and distinct at a size where colliding hashes take seconds. macOS 26 takes 10 to 36 s for two of them
let size = 10_000
var colliding = DataFrame()
colliding.append(column: Column(name: "x", contents: Array(repeating: Double.nan, count: size)))
colliding.append(column: Column(name: "y", contents: Array(0 ..< size)))
func timed(_ label: String, _ body: () -> Int, expecting: Int) {
	let start = Date()
	let found = body()
	let seconds = Date().timeIntervalSince(start)
	check(found == expecting && seconds < 5, "\(label): \(found) in \(seconds) s")
}
darlingOnly {
	timed("composite NaN groups", { colliding.grouped(by: "x", "y").counts(order: nil).shape.rows }, expecting: size)
	timed("stratified NaN split", { let parts = colliding.stratifiedSplit(on: "x", by: 0.5); return parts.0.shape.rows + parts.1.shape.rows }, expecting: size)
	timed("NaN join", { colliding.joined(colliding, on: "x").shape.rows }, expecting: 0)
	timed("NaN distinct", { colliding["x", Double.self].distinct().count }, expecting: size)
}

// NaN, measured on macOS 26
var nans = DataFrame()
nans.append(column: Column(name: "x", contents: [Double.nan, 1.5, nil, .nan, 1.5]))
check(nans.grouped(by: ColumnID("x", Double.self)).map { Array($0.group.rows.indices) } == [[0], [1, 4], [2], [3]], "NaN keys")
check(nans.grouped(by: "x").counts(order: .descending)["count", Int.self].map { $0! } == [2, 1, 1, 1], "untyped NaN keys")
let nanSummary = nans.summary(of: "x")
check(nanSummary["min", Double.self][0] == 1.5 && nanSummary["max", Double.self][0] == 1.5 && nanSummary["uniqueCount", Int.self][0] == 4, "NaN summary")
check(nans["x", Double.self].numericSummary().min == 1.5, "NaN numeric summary")
// A leading NaN stays in min() and max(), a later one is passed over, measured on macOS 26
let leading = Column(name: "x", contents: [Double.nan, 1.5, nil, .nan, 1])
check(leading.min()?.isNaN == true && leading.max()?.isNaN == true, "leading NaN")
check(leading.numericSummary().min == 1 && leading.numericSummary().max == 1.5, "numeric summary passes over NaN")
let later = Column(name: "x", contents: [2, 1.5, Double.nan])
check(later.min() == 1.5 && later.max() == 2, "later NaN")
// The default of a filled column counts, also without a missing element, measured on macOS 26
for (contents, least, most) in [
	([Double.nan, 1.5, nil, 1], 9, 9), ([1.5, .nan, nil, 1], 1, 9), ([1, 2], 1, 9), ([3, nil, 4], 3, 9), ([], nil, nil), ([nil], 9, 9),
	([20, 30], 9, 30), ([.nan], 9, 9), ([10, .nan], 9, 10),
] as [([Double?], Double?, Double?)] {
	let filled = Column(name: "x", contents: contents).filled(with: 9)
	check(filled.min() == least && filled.max() == most, "filled \(contents)")
}
var many = DataFrame()
many.append(column: Column(name: "x", contents: Array(repeating: Double.nan, count: 20_000)))
let started = Date()
let manySummary = many.summary()
check(manySummary["uniqueCount", Int.self][0] == 20_000 && Date().timeIntervalSince(started) < 5, "summary of 20000 NaN")

// A column by itself prints without row numbers
let lonely = "┏━━━━━━━┓\n┃ only  ┃\n┃ <Int> ┃\n┡━━━━━━━┩\n│    10 │\n└───────┘\n"
var single = DataFrame()
single.append(column: Column(name: "only", contents: [10]))
check("\(single["only"])" == lonely && "\(single[0 ..< 1]["only"])" == lonely, "erased column text: \(single["only"])")

// Combine
var combined = frame
combined.combineColumns("x", "k", into: "xk") { (x: Int?, k: String?) -> String? in x.flatMap { "\(k ?? "")\($0)" } }
check(combined["xk", String.self][0] == "b3", "combine columns")

print(failures == 0 ? "tabulardata_ops: ok" : "tabulardata_ops: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
