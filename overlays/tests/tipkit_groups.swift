// SPDX-License-Identifier: GPL-3.0-or-later

// Tip groups, the functions for testing, donation time ranges and group containers of TipKit. Needs no window server.
// configure() works once per process, so the program runs itself again for each case. It works on macOS and Mac Catalyst.
import Foundation
import SwiftUI
import TipKit

struct A: Tip { var title: Text { Text("a") } }
struct B: Tip { var title: Text { Text("b") } }
struct C: Tip { var title: Text { Text("c") } }
struct Waiting: Tip {
    static let event = Tips.Event(id: "waiting")
    var title: Text { Text("waiting") }
    var rules: [Rule] {
        Tips.Rule(Self.event) {
            PredicateExpressions.build_Comparison(
                lhs: PredicateExpressions.build_KeyPath(
                    root: PredicateExpressions.build_KeyPath(root: PredicateExpressions.build_Arg($0), keyPath: \.donations),
                    keyPath: \.count),
                rhs: PredicateExpressions.build_Arg(0), op: .greaterThan)
        }
    }
}
struct Recent: Tip {
    let range: Tips.DonationTimeRange
    let id: String
    var title: Text { Text("recent") }
    var rules: [Rule] {
        Tips.Rule(Waiting.event) {
            PredicateExpressions.build_Comparison(
                lhs: PredicateExpressions.build_KeyPath(
                    root: PredicateExpressions.build_donatedWithin(
                        PredicateExpressions.build_KeyPath(root: PredicateExpressions.build_Arg($0), keyPath: \.donations),
                        range),
                    keyPath: \.count),
                rhs: PredicateExpressions.build_Arg(1), op: .greaterThanOrEqual)
        }
    }
}

nonisolated(unsafe) var failures = 0
nonisolated(unsafe) var checks = 0

func report(_ ok: Bool, _ name: String, _ got: String) {
    checks += 1
    if !ok { failures += 1 }
    print(ok ? "ok: \(name)" : "FAILED: \(name): \(got)")
    fflush(stdout)
}

/// macOS works out the status of a tip in the background.
@MainActor func expect(_ value: @autoclosure () -> String, _ expected: String, _ name: String) async {
    for _ in 0..<120 where value() != expected { try? await Task.sleep(nanoseconds: 50_000_000) }
    // Long enough for a wrong late change to show.
    try? await Task.sleep(nanoseconds: 300_000_000)
    let got = value()
    report(got == expected, name, "\(got), not \(expected)")
}

func status(_ tip: any Tip) -> String {
    switch tip.status {
    case .pending: return "pending"
    case .available: return "available"
    case .invalidated: return "invalidated"
    @unknown default: return "unknown"
    }
}

@MainActor func id(_ group: TipGroup) -> String { group.currentTip?.id ?? "none" }

func configure(_ directory: URL) {
    do { try Tips.configure([.datastoreLocation(.url(directory))]) } catch { report(false, "configure", "\(error)") }
}

@MainActor final class Seen { var ids: [String] = [] }

@MainActor func groups(_ directory: URL) async {
    let first = TipGroup(.firstAvailable) { Waiting(); A(); B() }
    let ordered = TipGroup(.ordered) { A(); Waiting(); B() }
    let byDefault = TipGroup { Waiting(); B() }
    let no = directory.path.isEmpty
    let optional = TipGroup(.ordered) { if no { A() }; C() }
    let list: [any Tip] = [B(), A()]
    let array = TipGroup(.ordered) { list }
    let empty = TipGroup {}
    // Both tips become available together. Many groups, because a wrong order of the updates shows only by chance.
    let pairs = (0..<20).map { _ in TipGroup { A(); B() } }
    report(id(first) == "none" && id(ordered) == "none", "no current tip before configure", id(first))
    let seen = Seen(), late = Seen()
    let task = Task { @MainActor in for await tip in first.currentTipUpdates { seen.ids.append(tip.id) } }
    // The groups wait for updates before the datastore is configured.
    try? await Task.sleep(nanoseconds: 300_000_000)
    configure(directory)
    await expect(id(first), "A", "firstAvailable skips a pending tip")
    await expect("\(pairs.filter { id($0) == "A" }.count)", "20", "the first of two tips that become available together")
    let created = TipGroup { B() }
    report(id(created) == "none", "no current tip at once in a configured datastore", id(created))
    // Only the current tip belongs to the main actor.
    let read: Bool = await Task.detached {
        let group = TipGroup { B() }
        for await tip in group.currentTipUpdates { return tip.id == B().id }
        return false
    }.value
    report(read, "a group that is made and read outside the main actor", "\(read)")
    await expect(id(created), "B", "a group in a configured datastore")
    await expect(id(ordered), "A", "ordered starts with the first tip")
    await expect(id(byDefault), "B", "firstAvailable is the default")
    await expect(id(optional), "C", "a group with an if")
    await expect(id(array), "B", "a group of an array")
    await expect(id(empty), "none", "an empty group")
    let lateTask = Task { @MainActor in for await tip in byDefault.currentTipUpdates { late.ids.append(tip.id) } }
    A().invalidate(reason: .tipClosed)
    await expect(id(first), "B", "firstAvailable goes on after an invalidation")
    await expect(id(ordered), "none", "ordered waits for a pending tip")
    await Waiting.event.donate()
    await expect(id(ordered), "Waiting", "ordered shows the tip once it is available")
    await expect(id(first), "B", "firstAvailable keeps an available tip")
    Waiting().invalidate(reason: .actionPerformed)
    await expect(id(ordered), "B", "ordered goes on after an invalidation")
    B().invalidate(reason: .tipClosed)
    await expect(id(ordered), "none", "no tip is left")
    await expect(seen.ids.joined(separator: " "), "A B", "currentTipUpdates")
    await expect(late.ids.first ?? "none", "B", "currentTipUpdates starts with the current tip")
    task.cancel()
    lateTask.cancel()
}

