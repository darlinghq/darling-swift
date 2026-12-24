// Copyright (C) 2026 Lubos Dolezel
//
// View.alert(_:isPresented:actions:message:) with a LocalizedStringKey, a StringProtocol and a Text title: setting the binding
// shows a sheet on the hosting window with the title and the message, the button runs its action, and the binding goes back to
// false. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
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

var bindings: [Binding<Bool>] = []
var tapped: [String] = []
let dynamicTitle: Substring = "String title"[...]

struct Root: View {
    @State var key = false
    @State var string = false
    @State var text = false
    var body: some View {
        bindings = [$key, $string, $text]
        return VStack {
            Text("alerts")
        }
        .frame(width: 200, height: 120)
        .alert("Key title", isPresented: $key, actions: {
            Button("Remove") { tapped.append("key") }
        }, message: {
            Text("Key message")
        })
        .alert(dynamicTitle, isPresented: $string, actions: {
            Button("Keep") { tapped.append("string") }
        }, message: {
            Text("String message")
        })
        .alert(Text("Text title"), isPresented: $text, actions: {
            Button("Close") { tapped.append("text") }
        }, message: {
            Text("Text message")
        })
    }
}

func texts(in view: NSView) -> [String] {
    var out: [String] = []
    if let field = view as? NSTextField { out.append(field.stringValue) }
    for sub in view.subviews { out += texts(in: sub) }
    return out
}

func button(_ title: String, in view: NSView) -> NSButton? {
    if let b = view as? NSButton, b.title == title { return b }
    for sub in view.subviews { if let b = button(title, in: sub) { return b } }
    return nil
}

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(window.attachedSheet == nil, "no sheet before a binding is set")

for (i, (title, message, buttonTitle, tag)) in [("Key title", "Key message", "Remove", "key"),
                                                  ("String title", "String message", "Keep", "string"),
                                                  ("Text title", "Text message", "Close", "text")].enumerated() {
    bindings[i].wrappedValue = true
    spin(1.0)
    guard let sheet = window.attachedSheet, let content = sheet.contentView else {
        check(false, "\(tag): setting the binding shows a sheet")
        continue
    }
    let shown = texts(in: content)
    check(shown.contains(title), "\(tag): the sheet shows the title (\(shown))")
    check(shown.contains(message), "\(tag): the sheet shows the message")
    guard let b = button(buttonTitle, in: content) else {
        check(false, "\(tag): the sheet has the \(buttonTitle) button")
        continue
    }
    b.performClick(nil)
    spin(1.0)
    check(tapped.last == tag, "\(tag): the button ran its action (\(tapped))")
    check(!bindings[i].wrappedValue, "\(tag): the binding is false again")
    check(window.attachedSheet == nil, "\(tag): the sheet is gone")
}

print(failures == 0 ? "PASS: swiftui_gui_alert_message" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
