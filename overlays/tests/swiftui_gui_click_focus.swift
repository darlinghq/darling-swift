// Copyright (C) 2026 Darling contributors
//
// A click focuses the focusable view around it, if that has focus-driven editing, and the keys go there. The documentation
// of FocusInteractions.edit says so; not compared with macOS. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

var focus: String?
var hits: [String] = []

/// Rows of 200 by 40 points, from the top.
struct Content: View {
    @FocusState private var field: String?
    @State private var text = ""
    var body: some View {
        let _ = (focus = field)
        VStack(spacing: 0) {
            Text("Text").frame(width: 200, height: 40).contentShape(Rectangle())
                .focusable().focused($field, equals: "text")
                .onDeleteCommand { hits.append("delete") }
            Color.green.frame(width: 200, height: 40).onTapGesture { hits.append("tap") }
                .focusable().focused($field, equals: "tap")
            Color.blue.frame(width: 200, height: 40)
                .focusable(interactions: .activate).focused($field, equals: "activate")
            Color.blue.frame(width: 200, height: 40)
                .focusable(false).focused($field, equals: "off")
            HStack(spacing: 0) {
                Color.red.focusable().focused($field, equals: "inner")
                Color.gray.focusable(interactions: .activate)
            }
            .frame(width: 200, height: 40)
            .focusable().focused($field, equals: "outer")
            Color.yellow.frame(width: 200, height: 40).onTapGesture { field = "text" }
                .focusable().focused($field, equals: "moves on")
            TextField("Field", text: $text).focused($field, equals: "field").frame(width: 200, height: 40)
                .focusable()
            Color.pink.frame(width: 200, height: 40)
                .focusable().focused($field, equals: "disabled").disabled(true)
            Color.black.frame(width: 200, height: 40)
        }
    }
}
let height: CGFloat = 360
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: height), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
let host = NSHostingView(rootView: Content())
window.contentView = host
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
spin(1)

func click(_ row: Int, x: CGFloat = 50, button: (NSEvent.EventType, NSEvent.EventType) = (.leftMouseDown, .leftMouseUp)) {
    for type in [button.0, button.1] {
        app.postEvent(NSEvent.mouseEvent(
            with: type, location: NSPoint(x: x, y: height - CGFloat(row) * 40 - 20), modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            eventNumber: 0, clickCount: 1, pressure: 1
        )!, atStart: false)
    }
    // A text field runs its own loop until the release.
    while let event = app.nextEvent(matchingMask: Int(bitPattern: UInt.max), until: Date(timeIntervalSinceNow: 0.2), inMode: .default, dequeue: true) {
        app.sendEvent(event)
    }
    spin(0.2)
}
func delete() {
    app.sendEvent(NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
        windowNumber: window.windowNumber, context: nil, characters: "\u{7f}", charactersIgnoringModifiers: "\u{7f}",
        isARepeat: false, keyCode: 51
    )!)
    spin(0.1)
}

window.makeFirstResponder(nil)
spin(0.2)
check(focus == nil, "nothing has focus: \(focus ?? "nil")")
click(0, button: (.rightMouseDown, .rightMouseUp))
check(focus == nil, "a click with the secondary button: \(focus ?? "nil")")
click(0)
check(focus == "text", "a click on a text: \(focus ?? "nil")")
delete()
check(hits == ["delete"], "the keys go there: \(hits)")
click(1)
check(focus == "tap" && hits.last == "tap", "a view with a tap gesture gets focus and the tap: \(focus ?? "nil") \(hits)")
click(2)
check(focus == "tap", "a view with activation only: \(focus ?? "nil")")
click(3)
check(focus == "tap", "a view that is not focusable: \(focus ?? "nil")")
click(4)
check(focus == "inner", "the innermost view: \(focus ?? "nil")")
click(4, x: 150)
check(focus == "outer", "the view around one that takes no click: \(focus ?? "nil")")
click(5)
check(focus == "text", "an action moves the focus on: \(focus ?? "nil")")
click(6)
check(focus == "field", "a text field in a focusable view: \(focus ?? "nil")")
click(1)
check(focus == "tap", "from a text field: \(focus ?? "nil")")
click(7)
check(focus == "tap", "a disabled view: \(focus ?? "nil")")
click(8)
check(focus == "tap", "a view beside the focusable ones: \(focus ?? "nil")")

print(failures == 0 ? "PASS: swiftui_gui_click_focus" : "FAILED")
exit(failures == 0 ? 0 : 1)
