// CLLocationUpdate and CLServiceSession. Build on macOS against Apple's SDK, for Mac Catalyst because macOS programs
// may not use CLServiceSession, then run the binary in Darling, so that it binds the overlay's ABI:
//   swiftc -swift-version 5 -target x86_64-apple-ios26.0-macabi -parse-as-library corelocation_updates.swift
// With the argument "fake" it answers for CLLocationManager itself, which needs Darling's overlay.
import CoreLocation
import Foundation
import ObjectiveC

nonisolated(unsafe) var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func wait(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }

/// Collects what a sequence delivers.
final class Collector<Element>: @unchecked Sendable {
    private let lock = NSLock()
    private var found: [Element] = [], isOver = false
    private var task: Task<Void, Never>?
    var all: [Element] { lock.lock(); defer { lock.unlock() }; return found }
    var ended: Bool { lock.lock(); defer { lock.unlock() }; return isOver }
    private func add(_ element: Element?) {
        lock.lock(); defer { lock.unlock() }
        if let element { found.append(element) } else { isOver = true }
    }
    init<S: AsyncSequence & Sendable>(_ sequence: S) where S.Element == Element {
        task = Task {
            do { for try await element in sequence { self.add(element) } } catch { check(false, "the sequence threw") }
            self.add(nil)
        }
    }
    func waitFor(_ count: Int) async -> Bool {
        for _ in 0..<50 where all.count < count { await wait(0.1) }
        return all.count == count
    }
    func cancel() { task?.cancel() }
}

/// Stands in for the location service: all state is used on the main thread.
enum Fake {
    nonisolated(unsafe) static var enabled = true
    nonisolated(unsafe) static var status = CLAuthorizationStatus.notDetermined
    nonisolated(unsafe) static var updating: [CLLocationManager] = []
    nonisolated(unsafe) static var managers: [CLLocationManager] = []
    nonisolated(unsafe) static var requests = 0

    static func replace(_ name: String, onClass: Bool = false, _ block: Any) {
        let owner: AnyClass = onClass ? object_getClass(CLLocationManager.self)! : CLLocationManager.self
        guard let method = class_getInstanceMethod(owner, NSSelectorFromString(name)) else { return check(false, "method " + name) }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    static func install() {
        replace("locationServicesEnabled", onClass: true, { _ in ObjCBool(enabled) } as @convention(block) (AnyObject) -> ObjCBool)
        replace("authorizationStatus", { _ in status.rawValue } as @convention(block) (AnyObject) -> Int32)
        replace("accuracyAuthorization", { _ in 0 } as @convention(block) (AnyObject) -> Int)
        replace("requestWhenInUseAuthorization", { managers.append($0); requests += 1 } as @convention(block) (CLLocationManager) -> Void)
        replace("startUpdatingLocation", { updating.append($0) } as @convention(block) (CLLocationManager) -> Void)
        replace("stopUpdatingLocation", { m in updating.removeAll { $0 === m } } as @convention(block) (CLLocationManager) -> Void)
    }

    @MainActor static func change(_ new: CLAuthorizationStatus, enabled: Bool = true) {
        status = new; self.enabled = enabled
        for manager in Set(managers) { manager.delegate?.locationManagerDidChangeAuthorization?(manager) }
    }
}

@MainActor func testFake() async {
    Fake.install()
    let updates = Collector(CLLocationUpdate.liveUpdates())
    check(await updates.waitFor(1), "one update at once")
    check(updates.all.first.map { $0.authorizationRequestInProgress && !$0.authorizationDenied && $0.location == nil } == true, "it says that permission is being asked")
    check(Fake.requests == 1 && Fake.updating.count == 1, "permission and locations are requested")
    Fake.change(.authorizedWhenInUse)
    check(await updates.waitFor(2), "an update when permission is given")
    check(updates.all.last.map { !$0.authorizationRequestInProgress && !$0.authorizationDenied } == true, "nothing is missing")
    if let manager = Fake.updating.first {
        manager.delegate?.locationManager?(manager, didUpdateLocations: [CLLocation(latitude: 1, longitude: 2), CLLocation(latitude: 3, longitude: 4)])
        check(await updates.waitFor(4), "one update for each location")
        check(updates.all.suffix(2).map { $0.location?.coordinate.latitude } == [1, 3], "the locations in order")
        manager.delegate?.locationManager?(manager, didFailWithError: NSError(domain: kCLErrorDomain, code: 0))
        check(await updates.waitFor(5), "an update when the location is unknown")
        check(updates.all.last.map { $0.locationUnavailable && $0.location == nil } == true, "it says so")
    }
    Fake.change(.denied)
    check(await updates.waitFor(6), "an update when permission is taken away")
    check(updates.all.last.map { $0.authorizationDenied && !$0.authorizationDeniedGlobally } == true, "denied for this application only")
    Fake.change(.restricted, enabled: false)
    check(await updates.waitFor(7) && updates.all.last?.authorizationDeniedGlobally == true, "location services switched off")
    updates.cancel(); await wait(0.5)
    check(updates.ended && Fake.updating.isEmpty, "cancelling stops the location service")

    do { for try await _ in CLLocationUpdate.liveUpdates() { check(Fake.updating.count == 1, "a loop starts the service"); break } } catch {}
    await wait(0.5); check(Fake.updating.isEmpty, "leaving the loop stops it")

    Fake.requests = 0; Fake.managers = []
    let idle = CLServiceSession(authorization: .none); await wait(0.3)
    check(Fake.requests == 0, "a session without a requirement asks nothing")
    let session = CLServiceSession(authorization: .whenInUse); await wait(0.3)
    check(Fake.requests == 1, "a session asks for its permission")
    session.invalidate(); idle.invalidate(); await wait(0.3)
    check(Fake.managers.allSatisfy { $0.delegate == nil }, "an invalidated session lets go of the service")
}

@main struct Main {
    static func main() async {
        setvbuf(stdout, nil, _IOLBF, 0)
        if CommandLine.arguments.contains("fake") {
            await testFake()
        } else {
            let manager = CLLocationManager(), enabled = CLLocationManager.locationServicesEnabled(), status = manager.authorizationStatus
            let updates = Collector(CLLocationUpdate.liveUpdates())
            _ = await updates.waitFor(1); let first = updates.all.first
            check(first != nil, "an update at once")
            if !enabled { check(first?.authorizationDenied == true && first?.authorizationDeniedGlobally == true, "services off: denied globally") }
            if enabled && status == .notDetermined { check(first?.authorizationRequestInProgress == true && first?.authorizationDenied == false, "undecided: being asked") }
            check(first?.location == nil && first?.stationary == false, "no location yet")
            await wait(1); check(!updates.ended, "the sequence stays open")
            updates.cancel(); await wait(0.5); check(updates.ended, "cancelling ends it")
            let session = CLServiceSession(authorization: .none), diagnostics = Collector(session.diagnostics)
            await wait(1); session.invalidate(); await wait(0.5)
            check(diagnostics.all.isEmpty && !diagnostics.ended, "diagnostics are silent and stay open")
            diagnostics.cancel(); await wait(0.5); check(diagnostics.ended, "cancelling ends them")
        }
        print(failures == 0 ? "PASS: corelocation_updates" : "FAIL: corelocation_updates, \(failures) checks")
        exit(failures == 0 ? 0 : 1)
    }
}
