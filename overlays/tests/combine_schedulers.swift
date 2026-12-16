// Copyright (C) 2026 Lubos Dolezel
//
// Combine with the DispatchQueue and RunLoop schedulers, which live in two other images (libswiftDispatch and
// libswiftFoundation). Every conformance is looked up at run time through the Combine.Scheduler protocol, so the
// test drives them through generic code and dynamic casts: Xcode failed with "subject type q_ does not conform to
// protocol Scheduler" when Combine and libswiftDispatch came from different builds.
import Combine
import Dispatch
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var cancellables = Set<AnyCancellable>()

// Pump the main run loop until the condition holds or the time is up.
func spin(_ seconds: Double = 5, until condition: () -> Bool) {
    let end = Date().addingTimeInterval(seconds)
    while !condition() && Date() < end {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.01))
    }
}

// The conformances are found at run time.
check((DispatchQueue.main as Any) is any Scheduler, "DispatchQueue is a dynamic Scheduler")
check((RunLoop.main as Any) is any Scheduler, "RunLoop is a dynamic Scheduler")
check((DispatchQueue.SchedulerTimeType.Stride.seconds(1) as Any) is any SchedulerTimeIntervalConvertible,
      "DispatchQueue.SchedulerTimeType.Stride is SchedulerTimeIntervalConvertible")

// Generic code over the scheduler: the Scheduler witness table comes from the conformance record.
func deliver<S: Scheduler>(on scheduler: S, _ store: inout Set<AnyCancellable>, _ sink: @escaping (Int) -> Void) {
    Just(7).receive(on: scheduler).sink(receiveValue: sink).store(in: &store)
}

// Just on a DispatchQueue, off the main thread.
let queue = DispatchQueue(label: "combine-schedulers-test")
let queueKey = DispatchSpecificKey<Bool>()
queue.setSpecific(key: queueKey, value: true)
var queueValue: Int?
var queueIsCurrent = false
let queueDone = DispatchSemaphore(value: 0)
deliver(on: queue, &cancellables) { value in
    queueValue = value
    queueIsCurrent = DispatchQueue.getSpecific(key: queueKey) == true
    queueDone.signal()
}
check(queueDone.wait(timeout: .now() + 5) == .success, "Just.receive(on: DispatchQueue) delivers")
check(queueValue == 7 && queueIsCurrent, "the DispatchQueue value arrives on the queue")

// Just on the main RunLoop, which runs when the main thread spins.
var runLoopValue: Int?
deliver(on: RunLoop.main, &cancellables) { runLoopValue = $0 }
spin { runLoopValue != nil }
check(runLoopValue == 7, "Just.receive(on: RunLoop) delivers")

// PassthroughSubject through receive(on:), in order, completion last.
let subject = PassthroughSubject<Int, Never>()
var received: [Int] = []
var finished = false
subject.receive(on: DispatchQueue.main).sink(receiveCompletion: { _ in finished = true },
                                             receiveValue: { received.append($0) }).store(in: &cancellables)
for i in 1...5 { subject.send(i) }
subject.send(completion: .finished)
spin { finished }
check(received == [1, 2, 3, 4, 5] && finished, "PassthroughSubject keeps its order through DispatchQueue.main (\(received))")

// Operators that take a scheduler: delay, debounce, throttle, subscribe(on:), timeout.
var delayed: Int?
let delayStart = Date()
Just(1).delay(for: .milliseconds(100), scheduler: DispatchQueue.main).sink { delayed = $0 }.store(in: &cancellables)
spin { delayed != nil }
check(delayed == 1 && Date().timeIntervalSince(delayStart) >= 0.09, "delay(for:scheduler:) waits")

let debounced = PassthroughSubject<Int, Never>()
var debouncedValues: [Int] = []
debounced.debounce(for: .milliseconds(50), scheduler: DispatchQueue.main).sink { debouncedValues.append($0) }
    .store(in: &cancellables)
debounced.send(1); debounced.send(2); debounced.send(3)
spin { !debouncedValues.isEmpty }
check(debouncedValues == [3], "debounce keeps the last value (\(debouncedValues))")

let throttled = PassthroughSubject<Int, Never>()
var throttledValues: [Int] = []
throttled.throttle(for: .milliseconds(50), scheduler: RunLoop.main, latest: true).sink { throttledValues.append($0) }
    .store(in: &cancellables)
// The first value is scheduled on the run loop, so it is delivered when the loop runs; values that arrive within the
// interval after that are held and the latest one is delivered when the interval ends.
throttled.send(1)
spin { throttledValues.count >= 1 }
throttled.send(2); throttled.send(3)
spin { throttledValues.count >= 2 }
check(throttledValues == [1, 3], "throttle(latest: true) on a RunLoop (\(throttledValues))")

