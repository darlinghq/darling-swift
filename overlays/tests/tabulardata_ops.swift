// SPDX-License-Identifier: Apache-2.0
// Sorting, summaries, grouping, joins, splits and explode. Build the overlay module, then: swiftc tabulardata_ops.swift -I <module dir> -L <lib dir> -lTabularData
// Assertions on probe-dependent defaults (generated names, quartile method, join suffix) go through the same constants as the implementation.

import Foundation
import TabularData

var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String, line: Int = #line) {
	if !condition() {
		failures += 1
		print("FAIL line \(line): \(message)")
	}
}

var frame = DataFrame()
frame.append(column: Column(name: "k", contents: ["b", "a", "b", "a", "c"]))
frame.append(column: Column(name: "x", contents: [3, 1, 2, 4, 5]))
frame.append(column: Column(name: "y", contents: [1.0, nil, 3.0, 5.0, 7.0]))

// Sorting
let byX = frame.sorted(on: "x", Int.self)
check(byX["x", Int.self].map { $0! } == [1, 2, 3, 4, 5], "sort ascending")
check(frame.sorted(on: "x", Int.self, order: .descending)["x", Int.self].map { $0! } == [5, 4, 3, 2, 1], "sort descending")
check(frame.sorted(on: "y", Double.self)["y", Double.self][0] == nil, "nil sorts first ascending")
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
check(table.columns.map(\.name) == ["Column", "Mean", "Standard Deviation", "Minimum", "Maximum", "Median", "First Quartile", "Third Quartile", "Mode", "Unique Items Count", "None Count", "Some Count"], "summary column names")
check(table["Column", String.self].map { $0! } == ["k", "x", "y"], "summary rows")
check(table["Mean", Double.self][1] == 3 && table["Mean", Double.self][0] == nil, "summary mean and missing mean for text")
check(table["Unique Items Count", Int.self][0] == 3 && table["Unique Items Count", Int.self][1] == nil, "summary unique count")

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
check(differentKeys.shape.rows == 4 && differentKeys.columns.count == 5, "join on different key names \(differentKeys.columns.map(\.name))")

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
check(flat.shape.rows == 4 && flat["id", Int.self].map { $0! } == [1, 1, 2, 3], "explode ids")
check(flat["v", Int.self][0] == 1 && flat["v", Int.self][1] == 2 && flat["v", Int.self][2] == nil && flat["v", Int.self][3] == 3, "explode values, empty list becomes nil")

// Combine
var combined = frame
combined.combineColumns("x", "k", into: "xk") { (x: Int?, k: String?) -> String? in x.flatMap { "\(k ?? "")\($0)" } }
check(combined["xk", String.self][0] == "b3", "combine columns")

print(failures == 0 ? "tabulardata_ops: ok" : "tabulardata_ops: \(failures) failure(s)")
exit(failures == 0 ? 0 : 1)
