// List(selection:) in a hosted window: an AppKit scroll viewport holds the rows, a click selects a row through the caller's
// binding, Command-click toggles a row and Shift-click extends the selection over a range. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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
struct Root: View {
    var body: some View {
        List(selection: Binding(get: { selection }, set: { selection = $0 })) {
            ForEach(0..<8, id: \.self) { index in Text("Row \(index)") }
        }
        .frame(width: 260, height: 400)
    }
}

let (window, hosting) = host(Root(), width: 260, height: 400)
check(descendants(of: hosting).contains { $0 is NSScrollView }, "the list is an AppKit scroll viewport")
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0, "the list has a size (\(hosting.fittingSize))")

// Which row a click at a height selects: find the vertical position of each row by clicking down the viewport.
var rowY: [Int: CGFloat] = [:]
var y = window.contentView!.bounds.height - 2
while y > 0 {
    selection = []
    click(window, x: 40, y: y)
    if selection.count == 1, let row = selection.first, rowY[row] == nil { rowY[row] = y }
    y -= 3
}
check(rowY.count == 8, "a click selects each of the eight rows (found \(rowY.count))")
let ordered = (0..<8).compactMap { rowY[$0] }
check(ordered == ordered.sorted(by: >), "the rows are in order from the top")

if rowY.count == 8 {
    selection = []
    click(window, x: 40, y: rowY[2]!)
    check(selection == [2], "a click selects one row (\(selection))")
    click(window, x: 40, y: rowY[5]!, modifiers: .command)
    check(selection == [2, 5], "Command-click adds a row (\(selection))")
    click(window, x: 40, y: rowY[2]!, modifiers: .command)
    check(selection == [5], "Command-click on a selected row removes it (\(selection))")
    click(window, x: 40, y: rowY[1]!)
    click(window, x: 40, y: rowY[4]!, modifiers: .shift)
    check(selection == [1, 2, 3, 4], "Shift-click extends the selection over the range (\(selection))")
}
finish("swiftui_gui_list_selection")