var subscribedOnQueue = false
let subscribeDone = DispatchSemaphore(value: 0)
Deferred { () -> Just<Int> in
    subscribedOnQueue = DispatchQueue.getSpecific(key: queueKey) == true
    return Just(1)
}.subscribe(on: queue).sink { _ in subscribeDone.signal() }.store(in: &cancellables)
check(subscribeDone.wait(timeout: .now() + 5) == .success, "subscribe(on:) subscribes")
check(subscribedOnQueue, "subscribe(on:) subscribes on the queue")

var timedOut = false
Empty<Int, Never>(completeImmediately: false).setFailureType(to: URLError.self)
    .timeout(.milliseconds(50), scheduler: DispatchQueue.main, customError: { URLError(.timedOut) })
    .sink(receiveCompletion: { if case .failure = $0 { timedOut = true } }, receiveValue: { _ in })
    .store(in: &cancellables)
spin { timedOut }
check(timedOut, "timeout(_:scheduler:customError:) fails")

// Timer.publish ticks on the run loop.
var ticks = 0
Timer.publish(every: 0.05, on: .main, in: .default).autoconnect().sink { _ in ticks += 1 }.store(in: &cancellables)
spin { ticks >= 3 }
check(ticks >= 3, "Timer.publish ticks (\(ticks))")
cancellables.removeAll()

// Scheduler arithmetic of both schedulers.
let dispatchStride = DispatchQueue.SchedulerTimeType.Stride.milliseconds(250)
check(dispatchStride + .milliseconds(250) == .milliseconds(500), "DispatchQueue strides add")
check(RunLoop.SchedulerTimeType.Stride.seconds(1.5).timeInterval == 1.5, "RunLoop stride keeps its seconds")

// Result.Publisher and Optional.Publisher are nested in the standard library types, as in Apple's Combine; their
// mangled names are what applications bind. A disambiguation namespace in between (OCombine) would change them.
let resultName = _mangledTypeName(Result<Int, Error>.Publisher.self) ?? ""
let optionalName = _mangledTypeName(Optional<Int>.Publisher.self) ?? ""
check(resultName.contains("O7CombineE9PublisherV"), "Result.Publisher is nested in Result (\(resultName))")
check(optionalName.contains("Sq7CombineE9PublisherV") || optionalName.contains("O7CombineE9PublisherV"),
      "Optional.Publisher is nested in Optional (\(optionalName))")
var justResults: [Int] = []
Just(1).tryMap { $0 + 1 }.sink(receiveCompletion: { _ in }, receiveValue: { justResults.append($0) }).store(in: &cancellables)
Just(1).compactMap { $0 + 2 }.sink { justResults.append($0) }.store(in: &cancellables)
Just(1).setFailureType(to: URLError.self).sink(receiveCompletion: { _ in }, receiveValue: { justResults.append($0 + 3) })
    .store(in: &cancellables)
Result<Int, Never>.success(5).publisher.sink { justResults.append($0) }.store(in: &cancellables)
Optional(6).publisher.sink { justResults.append($0) }.store(in: &cancellables)
check(justResults == [2, 3, 4, 5, 6], "Just operators and Result/Optional publishers deliver (\(justResults))")

// Dispatch members of the macOS 14 SDK that other images bind.
var waited = 0
var waitedOnQueue = false
queue.asyncAndWait { waited += 1; waitedOnQueue = DispatchQueue.getSpecific(key: queueKey) == true }
let waitedValue: Int = queue.asyncAndWait(flags: .barrier) { waited + 1 }
check(waited == 1 && waitedValue == 2, "asyncAndWait runs the work and returns its value")
check(waitedOnQueue, "asyncAndWait work observes the queue (its specific value is visible)")

