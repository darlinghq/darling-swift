// Copyright (C) 2026 Darling contributors
//
// View.task(id:) and the modifier it is inlined to, _TaskValueModifier: the task starts with the view, is cancelled and started
// again when the value changes, and keeps running when something else changes. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

/// The tasks run on the concurrent executor, so what they record is kept under a lock.
final class Log: @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [String] = []

    func add(_ entry: String) { lock.lock(); entries.append(entry); lock.unlock() }

    var sorted: [String] { lock.lock(); defer { lock.unlock() }; return entries.sorted() }

    /// Waits for the entries, and a little longer for any that should not come.
    func wait(for expected: [String]) -> Bool {
        let deadline = Date(timeIntervalSinceNow: 10)
        while sorted != expected.sorted() && Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
        return sorted == expected.sorted()
    }
}

func record(_ name: String, in log: Log) async {
    log.add("start \(name)")
    do { try await Task.sleep(nanoseconds: 120_000_000_000) } catch { log.add("cancel \(name)") }
}

final class Model: ObservableObject {
    @Published var value = 1
    @Published var other = 0
}

struct Root: View {
    @ObservedObject var model: Model
    let modifierLog: Log
    let taskLog: Log
    var body: some View {
        let value = model.value
        return VStack {
            Color.red.frame(width: 20, height: 20 + CGFloat(model.other))
                .modifier(_TaskValueModifier(value: value, priority: .utility) { [modifierLog] in await record("\(value)", in: modifierLog) })
            Color.blue.frame(width: 20, height: 20)
                .task(id: value) { [taskLog] in await record("\(value)", in: taskLog) }
        }
    }
}

let app = NSApplication.shared
let model = Model(), modifierLog = Log(), taskLog = Log()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 140), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root(model: model, modifierLog: modifierLog, taskLog: taskLog))
window.makeKeyAndOrderFront(nil)

func checkBoth(_ expected: [String], _ what: String) {
    check(modifierLog.wait(for: expected), "_TaskValueModifier: \(what) (\(modifierLog.sorted))")
    check(taskLog.wait(for: expected), "task(id:): \(what) (\(taskLog.sorted))")
}
checkBoth(["start 1"], "the task starts with the view")
model.other = 5
checkBoth(["start 1"], "another change leaves it running")
model.value = 2
checkBoth(["start 1", "cancel 1", "start 2"], "a new value cancels it and starts it again")
window.contentView = nil
checkBoth(["start 1", "cancel 1", "start 2", "cancel 2"], "removing the view cancels it")

print(failures == 0 ? "PASS: swiftui_gui_task_value" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
