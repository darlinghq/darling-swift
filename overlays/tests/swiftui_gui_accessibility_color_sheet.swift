// accessibilityLabel with a localized key and a verbatim string reach the AppKit accessibility tree of the hosting view, a named
// colour that is not in any catalogue is clear, and sheet(isPresented:) attaches a sheet to the hosting window and detaches it
// when the binding is reset. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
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


var showSheet = false
let verbatimLabel: String = "Verbatim label text"
struct Root: View {
    var body: some View {
        VStack {
            Text("localized").accessibilityLabel(LocalizedStringKey("Localized label text"))
            Text("verbatim").accessibilityIdentifier("verbatim-id").accessibilityLabel(verbatimLabel)
        }
        .frame(width: 240, height: 120)
        .sheet(isPresented: Binding(get: { showSheet }, set: { showSheet = $0 })) {
            Text("sheet content").frame(width: 120, height: 60)
        }
    }
}

func labels(of element: Any, depth: Int = 0) -> [String] {
    guard depth < 12 else { return [] }
    var result: [String] = []
    if let object = element as? NSAccessibilityProtocol {
        if let label = object.accessibilityLabel?(), !label.isEmpty { result.append(label) }
        for child in object.accessibilityChildren?() ?? [] { result += labels(of: child, depth: depth + 1) }
    }
    return result
}

let (window, hosting) = host(Root(), width: 240, height: 120)
let found = labels(of: hosting)
check(found.contains("Localized label text"), "the localized accessibility label is exposed (\(found))")
check(found.contains("Verbatim label text"), "the verbatim accessibility label is exposed")

let missing = Color("No such colour in any catalogue", bundle: Bundle.main)
let resolved = missing.resolve(in: EnvironmentValues())
check(resolved.opacity < 0.01, "a missing named colour resolves to clear (\(resolved.opacity))")

check(window.attachedSheet == nil, "no sheet before it is presented")
showSheet = true
hosting.rootView = Root()
spin(1.0)
check(window.attachedSheet != nil, "the presented sheet is attached to the hosting window")
showSheet = false
hosting.rootView = Root()
spin(1.0)
check(window.attachedSheet == nil, "the sheet goes away when the binding is reset")
finish("swiftui_gui_accessibility_color_sheet")

