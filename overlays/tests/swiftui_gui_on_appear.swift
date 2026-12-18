// Copyright (C) 2026 Lubos Dolezel
//
// View.onAppear, View.onDisappear and View.task in a window: the appear action of a view runs once when the view is first
// displayed, the disappear action runs when the view leaves through an `if`, and a task starts with the view and is cancelled
// when the view disappears. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui). The
// expectations hold for Apple's SwiftUI too (checked on macOS 26).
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

// Events of the three always-present views, keyed by their name.
var appeared: [String: Int] = [:]
var disappeared: [String: Int] = [:]
// The state of the task of the conditional view.
var taskStarts = 0
var taskCancelled = 0
var taskFinishedNormally = 0

var showConditional: Binding<Bool>?

struct Root: View {
    @State var show = true
    var body: some View {
        showConditional = $show
        return VStack {
            ForEach(["a", "b", "c"], id: \.self) { name in
                Text("view \(name)")
                    .onAppear { appeared[name, default: 0] += 1 }
                    .onDisappear { disappeared[name, default: 0] += 1 }
            }
            if show {
                Text("conditional")
                    .onAppear { appeared["if", default: 0] += 1 }
                    .onDisappear { disappeared["if", default: 0] += 1 }
                    .task {
                        taskStarts += 1
                        do {
                            try await Task.sleep(nanoseconds: 60_000_000_000)
                            taskFinishedNormally += 1
                        } catch {
                            taskCancelled += 1
                        }
                    }
            }
        }
        .frame(width: 200, height: 160)
    }
}

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.5)

// First display: every appear action ran once, no disappear action ran, and the task started once.
for name in ["a", "b", "c", "if"] {
    check(appeared[name] == 1, "onAppear of \(name) ran once on first display (\(appeared[name] ?? 0))")
    check((disappeared[name] ?? 0) == 0, "onDisappear of \(name) has not run (\(disappeared[name] ?? 0))")
}
check(taskStarts == 1, "the task started once (\(taskStarts))")
check(taskCancelled == 0, "and is still running (cancelled \(taskCancelled))")

// The `if` goes false: its view disappears and its task is cancelled; the other views stay.
showConditional?.wrappedValue = false
spin(1.0)
check(disappeared["if"] == 1, "onDisappear of the view that left the if ran once (\(disappeared["if"] ?? 0))")
check(appeared["if"] == 1, "its onAppear did not run again (\(appeared["if"] ?? 0))")
check(taskCancelled == 1, "the task was cancelled when its view disappeared (\(taskCancelled))")
check(taskFinishedNormally == 0, "and did not finish normally (\(taskFinishedNormally))")
for name in ["a", "b", "c"] {
    check(appeared[name] == 1 && (disappeared[name] ?? 0) == 0, "view \(name) is unaffected (\(appeared[name] ?? 0)/\(disappeared[name] ?? 0))")
}

// The `if` goes true again: a new view appears and its task starts again.
showConditional?.wrappedValue = true
spin(1.0)
check(appeared["if"] == 2, "onAppear ran again when the view came back (\(appeared["if"] ?? 0))")
check(taskStarts == 2, "and a new task started (\(taskStarts))")
check(disappeared["if"] == 1, "onDisappear did not run again (\(disappeared["if"] ?? 0))")

print(failures == 0 ? "PASS: swiftui_gui_on_appear" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