let cases: [(name: String, prepare: () -> Void, A: String, B: String, waiting: String, dismissedA: String)] = [
    ("hideAll", { Tips.hideAllTipsForTesting() }, "pending", "pending", "pending", "pending"),
    ("showAll", { Tips.showAllTipsForTesting() }, "available", "available", "available", "pending"),
    ("hide", { Tips.hideTipsForTesting([A.self]) }, "pending", "available", "pending", "pending"),
    ("show", { Tips.showTipsForTesting([Waiting.self]) }, "available", "available", "available", "invalidated"),
    ("showDismissed", { Tips.showTipsForTesting([A.self]) }, "available", "available", "pending", "pending"),
    ("hideThenShow", { Tips.hideTipsForTesting([A.self]); Tips.showTipsForTesting([A.self]) },
     "available", "available", "pending", "pending"),
    ("showThenHide", { Tips.showTipsForTesting([A.self]); Tips.hideTipsForTesting([A.self]) },
     "available", "available", "pending", "pending"),
    ("showAllHide", { Tips.showAllTipsForTesting(); Tips.hideTipsForTesting([A.self]) },
     "pending", "available", "available", "pending"),
    ("hideAllShow", { Tips.hideAllTipsForTesting(); Tips.showTipsForTesting([A.self]) },
     "available", "pending", "pending", "pending"),
    ("hideShowAll", { Tips.hideTipsForTesting([A.self]); Tips.showAllTipsForTesting() },
     "pending", "available", "available", "pending"),
    ("showHideAll", { Tips.showTipsForTesting([A.self]); Tips.hideAllTipsForTesting() },
     "available", "pending", "pending", "pending"),
    ("hideAllShowAll", { Tips.hideAllTipsForTesting(); Tips.showAllTipsForTesting() },
     "available", "available", "available", "pending"),
    ("showAllHideAll", { Tips.showAllTipsForTesting(); Tips.hideAllTipsForTesting() },
     "available", "available", "available", "pending"),
]

@MainActor func testing(_ name: String, _ directory: URL) async {
    let item = cases.first { $0.name == name }!
    item.prepare()
    report(status(A()) == "pending", "\(name): pending before configure", status(A()))
    configure(directory)
    await expect(status(A()), item.A, "\(name): the tip")
    await expect(status(B()), item.B, "\(name): another tip")
    await expect(status(Waiting()), item.waiting, "\(name): a tip that is not eligible")
    A().invalidate(reason: .tipClosed)
    await expect(status(A()), item.dismissedA, "\(name): the tip after it is dismissed")
    if item.A == "available", item.dismissedA == "pending" {
        // It comes back after about 3 seconds.
        await expect(status(A()), "available", "\(name): the tip some time after it was dismissed")
    }
}

/// The tip A was dismissed by an earlier process.
@MainActor func relaunched(_ name: String, _ directory: URL) async {
    switch name {
    case "relaunchShow": Tips.showTipsForTesting([A.self])
    case "relaunchShowAll": Tips.showAllTipsForTesting()
    case "relaunchHide": Tips.hideTipsForTesting([A.self])
    default: break
    }
    configure(directory)
    let expected = ["relaunchShow": "available", "relaunchShowAll": "available", "relaunchHide": "pending"]
    await expect(status(A()), expected[name] ?? "invalidated", "\(name): a tip that was dismissed before")
    await expect(status(B()), "available", "\(name): another tip")
}

