// The task modifiers that applications built with the macOS 26.4 SDK construct for View.task(name:...) and View.task(id:name:...)
// (_TaskModifier2, _TaskValueModifier2), hosted in a window: a view that carries them is built and shown. Needs a window server
// (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui). patches OpenSwiftUI/0018 and 0022.
//
// The tasks of both modifiers start when their views are displayed (the appearance actions that View.task is built on run;
// swiftui_gui_on_appear covers their cancellation). Not checked: the restart for a new id; a hosted Text that is rebuilt after a
// State change stops the program in some layouts, which has nothing to do with the modifiers.
//
// The actions of the tasks run on the concurrent executor, on threads of their own and at the same time, as they do on macOS, so
// what they record is kept under a lock, and the test waits for them (they start after the window is shown, not within a fixed
// time). A plain Set that the tasks insert into loses insertions, and corrupts itself and stops the program with a signal when
// it grows while two of them insert: that was the intermittent failure of this test.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

var bodiesBuilt = 0

final class StartedTasks: @unchecked Sendable {
    private let lock = NSLock()
    private var names: Set<String> = []

    func insert(_ name: String) {
        lock.lock()
        names.insert(name)
        lock.unlock()
    }

    var snapshot: Set<String> {
        lock.lock()
        defer { lock.unlock() }
        return names
    }
}

let tasksStarted = StartedTasks()
let manyTasks = 24

struct Root: View {
    var body: some View {
        bodiesBuilt += 1
        return VStack {
            Text("plain task")
                .modifier(_TaskModifier2(name: "plain task", executorPreference: nil, priority: .userInitiated) {
                    tasksStarted.insert("plain")
                    try? await Task.sleep(nanoseconds: 120_000_000_000)
                })
            Text("valued task")
                .modifier(_TaskValueModifier2(id: 7, name: "valued task", executorPreference: nil, priority: .utility) {
                    tasksStarted.insert("valued")
                    try? await Task.sleep(nanoseconds: 120_000_000_000)
                })
            // many tasks that start together make an unsynchronized record of them fail every time
            ForEach(0..<manyTasks, id: \.self) { index in
                Text("task \(index)")
                    .modifier(_TaskModifier2(name: "task \(index)", executorPreference: nil, priority: .medium) {
                        tasksStarted.insert("task \(index)")
                        try? await Task.sleep(nanoseconds: 120_000_000_000)
                    })
            }
        }
        .frame(width: 200, height: 100)
    }
}

// The values the initializers keep are readable.
let plain = _TaskModifier2(name: "kept", executorPreference: nil, priority: .high) { }
check(plain.name == "kept" && plain.priority == .high && plain.executorPreference == nil, "_TaskModifier2 keeps its name, priority and executor preference")
let valued = _TaskValueModifier2(id: "identifier", name: "kept too", executorPreference: nil, priority: .low) { }
check(valued.id == "identifier" && valued.name == "kept too" && valued.priority == .low, "_TaskValueModifier2 keeps its id, name and priority")

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 140), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.5)
// the tasks start asynchronously: give them time on a loaded machine
let expected = Set(["plain", "valued"] + (0..<manyTasks).map { "task \($0)" })
let deadline = Date(timeIntervalSinceNow: 20)
while tasksStarted.snapshot != expected && Date() < deadline {
    spin(0.1)
}

check(bodiesBuilt > 0, "the view with the task modifiers is built (\(bodiesBuilt) times)")
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0, "and it has a size (\(hosting.fittingSize))")
let started = tasksStarted.snapshot
check(started == expected, "all \(expected.count) tasks started with their views (\(started.count) did; missing \(expected.subtracting(started).sorted()))")

print(failures == 0 ? "PASS: swiftui_gui_task_modifier" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
