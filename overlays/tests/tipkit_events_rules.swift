// Tips.Event donations, event rules, options and the datastore controls of the TipKit overlay. Needs no window server.
// configure() works once per process, so the program execs itself for each later phase on the same temporary directory.
// Not covered: the generation retry and register-before-evaluate order (they need a race), the on-screen condition of the
// display limit, display counting and the popover itself (they need a display).
import Darwin
import Foundation
import SwiftUI
import TipKit

struct Payload: Codable, Sendable {
    let name: String
    let number: Int
}

struct LongTip: Tip {
    var title: Text { Text("long") }
    var options: [any Option] { Tips.MaxDisplayDuration(300) }
}

struct ShortTip: Tip {
    var title: Text { Text("short") }
    var options: [any Option] { Tips.MaxDisplayDuration(300) }
}

struct Changed: Codable, Sendable {
    let flag: Bool
}

let opened = Tips.Event(id: "opened")
let early = Tips.Event(id: "early")
let many = Tips.Event(id: "many")
let capped = Tips.Event<Payload>(id: "capped")
let merged = Tips.Event<Payload>(id: "merged")

func countRule(_ comparison: PredicateExpressions.ComparisonOperator, _ value: Int) -> Tips.Rule {
    Tips.Rule(opened) {
        PredicateExpressions.build_Comparison(
            lhs: PredicateExpressions.build_KeyPath(
                root: PredicateExpressions.build_KeyPath(root: $0, keyPath: \.donations), keyPath: \.count),
            rhs: PredicateExpressions.build_Arg(value), op: comparison)
    }
}

struct RuleTip: Tip {
    var title: Text { Text("rule") }
    var rules: [Rule] { countRule(.greaterThanOrEqual, 3) }
}

struct EqualTip: Tip {
    var title: Text { Text("equal") }
    var rules: [Rule] {
        Tips.Rule(opened) {
            PredicateExpressions.build_Equal(
                lhs: PredicateExpressions.build_KeyPath(
                    root: PredicateExpressions.build_KeyPath(root: $0, keyPath: \.donations), keyPath: \.count),
                rhs: PredicateExpressions.build_Arg(3))
        }
        Tips.Rule(opened) {
            PredicateExpressions.build_NotEqual(
                lhs: PredicateExpressions.build_KeyPath(
                    root: PredicateExpressions.build_KeyPath(root: $0, keyPath: \.donations), keyPath: \.count),
                rhs: PredicateExpressions.build_Arg(0))
        }
    }
}

struct NeverTip: Tip {
    var title: Text { Text("never") }
    var rules: [Rule] { countRule(.greaterThan, 100) }
}

struct LegacyTip: Tip { var title: Text { Text("legacy") } }
struct NoOptionTip: Tip {
    var title: Text { Text("none") }
    var options: [any Option] {}
}
struct OneOptionTip: Tip {
    var title: Text { Text("one") }
    var options: [any Option] { MaxDisplayCount(1) }
}
struct TwoOptionTip: Tip {
    var title: Text { Text("two") }
    var options: [any Option] {
        MaxDisplayCount(2)
        Tips.MaxDisplayCount(3)
    }
}

func check(_ condition: Bool, _ name: String) {
    if condition { return }
    print("FAIL: \(name)")
    exit(1)
}

func bounded<T>(_ name: String, _ operation: () async -> T) async -> T {
    let watchdog = DispatchWorkItem {
        print("FAIL: \(name) timed out")
        exit(1)
    }
    DispatchQueue.global().asyncAfter(deadline: .now() + 30, execute: watchdog)
    defer { watchdog.cancel() }
    return await operation()
}

func next(_ iterator: inout AsyncStream<Tips.Status>.Iterator, _ expected: Tips.Status, _ name: String) async {
    let status = await bounded(name) { await iterator.next() }
    check(status == expected, "\(name): got \(String(describing: status))")
}

