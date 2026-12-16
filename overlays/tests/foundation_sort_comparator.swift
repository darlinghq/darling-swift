// Copyright (C) 2026 Lubos Dolezel

import Foundation

#if FOUNDATION_SORT_SOURCE_TEST
import FoundationSortSource
typealias TestComparator = FoundationSortSource.SortComparator
typealias TestOrder = FoundationSortSource.SortOrder
typealias TestComparableComparator<Value: Comparable> = FoundationSortSource.ComparableComparator<Value>
#else
typealias TestComparator = SortComparator
typealias TestOrder = SortOrder
typealias TestComparableComparator<Value: Comparable> = ComparableComparator<Value>
#endif

struct Item: Equatable, Sendable {
    let group: Int
    let priority: Int
    let label: String
}

struct ItemComparator: TestComparator {
    enum Field: Hashable, Sendable { case group, priority }

    let field: Field
    var order: TestOrder = .forward

    func compare(_ lhs: Item, _ rhs: Item) -> ComparisonResult {
        let left = field == .group ? lhs.group : lhs.priority
        let right = field == .group ? rhs.group : rhs.priority
        return TestComparableComparator<Int>(order: order).compare(left, right)
    }
}

let a = Item(group: 1, priority: 2, label: "a")
let b = Item(group: 1, priority: 3, label: "b")
let c = Item(group: 0, priority: 1, label: "c")
let d = Item(group: 1, priority: 3, label: "d")
let input = [a, b, c, d]
let group = ItemComparator(field: .group)
let priority = ItemComparator(field: .priority, order: .reverse)

precondition(group.compare(a, b) == .orderedSame)
precondition(priority.compare(a, b) == .orderedDescending)
precondition(input.sorted(using: group) == [c, a, b, d])
precondition(input.sorted(using: [group, priority]) == [c, b, d, a])
precondition([group, priority].compare(a, b) == .orderedDescending)
precondition([ItemComparator]().compare(a, b) == .orderedSame)

var output = input
output.sort(using: [group, priority])
precondition(output == [c, b, d, a])
output = input
output.sort(using: group)
precondition(output == [c, a, b, d])

var comparator = TestComparableComparator<Int>()
precondition([3, -1, 0].sorted(using: comparator) == [-1, 0, 3])
comparator.order = .reverse
precondition([3, -1, 0].sorted(using: comparator) == [3, 0, -1])

let encoder = JSONEncoder()
let decoder = JSONDecoder()
let encodedForward = try encoder.encode(TestOrder.forward)
let encodedReverse = try encoder.encode(TestOrder.reverse)
precondition(String(decoding: encodedForward, as: UTF8.self) == "true")
precondition(String(decoding: encodedReverse, as: UTF8.self) == "false")
let decodedForward = try decoder.decode(TestOrder.self, from: encodedForward)
let decodedReverse = try decoder.decode(TestOrder.self, from: encodedReverse)
precondition(decodedForward == .forward && decodedReverse == .reverse)
print("Foundation sort comparators passed")
