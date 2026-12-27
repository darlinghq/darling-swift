// Copyright (C) 2026 Darling contributors
//
// Accessibility hints and the label of a Text, read back from the elements that a hosted view reports: accessibilityHint with a
// string and with isEnabled, and Text.accessibilityLabel(_:), which keeps the displayed text. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.makeKeyAndOrderFront(nil)

func elements(_ parent: [Any]?) -> [NSAccessibilityElement] {
    (parent ?? []).compactMap { $0 as? NSAccessibilityElement }.flatMap { [$0] + elements($0.accessibilityChildren()) }
}
func elements<V: View>(of view: V) -> [NSAccessibilityElement] {
    let host = NSHostingView(rootView: view)
    window.contentView = host
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
    return elements(host.accessibilityChildren())
}
func checkOne<V: View>(_ view: V, label: String?, hint: String?, _ what: String) {
    let found = elements(of: view)
    let seen = found.map { "\($0.accessibilityLabel() ?? "nil")/\($0.accessibilityHelp() ?? "nil")" }
    check(found.count == 1 && found[0].accessibilityLabel() == label && found[0].accessibilityHelp() == hint, "\(what) (\(seen))")
}

let box = Color.red.frame(width: 40, height: 20)
let string = "Buys the item"
checkOne(box.accessibilityHint(string), label: nil, hint: string, "a string is the hint of a view")
checkOne(box.accessibilityHint(string.dropLast(5)), label: nil, hint: "Buys the", "so is a substring")
checkOne(box.accessibilityLabel("Buy").accessibilityHint(Text(verbatim: "On"), isEnabled: true), label: "Buy", hint: "On", "an enabled hint is applied")
checkOne(box.accessibilityHint(string).accessibilityHint(Text(verbatim: "Off"), isEnabled: false), label: nil, hint: string, "a disabled hint leaves the hint unchanged")
checkOne(box.accessibilityLabel("Buy").accessibilityHint(Text(verbatim: "Off"), isEnabled: false), label: "Buy", hint: nil, "a disabled hint adds none")

let symbol: Text = Text(verbatim: "*").accessibilityLabel("Inbox")
checkOne(symbol, label: "Inbox", hint: nil, "the label of a Text is the label of its element")
checkOne(symbol.accessibilityLabel("Archive"), label: "Archive", hint: nil, "the label applied last wins")
checkOne(symbol.bold().accessibilityHint(string), label: "Inbox", hint: string, "a hint on a labelled Text describes the same element")
checkOne(box.accessibilityLabel(symbol), label: "Inbox", hint: nil, "a Text with a label labels another view with it")
let two = elements(of: VStack { symbol; Text(verbatim: "plain"); Text(verbatim: "+").accessibilityLabel("Add") })
check(two.compactMap { $0.accessibilityLabel() } == ["Inbox", "Add"], "each labelled Text has its own label (\(two.map { $0.accessibilityLabel() ?? "nil" }))")
let plainSize = NSHostingView(rootView: Text(verbatim: "*")).fittingSize
let labelledSize = NSHostingView(rootView: symbol).fittingSize
check(plainSize == labelledSize && plainSize.width > 0, "the label does not change what is displayed (\(plainSize), \(labelledSize))")

final class Model: ObservableObject { @Published var unread = false }
struct Changing: View {
    @ObservedObject var model: Model
    var body: some View { Text(verbatim: "*").accessibilityLabel(model.unread ? "Unread" : "Read") }
}
let model = Model()
checkOne(Changing(model: model), label: "Read", hint: nil, "a label from the state of a view")
model.unread = true
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
let changed = elements(window.contentView!.accessibilityChildren()).map { $0.accessibilityLabel() ?? "nil" }
check(changed == ["Unread"], "follows the state (\(changed))")

print(failures == 0 ? "PASS: swiftui_gui_accessibility_hint" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
