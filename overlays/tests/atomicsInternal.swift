// Copyright (C) 2026 Lubos Dolezel
// SPDX-License-Identifier: Apache-2.0
//
// AtomicsInternal.framework is swift-atomics built under that module name: integer, bool, pointer and reference
// atomics load, store, exchange, compare-exchange and update in place, from several threads at once.
//
// Compile with -Xcc -DATOMICS_NATIVE_BUILTINS -Xcc -fmodule-map-file=<swift-atomics>/Sources/_AtomicsShims/include/module.modulemap
// -Xcc -I<swift-atomics>/Sources/_AtomicsShims/include: the module imports the _AtomicsShims clang module.
import AtomicsInternal
import Dispatch
import Darwin

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

let counter = ManagedAtomic<Int>(0)
check(counter.load(ordering: .acquiring) == 0, "a new atomic holds its initial value")
counter.store(5, ordering: .releasing)
check(counter.exchange(7, ordering: .acquiringAndReleasing) == 5, "exchange returns the old value")
let (exchanged, original) = counter.compareExchange(expected: 7, desired: 9, ordering: .sequentiallyConsistent)
check(exchanged && original == 7 && counter.load(ordering: .relaxed) == 9, "compare-exchange succeeds on a match")
let (failedExchange, current) = counter.compareExchange(expected: 1, desired: 2, ordering: .sequentiallyConsistent)
check(!failedExchange && current == 9, "compare-exchange fails on a mismatch and returns the current value")
check(counter.wrappingIncrementThenLoad(ordering: .relaxed) == 10, "increment then load")
check(counter.loadThenWrappingDecrement(by: 3, ordering: .relaxed) == 10 && counter.load(ordering: .relaxed) == 7, "load then decrement")

let flag = ManagedAtomic<Bool>(false)
check(flag.logicalOrThenLoad(with: true, ordering: .relaxed), "bool or")
check(!flag.logicalAndThenLoad(with: false, ordering: .relaxed), "bool and")

let bits = ManagedAtomic<UInt8>(0b1100)
check(bits.bitwiseAndThenLoad(with: 0b0110, ordering: .relaxed) == 0b0100, "bitwise and")
check(bits.bitwiseXorThenLoad(with: 0b0001, ordering: .relaxed) == 0b0101, "bitwise xor")

final class Box { let value: Int; init(_ value: Int) { self.value = value } }
extension Box: AtomicReference {}
let reference = ManagedAtomic<Box>(Box(1))
check(reference.exchange(Box(2), ordering: .relaxed).value == 1 && reference.load(ordering: .relaxed).value == 2, "a reference atomic swaps objects")

let optional = ManagedAtomic<Box?>(nil)
check(optional.load(ordering: .relaxed) == nil, "an optional reference atomic starts empty")

let unsafeAtomic = UnsafeAtomic<UInt32>.create(0)
check(unsafeAtomic.wrappingIncrementThenLoad(by: 41, ordering: .relaxed) == 41, "an atomic over raw storage")
unsafeAtomic.destroy()

let dw = ManagedAtomic<DoubleWord>(DoubleWord(first: 1, second: 2))
let (dwOK, _) = dw.compareExchange(expected: DoubleWord(first: 1, second: 2), desired: DoubleWord(first: 3, second: 4), ordering: .sequentiallyConsistent)
check(dwOK && dw.load(ordering: .relaxed) == DoubleWord(first: 3, second: 4), "a double-word compare-exchange")

let shared = ManagedAtomic<Int>(0)
dispatch_apply(8, dispatch_get_global_queue(0, 0)) { _ in
    for _ in 0..<10_000 { shared.wrappingIncrement(ordering: .relaxed) }
}
check(shared.load(ordering: .relaxed) == 80_000, "increments from 8 threads are not lost")

if failures == 0 { print("PASS: atomicsInternal") }
exit(failures == 0 ? 0 : 1)