func run(_ phase: String, _ directory: URL) -> Never {
    let strings: [String] = [CommandLine.arguments[0], phase, directory.path, root.path]
    let arguments: [UnsafeMutablePointer<CChar>?] = strings.map { strdup($0) } + [nil]
    fflush(stdout)
    execv(arguments[0]!, arguments)
    print("FAIL: exec \(phase)")
    exit(1)
}

/// Runs a phase in another process and waits for it.
func runBeside(_ phase: String, _ directory: URL) { finish(phase, start(phase, directory)) }

func start(_ phase: String, _ directory: URL) -> pid_t {
    let strings: [String] = [CommandLine.arguments[0], phase, directory.path, root.path]
    var arguments: [UnsafeMutablePointer<CChar>?] = strings.map { strdup($0) } + [nil]
    let variables: [String] = ProcessInfo.processInfo.environment.map { "\($0.key)=\($0.value)" }
    var environment: [UnsafeMutablePointer<CChar>?] = variables.map { strdup($0) } + [nil]
    var pid: pid_t = 0
    check(posix_spawn(&pid, arguments[0]!, nil, nil, &arguments, &environment) == 0, "spawn \(phase)")
    return pid
}

func finish(_ phase: String, _ pid: pid_t) {
    var status: Int32 = -1
    check(waitpid(pid, &status, 0) == pid && status == 0, "exit of \(phase)")
}

func configure(_ directory: URL) {
    do { try Tips.configure([.datastoreLocation(.url(directory))]) } catch { check(false, "configure: \(error)") }
}

func write(_ json: String, _ name: String, in directory: URL) {
    let store = directory.appendingPathComponent(".tipkit", isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: store.appendingPathComponent(name))
    } catch {
        check(false, "write \(name): \(error)")
    }
}

let arguments = CommandLine.arguments
if arguments.count == 1 { print("TIPKIT_EVENTS_MARKER_7d21c4") }
alarm(180)
let phase = arguments.count == 4 ? arguments[1] : "first"
let root = arguments.count == 4
    ? URL(fileURLWithPath: arguments[3], isDirectory: true)
    : FileManager.default.temporaryDirectory.appendingPathComponent("tipkit-test-\(UUID().uuidString)",
                                                                    isDirectory: true)
let directory = arguments.count == 4 ? URL(fileURLWithPath: arguments[2], isDirectory: true) : root

