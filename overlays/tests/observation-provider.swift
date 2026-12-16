// Copyright (C) 2026 Lubos Dolezel

import Observation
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
struct ObservationProviderProbe {
    static func main() {
        let model = Counter()
        let deliveries = Mutex(0)

        withObservationTracking {
            precondition(model.count == 0)
        } onChange: {
            deliveries.withLock { $0 += 1 }
        }

        model.count = 7
        precondition(model.count == 7)
        precondition(deliveries.withLock { $0 } == 1)

        model.count = 9
        precondition(model.count == 9)
        precondition(deliveries.withLock { $0 } == 1)
        print("PASS: Observation tracks property access and delivers one change")
    }
}
