// Copyright (C) 2026 Lubos Dolezel
//
// TextField(_:value:formatter:) hosted in a window: the field shows the value through the formatter, a changed text that the
// formatter reads as a value is written when editing ends and on Return, and a text it rejects leaves the value and shows the
// value's text again. Typing goes through the field editor. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh
// (CTest: openswiftui_gui).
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

func findViews<T: NSView>(of type: T.Type, in view: NSView) -> [T] {
    var found: [T] = (view as? T).map { [$0] } ?? []
    for sub in view.subviews { found += findViews(of: type, in: sub) }
    return found
}

final class Box<T> { var value: T; init(_ value: T) { self.value = value } }

let app = NSApplication.shared
let number = Box<Int>(7)
var commits = 0
let formatter = NumberFormatter()
formatter.allowsFloats = false

struct Root: View {
    var body: some View {
        VStack {
            TextField("Number", value: Binding(get: { number.value }, set: { number.value = $0 }), formatter: formatter, onCommit: { commits += 1 })
            TextField("Other", text: .constant(""))
        }
        .frame(width: 200, height: 80)
    }
}

let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 220, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root())
window.makeKeyAndOrderFront(nil)
spin(1.0)

let fields = findViews(of: NSTextField.self, in: window.contentView!).filter { $0.isEditable }
check(fields.count == 2, "both fields are hosted (\(fields.count))")
guard fields.count == 2 else { exit(1) }
let field = fields.first { $0.stringValue == "7" } ?? fields[0]
let other = fields.first { $0 !== field }!
check(field.stringValue == "7", "the field shows the value through the formatter (\(field.stringValue))")

func type(_ text: String) {
    window.makeFirstResponder(field)
    spin(0.2)
    guard let editor = field.currentEditor() as? NSTextView else { check(false, "the field has a field editor"); return }
    editor.selectAll(nil)
    editor.insertText(text, replacementRange: editor.selectedRange())
    spin(0.2)
}

type("42")
check(number.value == 7, "the value is not written while editing (\(number.value))")
window.makeFirstResponder(other)
spin(0.3)
check(number.value == 42, "a text the formatter reads is written when editing ends (\(number.value))")

type("abc")
window.makeFirstResponder(other)
spin(0.3)
check(number.value == 42, "a text the formatter rejects leaves the value (\(number.value))")
check(field.stringValue == "42", "the field shows the value's text again (\(field.stringValue))")

type("13")
(field.currentEditor() as? NSTextView)?.insertNewline(nil)
spin(0.3)
check(number.value == 13, "Return writes the text (\(number.value))")
check(commits >= 1, "Return calls onCommit (\(commits))")

number.value = 5
window.contentView = NSHostingView(rootView: Root())
spin(0.5)
let shown = findViews(of: NSTextField.self, in: window.contentView!).first { $0.isEditable }?.stringValue
check(shown == "5", "a new field shows the current value (\(shown ?? "nil"))")
window.close()

print(failures == 0 ? "PASS: swiftui_gui_text_field_formatter" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