if #available(macOS 14.0, *) {
    // asyncUnsafe forwards the group and the flags: a barrier on a concurrent queue runs alone and in order.
    let concurrent = DispatchQueue(label: "combine-schedulers-concurrent", attributes: .concurrent)
    let group = DispatchGroup()
    let lock = NSLock()
    var order: [Int] = []
    concurrent.asyncUnsafe(group: group) { usleep(50_000); lock.lock(); order.append(1); lock.unlock() }
    concurrent.asyncUnsafe(group: group, flags: .barrier) { lock.lock(); order.append(2); lock.unlock() }
    concurrent.asyncUnsafe(group: group) { lock.lock(); order.append(3); lock.unlock() }
    check(group.wait(timeout: .now() + 5) == .success, "asyncUnsafe forwards the group")
    check(order == [1, 2, 3], "asyncUnsafe forwards the barrier flag (\(order))")

    let afterDone = DispatchSemaphore(value: 0)
    let afterStart = DispatchTime.now()
    var afterElapsed: UInt64 = 0
    queue.asyncAfterUnsafe(deadline: .now() + .milliseconds(100)) {
        afterElapsed = DispatchTime.now().uptimeNanoseconds &- afterStart.uptimeNanoseconds
        afterDone.signal()
    }
    check(afterDone.wait(timeout: .now() + 5) == .success && afterElapsed >= 90_000_000,
          "asyncAfterUnsafe(deadline:) waits (\(afterElapsed) ns)")
    queue.asyncAfterUnsafe(wallDeadline: .now() + .milliseconds(20)) { afterDone.signal() }
    check(afterDone.wait(timeout: .now() + 5) == .success, "asyncAfterUnsafe(wallDeadline:) runs")

    // OS_dispatch_queue_concurrent: initially inactive until activated, and its blocks overlap.
    let inactive = OS_dispatch_queue_concurrent(label: "combine-schedulers-inactive", attributes: OS_dispatch_queue_concurrent.Attributes.initiallyInactive)
    let inactiveRan = DispatchSemaphore(value: 0)
    inactive.async { inactiveRan.signal() }
    check(inactiveRan.wait(timeout: .now() + 0.1) == .timedOut, "an initially inactive concurrent queue does not run")
    inactive.activate()
    check(inactiveRan.wait(timeout: .now() + 5) == .success, "the concurrent queue runs after activate")
    let overlap = OS_dispatch_queue_concurrent(label: "combine-schedulers-overlap", attributes: OS_dispatch_queue_concurrent.Attributes([]))
    let a = DispatchSemaphore(value: 0), b = DispatchSemaphore(value: 0)
    var overlapped = false
    overlap.async { a.signal(); overlapped = b.wait(timeout: .now() + 5) == .success }
    overlap.async { b.signal(); _ = a.wait(timeout: .now() + 5) }
    overlap.sync(flags: DispatchWorkItemFlags.barrier) {}
    check(overlapped, "two blocks on a concurrent queue run at once")

    // OS_dispatch_workloop: created inactive, configured, then activated; runs its work serially.
    let workloop = OS_dispatch_workloop(label: "combine-schedulers-workloop")
    let neverLoop = OS_dispatch_workloop(label: "combine-schedulers-workloop-never", autoreleaseFrequency: .never)
    var workloopOrder: [Int] = []
    let workloopDone = DispatchSemaphore(value: 0)
    workloop.async { workloopOrder.append(1) }
    workloop.async { workloopOrder.append(2); workloopDone.signal() }
    neverLoop.async { workloopDone.signal() }
    check(workloopDone.wait(timeout: .now() + 5) == .success && workloopDone.wait(timeout: .now() + 5) == .success,
          "a workloop runs its work after creation")
    check(workloopOrder == [1, 2], "a workloop runs its work in order (\(workloopOrder))")
}

// DispatchQueue as a task executor: a task with this executor preference runs on the queue.
if #available(macOS 15.4, *) {
    let taskDone = DispatchSemaphore(value: 0)
    var taskOnQueue = false
    Task(executorPreference: queue) {
        taskOnQueue = DispatchQueue.getSpecific(key: queueKey) == true
        taskDone.signal()
    }
    check(taskDone.wait(timeout: .now() + 5) == .success, "a Task with the queue as executor preference runs")
    check(taskOnQueue, "the task runs on the queue (enqueue)")
}
if #available(macOS 15.0, *) {
    check(DispatchSource.MemoryPressureEvent.procLimitCritical.rawValue == 0x20, "procLimitCritical value")
    // MemoryPressureEvent.description as observed on macOS 26.7.3: a lone .normal/.warning/.critical prints its name, anything else its raw value.
    check(DispatchSource.MemoryPressureEvent.normal.description == "normal", "description of .normal")
    check(DispatchSource.MemoryPressureEvent.warning.description == "warning", "description of .warning")
    check(DispatchSource.MemoryPressureEvent.critical.description == "critical", "description of .critical")
    check(DispatchSource.MemoryPressureEvent.all.description == "7", "description of .all is the raw value")
    check(DispatchSource.MemoryPressureEvent([.normal, .warning]).description == "3", "description of a combination is the raw value")
    check(DispatchSource.MemoryPressureEvent([]).description == "0", "description of the empty set is the raw value")
}

print(failures == 0 ? "PASS" : "FAILURES: \(failures)")
exit(failures == 0 ? 0 : 1)
