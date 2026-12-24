// Copyright (C) 2026 Lubos Dolezel
//
// Presenting and dismissing sheet(isPresented:) does not over-release a window. The program runs itself again with
// NSZombieEnabled, so that a message to a freed object stops it. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

if getenv("NSZombieEnabled") == nil {
    setenv("NSZombieEnabled", "YES", 1)
    execv(CommandLine.arguments[0], CommandLine.unsafeArgv)
    print("FAIL: cannot run again")
    exit(1)
}

setvbuf(stdout, nil, _IONBF, 0)
var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)

// Events are taken from the queue, as in an application, so that autorelease pools drain.
func spin(_ seconds: Double) {
    let end = Date(timeIntervalSinceNow: seconds)
    while Date() < end {
        if let event = app.nextEvent(matchingMask: -1, until: Date(timeIntervalSinceNow: 0.02), inMode: .default, dequeue: true) {
            app.sendEvent(event)
        }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01))
    }
}

var present: Binding<Bool>?
var dismissals = 0

struct Root: View {
    @State var shown = false
    var body: some View {
        present = $shown
        return Text("parent")
            .frame(width: 300, height: 200)
            .sheet(isPresented: $shown, onDismiss: { dismissals += 1 }) {
                Text("sheet").frame(width: 160, height: 80)
            }
    }
}

let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root())
window.makeKeyAndOrderFront(nil)
spin(1.0)

for round in 1...3 {
    present?.wrappedValue = true
    spin(1.0)
    check(window.attachedSheet != nil, "round \(round): the sheet is presented")
    present?.wrappedValue = false
    spin(1.5)
    check(window.attachedSheet == nil, "round \(round): the sheet is gone")
    check(dismissals == round, "round \(round): onDismiss ran (\(dismissals))")
}

print(failures == 0 ? "PASS: swiftui_gui_sheet_dismiss" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
