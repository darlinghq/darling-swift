// Alerts of SwiftUI in a hosted window: an alert with actions, a message and presenting data is presented as a sheet of the hosting
// window, a button dismisses it through the binding and runs its action. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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


var presented = false
var okRuns = 0
var cancelRuns = 0
struct Root: View {
    var body: some View {
        Text("host")
            .frame(width: 300, height: 200)
            .alert("Title text", isPresented: Binding(get: { presented }, set: { presented = $0 }), presenting: "data") { _ in
                Button("OK") { okRuns += 1 }
                Button("Cancel", role: .cancel) { cancelRuns += 1 }
            } message: { value in
                Text("Message \(value)")
            }
    }
}

func buttons(in window: NSWindow) -> [NSButton] { descendants(of: window.contentView!).compactMap { $0 as? NSButton } }

let (window, hosting) = host(Root(), width: 300, height: 200)
check(window.attachedSheet == nil, "no alert before it is presented")
presented = true
hosting.rootView = Root()
spin(1.0)
if let sheet = window.attachedSheet {
    check(true, "the alert is a sheet of the hosting window")
    let titles = buttons(in: sheet).map { $0.title }
    check(titles.contains("OK") && titles.contains("Cancel"), "the alert has its two buttons (\(titles))")
    if let ok = buttons(in: sheet).first(where: { $0.title == "OK" }) {
        ok.performClick(nil)
        spin(1.0)
        check(okRuns == 1, "the OK action ran once (\(okRuns))")
        check(presented == false, "the binding is reset when the alert is dismissed")
        check(window.attachedSheet == nil, "the sheet is gone")
    } else { check(false, "OK button found") }
} else {
    check(false, "the alert is a sheet of the hosting window")
}
finish("swiftui_gui_alert")

