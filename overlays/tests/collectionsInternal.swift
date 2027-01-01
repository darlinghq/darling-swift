// Copyright (C) 2026 Lubos Dolezel
//
// CollectionsInternal.framework is swift-collections built as one module under that name: a deque, an ordered set,
// a heap and a bit set behave as documented.
import CollectionsInternal
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

var deque: Deque<Int> = [1, 2, 3]
deque.prepend(0)
deque.append(4)
check(Array(deque) == [0, 1, 2, 3, 4], "deque is \(Array(deque))")
check(deque.popFirst() == 0 && deque.popLast() == 4, "deque pops")

var set: OrderedSet<Int> = [3, 1, 2, 1]
check(Array(set) == [3, 1, 2], "ordered set is \(Array(set))")
check(set.append(1).inserted == false && set.append(7).inserted, "ordered set insertion")

var heap = Heap<Int>()
for value in [5, 1, 4, 2, 3] { heap.insert(value) }
check(heap.min == 1, "heap minimum")
var drained: [Int] = []
while let value = heap.popMin() { drained.append(value) }
check(drained == [1, 2, 3, 4, 5], "heap order is \(drained)")

var bits = BitSet([1, 5, 9])
bits.insert(64)
check(bits.contains(5) && bits.contains(64) && !bits.contains(6) && bits.count == 4, "bit set")

if failures == 0 { print("PASS: collectionsInternal") }
exit(failures == 0 ? 0 : 1)
