// scrollContentBackground controls whether the AppKit scroll view of a ScrollView draws its background, and
// scrollIndicatorsFlash(onAppear:) builds. Needs a window server (X11 or Wayland);
// run by run_swiftui_gui.sh.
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


struct Visible: View {
    var body: some View {
        ScrollView { Text("content").frame(width: 200, height: 400) }
            .scrollContentBackground(.visible).frame(width: 200, height: 150)
    }
}
struct Hidden: View {
    var body: some View {
        ScrollView { Text("content").frame(width: 200, height: 400) }
            .scrollContentBackground(.hidden).frame(width: 200, height: 150)
    }
}
struct Flash: View {
    var body: some View {
        ScrollView { Text("content").frame(width: 200, height: 400) }
            .scrollIndicatorsFlash(onAppear: true).frame(width: 200, height: 150)
    }
}
func scrollView<V: View>(_ view: V) -> NSScrollView? {
    let (window, hosting) = host(view, width: 200, height: 150)
    defer { window.close() }
    return descendants(of: hosting).compactMap { $0 as? NSScrollView }.first
}
if let visible = scrollView(Visible()) { check(visible.drawsBackground, "scrollContentBackground(.visible) draws the background") } else { check(false, "visible: a scroll view") }
if let hidden = scrollView(Hidden()) { check(!hidden.drawsBackground, "scrollContentBackground(.hidden) leaves it transparent") } else { check(false, "hidden: a scroll view") }
check(scrollView(Flash()) != nil, "scrollIndicatorsFlash(onAppear:) builds a scroll view")
finish("swiftui_gui_scroll_background")

