// TextField in a hosted window is an NSTextField with the field editor of AppKit: editing writes the binding, the prompt is the
// placeholder, and a Return runs onSubmit once. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

func descendants(of view: NSView) -> [NSView] {
    var result: [NSView] = [view]
    for sub in view.subviews { result += descendants(of: sub) }
    return result
}

func host<V: View>(_ root: V, width: CGFloat = 300, height: CGFloat = 200) -> (NSWindow, NSHostingView<V>) {
    _ = NSApplication.shared
    let hosting = NSHostingView(rootView: root)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return (window, hosting)
}

// A left mouse click at a point of the window (origin at the lower left), with modifier flags.
func click(_ window: NSWindow, x: CGFloat, y: CGFloat, modifiers: NSEvent.ModifierFlags = []) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        if let event = NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: y), modifierFlags: modifiers, timestamp: 0,
                                          windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) {
            window.sendEvent(event)
        }
    }
    spin(0.15)
}

func finish(_ name: String) -> Never {
    print(failures == 0 ? "PASS: \(name)" : "FAIL: \(failures) check(s)")
    exit(failures == 0 ? 0 : 1)
}


var text = "start"
var submits = 0
struct Root: View {
    var body: some View {
        TextField("Name", text: Binding(get: { text }, set: { text = $0 }), prompt: Text("Prompt text"))
            .onSubmit { submits += 1 }
            .frame(width: 240, height: 40)
    }
}

let (window, hosting) = host(Root(), width: 240, height: 40)
let fields = descendants(of: hosting).compactMap { $0 as? NSTextField }
check(fields.count == 1, "the text field is an NSTextField (\(fields.count))")
if let field = fields.first {
    check(field.stringValue == "start", "it shows the binding's value (\(field.stringValue))")
    check(field.placeholderString == "Prompt text", "the prompt is the placeholder (\(String(describing: field.placeholderString)))")
    check(window.makeFirstResponder(field), "it takes the focus")
    spin(0.3)
    if let editor = field.currentEditor() {
        editor.string = "typed"
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: field, userInfo: ["NSFieldEditor": editor])
        spin(0.3)
        check(text == "typed", "editing writes the binding (\(text))")
        editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        spin(0.3)
        check(submits == 1, "Return runs onSubmit exactly once (\(submits))")
    } else { check(false, "the native field editor is active") }
}
finish("swiftui_gui_text_field")