switch phase {
case "first":
    write(#"{"LegacyTip":{"tipClosed":{}}}"#, "tip-status.json", in: directory)

    check(RuleTip().status == .pending, "status before configure")
    await bounded("donate before configure") {
        await early.donate()
        for number in 0..<1005 { await capped.donate(Payload(name: "n", number: number)) }
    }
    check(early.donations.count == 1, "donation before configure")
    check(capped.donations.count == 1000, "cap before configure")
    configure(directory)
    check(LegacyTip().status == .invalidated(.tipClosed), "existing tip-status.json")

    await bounded("donate at the cap") { await capped.donate(Payload(name: "last", number: 1005)) }
    check(capped.donations.count == 1000, "cap after configure")
    check(capped.donations.first?.number == 6 && capped.donations.last?.name == "last", "cap keeps the newest")

    let payload = Tips.Event<Payload>(id: "payload")
    let before = Date()
    await bounded("donate payload") { await payload.donate(Payload(name: "x", number: 7)) }
    let donations: [Tips.Event<Payload>.Donation] = payload.donations
    check(payload.id == "payload" && donations.count == 1, "donation count")
    check(donations[0].date >= before && donations[0].date <= Date(), "donation date")
    check(donations[0].name == "x" && donations[0].number == 7, "donation dynamicMember")
    await bounded("donate to merge") { await merged.donate(Payload(name: "disk", number: 1)) }

    var updates = RuleTip().statusUpdates.makeAsyncIterator()
    await next(&updates, .pending, "first status update")
    await bounded("two donations") {
        await opened.donate()
        await opened.donate()
    }
    check(RuleTip().status == .pending, "rule false at 2")
    await bounded("third donation") { await opened.donate() }
    check(RuleTip().status == .available, "rule true at 3")
    check(EqualTip().status == .available, "Equal and NotEqual rules")
    await next(&updates, .available, "statusUpdates after the third donation")

    check(NoOptionTip().options.count == 0, "empty options body")
    check(OneOptionTip().options.count == 1, "one option")
    check(TwoOptionTip().options.count == 2, "two options")
    check(AnyTip(erasing: TwoOptionTip()).options.count == 2, "erased options")

    do {
        let empty = try JSONDecoder().decode(Tips.EmptyDonation.self, from: Data("{}".utf8))
        check(try JSONEncoder().encode(empty) == Data("{}".utf8), "EmptyDonation coding")
    } catch {
        check(false, "EmptyDonation coding: \(error)")
    }

    do {
        try Tips.resetDatastore()
        check(false, "resetDatastore after configure did not throw")
    } catch {
        check(error as? TipKitError == .tipsDatastoreAlreadyConfigured, "resetDatastore error")
    }

    // Type checks and links only: displaying it needs a window server.
    _ = Text("anchor").popoverTip(RuleTip(), isPresented: .constant(false), arrowEdge: .top) { _ in }
    run("reload", directory)

case "reload":
    await bounded("donate before the reload") { await merged.donate(Payload(name: "memory", number: 2)) }
    configure(directory)
    // Fails if configure() lets one side replace the other, or appends the stored donations last.
    check(merged.donations.map { $0.number } == [1, 2], "merge of stored and pre-configure donations")
    // Fails if one undecodable entry hides the others, or traps, instead of being skipped.
    let changed = Tips.Event<Changed>(id: "payload")
    check(changed.donations.isEmpty, "undecodable donation")
    await bounded("donate a changed type") { await changed.donate(Changed(flag: true)) }
    check(changed.donations.count == 1 && changed.donations.first?.flag == true, "donation beside an undecodable one")
    check(opened.donations.count == 3 && early.donations.count == 1, "reload donation counts")
    check(capped.donations.count == 1000 && capped.donations.last?.number == 1005, "reload capped donations")
    check(Tips.Event<Payload>(id: "payload").donations.first?.name == "x", "reload payload")
    check(RuleTip().status == .available, "rule after reload")
    check(LegacyTip().status == .invalidated(.tipClosed), "invalidation after reload")

    check(NeverTip().status == .pending, "unsatisfied rule")
    var never = NeverTip().statusUpdates.makeAsyncIterator()
    await next(&never, .pending, "unsatisfied rule update")
    Tips.showAllTipsForTesting()
    await next(&never, .available, "showAllTipsForTesting update")
    check(NeverTip().status == .available && LegacyTip().status == .available, "showAllTipsForTesting status")
    NeverTip().invalidate(reason: .actionPerformed)
    await next(&never, .pending, "invalidation while showing all")
    check(NeverTip().status == .pending, "status after an invalidation while showing all")
    await next(&never, .available, "shown again after an invalidation")
    run("reset", directory)

case "reset":
    await bounded("donate before reset") { await opened.donate() }
    do { try Tips.resetDatastore() } catch { check(false, "resetDatastore: \(error)") }
    check(opened.donations.isEmpty, "resetDatastore clears memory")
    configure(directory)
    check(LegacyTip().status == .available, "resetDatastore clears invalidations")
    check(opened.donations.isEmpty && capped.donations.isEmpty, "resetDatastore clears the datastore")
    run("limit", root.appendingPathComponent("limit", isDirectory: true))

case "limit":
    // A stored display count and display time stand in for displays, which need a window server.
    write(#"{"donations":{},"displays":{"OneOptionTip":1,"TwoOptionTip":1},"durations":{"LongTip":300,"ShortTip":299}}"#, "tip-events.json", in: directory)
    configure(directory)
    check(OneOptionTip().status == .invalidated(.displayCountExceeded), "display limit reached")
    check(TwoOptionTip().status == .available, "display limit not reached")
    check(LongTip().status == .invalidated(.displayDurationExceeded), "display time reached")
    check(ShortTip().status == .available, "display time not reached")
    run("ranges", root.appendingPathComponent("ranges", isDirectory: true))

case "ranges":
    // One donation just inside and one just outside a minute, an hour, a day and a week.
    let ages: [TimeInterval] = [604860, 604740, 86460, 86340, 3630, 3570, 70, 50]
    let stored: [String] = ages.map {
        let date = Date().addingTimeInterval(-$0).timeIntervalSinceReferenceDate
        return "\"" + Data(#"{"date":\#(date),"info":{}}"#.utf8).base64EncodedString() + "\""
    }
    write(#"{"donations":{"aged":[\#(stored.joined(separator: ","))]},"displays":{}}"#, "tip-events.json", in: directory)
    configure(directory)
    let aged = Tips.Event(id: "aged").donations
    check(aged.count == 8, "stored donations")
    let ranges: [(Tips.DonationTimeRange, Int)] = [(.minute, 1), (.minutes(2), 2), (.hour, 3), (.hours(2), 4), (.day, 5),
                                                   (.days(2), 6), (.week, 7), (.weeks(2), 8)]
    for (range, count) in ranges {
        check(aged.donatedWithin(range).count == count, "\(count) donations: got \(aged.donatedWithin(range).count)")
    }

    // Another process changes the same datastore, which this one has read already.
    runBeside("beside", directory)
    await bounded("donate after another process") { await opened.donate() }
    check(opened.donations.count == 2, "donations of both processes")
    NoOptionTip().invalidate(reason: .tipClosed)
    check(LegacyTip().status == .invalidated(.actionPerformed), "invalidation by another process")

    // Two processes donate at the same time.
    let writers = [start("many", directory), start("many", directory)]
    writers.forEach { finish("many", $0) }
    await bounded("donate after two processes") { await many.donate() }
    check(many.donations.count == 201, "donations at the same time: \(many.donations.count) of 201")

    // While the datastore cannot be locked, nothing is written, and nothing is lost.
    let lock = directory.appendingPathComponent(".tipkit/lock")
    do {
        try FileManager.default.removeItem(at: lock)
        try FileManager.default.createDirectory(at: lock, withIntermediateDirectories: false)
    } catch {
        check(false, "replace the lock file: \(error)")
    }
    for _ in 0..<3 { await bounded("donate without a lock") { await early.donate() } }
    TwoOptionTip().invalidate(reason: .tipClosed)
    check(early.donations.count == 3, "donations without a lock: \(early.donations.count)")
    do { try FileManager.default.removeItem(at: lock) } catch { check(false, "remove the folder: \(error)") }
    runBeside("beside", directory)
    await bounded("donate with a lock again") { await early.donate() }
    check(early.donations.count == 4 && opened.donations.count == 3, "donations before and after the lock is back")
    OneOptionTip().invalidate(reason: .tipClosed)
    run("both", directory)

case "beside":
    configure(directory)
    await bounded("donate beside") { await opened.donate() }
    LegacyTip().invalidate(reason: .actionPerformed)

case "many":
    configure(directory)
    for _ in 0..<100 { await bounded("donate many") { await many.donate() } }

case "both":
    configure(directory)
    check(opened.donations.count == 3 && early.donations.count == 4 && many.donations.count == 201,
          "stored donations of all processes")
    check(TwoOptionTip().status == .invalidated(.tipClosed), "stored invalidation that was made without a lock")
    check(LegacyTip().status == .invalidated(.actionPerformed) && NoOptionTip().status == .invalidated(.tipClosed),
          "stored invalidations of both processes")
    run("testing", root.appendingPathComponent("limit", isDirectory: true))

case "testing":
    Tips.showAllTipsForTesting()
    check(NeverTip().status == .pending, "showAllTipsForTesting before configure")
    configure(directory)
    check(NeverTip().status == .available && OneOptionTip().status == .available,
          "showAllTipsForTesting after configure")
    try? FileManager.default.removeItem(at: root)
    print("PASS: TipKit events and rules")

default:
    check(false, "unknown phase \(phase)")
}
