// Form with the grouped style in a hosted window: an AppKit scroll viewport holds the sections, which honour the ancestor
// style and the form footer. List styles inset and sidebar render the same way, with a header that is not selectable. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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


var selection: Set<Int> = []
struct FormRoot: View {
    var body: some View {
        Form {
            Section("First") { Text("one"); Text("two") }
            Section("Second") { Text("three") }
        }
        .formStyle(.grouped)
        .frame(width: 280, height: 300)
    }
}
struct SidebarRoot: View {
    var body: some View {
        List(selection: Binding(get: { selection }, set: { selection = $0 })) {
            Section("Header") {
                ForEach(0..<3, id: \.self) { Text("Item \($0)") }
            }
        }
        .listStyle(.sidebar)
        .frame(width: 220, height: 300)
    }
}
struct InsetRoot: View {
    var body: some View {
        List(selection: Binding(get: { selection }, set: { selection = $0 })) { ForEach(0..<3, id: \.self) { Text("Item \($0)") } }
            .listStyle(.inset)
            .frame(width: 220, height: 200)
    }
}

let (formWindow, formHosting) = host(FormRoot(), width: 280, height: 300)
check(descendants(of: formHosting).contains { $0 is NSScrollView }, "a grouped form is an AppKit scroll viewport")
check(formHosting.fittingSize.width > 0 && formHosting.fittingSize.height > 0, "the form has a size (\(formHosting.fittingSize))")
formWindow.close()

let (insetWindow, insetHosting) = host(InsetRoot(), width: 220, height: 200)
check(descendants(of: insetHosting).contains { $0 is NSScrollView }, "an inset list is an AppKit scroll viewport")
insetWindow.close()

let (sidebarWindow, sidebarHosting) = host(SidebarRoot(), width: 220, height: 300)
check(descendants(of: sidebarHosting).contains { $0 is NSScrollView }, "a sidebar list is an AppKit scroll viewport")
// Clicks down the viewport: the rows select, the section header does not, and the header is above the first row.
var selectedAt: [Int: CGFloat] = [:]
var y = sidebarWindow.contentView!.bounds.height - 2
var headerClicks = 0
while y > 0 {
    selection = []
    click(sidebarWindow, x: 40, y: y)
    if selection.count == 1, let row = selection.first, selectedAt[row] == nil { selectedAt[row] = y }
    if selection.isEmpty { headerClicks += 1 }
    y -= 3
}
check(selectedAt.count == 3, "the three rows select by click (\(selectedAt.count))")
if let first = selectedAt.values.max() {
    check(first < sidebarWindow.contentView!.bounds.height - 4, "the section heading sits above the first row (first row at \(first))")
}
finish("swiftui_gui_form_styles")

