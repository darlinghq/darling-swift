// Copyright (C) 2026 Lubos Dolezel

@_spi(SwiftUI) import Observation
import Synchronization

private final class Counter: Observable {
    private let registrar = ObservationRegistrar()
    private var value = 0

    var count: Int {
        get {
            registrar.access(self, keyPath: \.count)
            return value
        }
        set {
            registrar.withMutation(of: self, keyPath: \.count) {
                value = newValue
            }
        }
    }
}

@main
struct ObservationCollectAccessesProbe {
    static func main() {
        let model = Counter()
        var failures = 0
        func check(_ condition: Bool, _ what: String) {
            if !condition { print("FAIL: \(what)"); failures += 1 }
        }

        // A closure that reads nothing observable collects no access list.
        let (plain, none) = _collectObservationAccesses { 41 + 1 }
        check(plain == 42, "the closure's value is returned")
        check(none == nil, "no access list without an observed read")

        // Reads are collected, and the list installs tracking that fires once after a change.
        let (value, accesses) = _collectObservationAccesses { model.count }
        check(value == 0, "the value read inside the closure")
        check(accesses != nil, "an observed read yields an access list")
        let willSet = Mutex(0)
        let didSet = Mutex(0)
        if let accesses {
            let tracking = ObservationTracking(accesses)
            ObservationTracking._installTracking(tracking, willSet: { _ in willSet.withLock { $0 += 1 } }, didSet: { _ in didSet.withLock { $0 += 1 } })
            model.count = 3
            check(willSet.withLock { $0 } == 1 && didSet.withLock { $0 } == 1, "one willSet and one didSet delivery after a change")
            tracking.cancel()
            model.count = 4
            check(willSet.withLock { $0 } == 1, "no delivery after cancel")
        }

        // Nested collection merges the inner reads into the outer list.
        let (_, outer) = _collectObservationAccesses { () -> Int in
            let (inner, innerList) = _collectObservationAccesses { model.count }
            return inner + (innerList == nil ? 1 : 0)
        }
        check(outer != nil, "an inner collection is visible to the outer one")

        precondition(failures == 0, "Observation._collectObservationAccesses")
        print("PASS: Observation._collectObservationAccesses collects and installs")
    }
}