@MainActor func ranges(_ directory: URL) async {
    configure(directory)
    let ranges: [(String, Tips.DonationTimeRange, Int)] = [
        ("minute", .minute, 1), ("hour", .hour, 1), ("day", .day, 1), ("week", .week, 1), ("minutes(1)", .minutes(1), 1),
        ("hours(2)", .hours(2), 1), ("days(3)", .days(3), 1), ("weeks(2)", .weeks(2), 1), ("minutes(0)", .minutes(0), 0),
        ("days(0)", .days(0), 0), ("weeks(0)", .weeks(0), 0), ("minutes(-1)", .minutes(-1), 0)]
    await expect(status(Recent(range: .week, id: "none")), "pending", "a range without a donation")
    await Waiting.event.donate()
    for (name, range, count) in ranges {
        let got = Waiting.event.donations.donatedWithin(range).count
        report(got == count, "donatedWithin \(name)", "\(got)")
        await expect(status(Recent(range: range, id: name)), count == 1 ? "available" : "pending", "a rule with \(name)")
    }
    report(Tips.DonationTimeRange.minute == .minutes(1) && Tips.DonationTimeRange.minute != .hour, "equal ranges", "")
    let copy = (try? JSONEncoder().encode([Tips.DonationTimeRange.hours(5)]))
        .flatMap { try? JSONDecoder().decode([Tips.DonationTimeRange].self, from: $0) }
    report(copy == [.hours(5)], "a coded range", "\(String(describing: copy))")

    do {
        _ = try Tips.ConfigurationOption.DatastoreLocation.groupContainer(identifier: "")
        report(false, "an empty group", "no error")
    } catch {
        report(true, "an empty group", "")
    }
    let group = try? Tips.ConfigurationOption.DatastoreLocation.groupContainer(identifier: "group.org.darlinghq.tipkit")
    report(group != nil, "a group container", "an error")
    // Type checks and links only: nothing displays these.
    _ = TipView(A(), arrowEdge: .top).tipBackground(.red).tipCornerRadius(3).tipImageSize(.zero).tipImageStyle(.red)
        .tipViewStyle(.miniTip)
    _ = TipView(nil, isPresented: .constant(true)) { _ in }

    nonisolated(unsafe) var ran = 0
    let action = Tips.Action(id: "id", perform: { ran += 1 }) { Text("label") }
    action.handler()
    report(action.id == "id" && ran == 1, "an action", "\(ran)")
}

/// Runs the cases in processes of their own, four at a time, and returns the ones that failed.
func run(_ names: [String], in root: URL) throws -> [String] {
    let program = CommandLine.arguments[0]
    let variables: [String] = ProcessInfo.processInfo.environment.map { "\($0.key)=\($0.value)" }
    var environment: [UnsafeMutablePointer<CChar>?] = variables.map { strdup($0) } + [nil]
    var waiting = names, running: [pid_t: String] = [:], failed: [String] = []
    while !waiting.isEmpty || !running.isEmpty {
        while running.count < 4, !waiting.isEmpty {
            let name = waiting.removeFirst()
            let directory = root.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let strings: [String] = [program, name, directory.path]
            var argv: [UnsafeMutablePointer<CChar>?] = strings.map { strdup($0) } + [nil]
            var pid: pid_t = 0
            if posix_spawn(&pid, program, nil, nil, &argv, &environment) == 0 { running[pid] = name } else { failed.append(name) }
        }
        var result: Int32 = 0
        let pid = wait(&result)
        if pid < 0 { return failed + running.values }
        if let name = running.removeValue(forKey: pid), result != 0 { failed.append(name) }
    }
    return failed
}

@main struct Main {
    @MainActor static func main() async throws {
        let arguments = CommandLine.arguments
        if arguments.count > 2 {
            let directory = URL(fileURLWithPath: arguments[2], isDirectory: true)
            switch arguments[1] {
            case "groups": await groups(directory)
            case "ranges": await ranges(directory)
            case let name where name.hasPrefix("relaunch"): await relaunched(name, directory)
            case let name: await testing(name, directory)
            }
            print("\(arguments[1]): \(checks) checks, \(failures) failed")
            exit(failures == 0 ? 0 : 1)
        }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tipkit-groups-\(UUID().uuidString)")
        var failed: [String] = []
        let first = ["groups", "ranges"] + cases.map { $0.name }
        failed += try run(first, in: root)
        // The case "show" dismissed the tip A. Each of these cases starts with a copy of its datastore.
        let relaunches = ["relaunchShow", "relaunchShowAll", "relaunchHide", "relaunchPlain"]
        for name in relaunches {
            try FileManager.default.copyItem(at: root.appendingPathComponent("show"), to: root.appendingPathComponent(name))
        }
        failed += try run(relaunches, in: root)
        try? FileManager.default.removeItem(at: root)
        print(failed.isEmpty ? "PASS: \(first.count + relaunches.count) cases" : "FAIL: \(failed.joined(separator: " "))")
        exit(failed.isEmpty ? 0 : 1)
    }
}
