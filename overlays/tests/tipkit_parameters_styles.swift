// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

// TipKit parameters, parameter rules, display frequency, actions and the view style API. Needs no window server.
// Not covered: what TipNSView and TipNSPopover draw, and display counting (they need a display).
import AppKit
import Darwin
import Foundation
import SwiftUI
import TipKit

let loggedIn = Tips.Parameter(Int.self, "loggedIn", false)
let visits = Tips.Parameter(Int.self, "visits", 5, .transient)

struct LoggedInTip: Tip {
    var title: Text { Text("logged in") }
    var rules: [Rule] {
        Tips.Rule(loggedIn) {
            PredicateExpressions.build_Equal(lhs: PredicateExpressions.build_Arg($0),
                                             rhs: PredicateExpressions.build_Arg(true))
        }
    }
    var actions: [Action] { Action(id: "open", title: "Open") }
    var options: [any Option] { IgnoresDisplayFrequency(true) }
}

struct FreshTip: Tip { var title: Text { Text("fresh") } }
struct UrgentTip: Tip {
    var title: Text { Text("urgent") }
    var options: [any Option] { IgnoresDisplayFrequency(true) }
}
struct SeenTip: Tip { var title: Text { Text("seen") } }

func check(_ condition: Bool, _ name: String) {
    if condition { return }
    print("FAIL: \(name)")
    exit(1)
}

func configure(_ directory: URL) {
    do {
        try Tips.configure([.datastoreLocation(.url(directory)), .displayFrequency(.hourly)])
    } catch {
        check(false, "configure: \(error)")
    }
}

alarm(60)
let second = CommandLine.arguments.count == 2
let directory = second
    ? URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    : FileManager.default.temporaryDirectory.appendingPathComponent("tipkit-test-\(UUID().uuidString)",
                                                                    isDirectory: true)

check(LoggedInTip().actions.first?.index == nil, "index before presentation")
check(LoggedInTip().actions.first?.with(index: 2).index == 2, "with(index:)")
check(LoggedInTip().actions.first?.with(index: 2).id == "open", "with(index:) keeps the id")

if !second {
    loggedIn.wrappedValue = true
    check(loggedIn.wrappedValue == false, "a parameter is not updated before configure")
    // A stored display of another tip, just now, stands in for one that needs a window server.
    let store = directory.appendingPathComponent(".tipkit", isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true)
        let history = #"{"donations":{},"displays":{"SeenTip":1},"lastFirstDisplay":"#
            + "\(Date().timeIntervalSinceReferenceDate)}"
        try Data(history.utf8).write(to: store.appendingPathComponent("tip-events.json"))
    } catch {
        check(false, "write history: \(error)")
    }
}
configure(directory)

if !second {
    check(FreshTip().status == .pending, "display frequency holds back a new tip")
    check(UrgentTip().status == .available, "IgnoresDisplayFrequency")
    check(SeenTip().status == .available, "a tip displayed before stays available")
    check(LoggedInTip().status == .pending, "parameter rule false")
    loggedIn.wrappedValue = true
    visits.wrappedValue = 9
    check(loggedIn.wrappedValue && visits.wrappedValue == 9, "parameter values")
    check(LoggedInTip().status == .available, "parameter rule true")

    let strings = [CommandLine.arguments[0], directory.path]
    let arguments: [UnsafeMutablePointer<CChar>?] = strings.map { strdup($0) } + [nil]
    fflush(stdout)
    execv(arguments[0]!, arguments)
    check(false, "exec")
}

check(loggedIn.wrappedValue, "a parameter is persistent")
check(visits.wrappedValue == 5, "a transient parameter starts from its default")
check(FreshTip().status == .pending, "the last first display is persistent")

// Type checks and links only: showing it needs a window server.
@MainActor func present() -> NSView {
    let view = TipNSView(LoggedInTip(), arrowEdge: .top) { _ in }
    view.viewStyle = .miniTip
    view.imageSize = CGSize(width: 16, height: 16)
    return view
}

try? FileManager.default.removeItem(at: directory)
print("PASS: TipKit parameters and styles")
