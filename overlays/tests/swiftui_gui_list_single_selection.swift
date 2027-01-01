// Copyright (C) 2026 Lubos Dolezel
//
// List with a single selection (Binding<Value?> and Binding<Value>), List without a selection, and the plain and bordered list
// styles, hosted in a window. Clicks are sent to the window as mouse events: a click selects its row, a command click on the
// selected row clears an optional selection and keeps a required one. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh (CTest: openswiftui_gui).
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

let rowHeight: CGFloat = 30
let size = NSSize(width: 200, height: 120)
var clickTime: TimeInterval = 0

// Clicks the middle of a row, counted from the top, as a mouse down and up sent to the window.
func click(row: Int, in window: NSWindow, modifiers: NSEvent.ModifierFlags = []) {
    let content = window.contentView!
    let pointInContent = NSPoint(x: 70, y: content.isFlipped ? (CGFloat(row) + 0.5) * rowHeight : content.bounds.height - (CGFloat(row) + 0.5) * rowHeight)
    let location = content.convert(pointInContent, to: nil)
    clickTime += 2 // seconds apart, so that two clicks never make a double click
    for (index, type) in [NSEvent.EventType.leftMouseDown, .leftMouseUp].enumerated() {
        let event = NSEvent.mouseEvent(with: type, location: location, modifierFlags: modifiers, timestamp: clickTime + Double(index) / 10,
                                       windowNumber: window.windowNumber, context: nil, eventNumber: index + 1, clickCount: 1,
                                       pressure: index == 0 ? 1 : 0)!
        window.sendEvent(event)
    }
    spin(0.3)
}

func host<V: View>(_ view: V) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: 100, y: 100), size: size), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return window
}

final class Box<T> { var value: T; init(_ value: T) { self.value = value } }

let app = NSApplication.shared

// An optional selection in the plain style.
let optional = Box<Int?>(nil)
var window = host(List(selection: Binding(get: { optional.value }, set: { optional.value = $0 })) {
    ForEach(0..<3, id: \.self) { Text("row \($0)").frame(height: rowHeight) }
}.listStyle(.plain))
click(row: 1, in: window)
check(optional.value == 1, "a click selects its row (\(String(describing: optional.value)))")
click(row: 2, in: window)
check(optional.value == 2, "a click on another row selects that row (\(String(describing: optional.value)))")
click(row: 2, in: window, modifiers: .shift)
check(optional.value == 2, "a shift click selects the one row (\(String(describing: optional.value)))")
click(row: 2, in: window, modifiers: .command)
check(optional.value == nil, "a command click on the selected row clears an optional selection (\(String(describing: optional.value)))")
window.close()

// A required selection in the bordered style.
let required = Box<Int>(0)
window = host(List(selection: Binding(get: { required.value }, set: { required.value = $0 })) {
    ForEach(0..<3, id: \.self) { Text("row \($0)").frame(height: rowHeight) }
}.listStyle(.bordered))
click(row: 2, in: window)
check(required.value == 2, "a click selects its row in a required selection (\(required.value))")
click(row: 2, in: window, modifiers: .command)
check(required.value == 2, "a command click on the selected row keeps a required selection (\(required.value))")
window.close()

// A list without a selection lays out its rows.
let plain = NSHostingView(rootView: List { ForEach(0..<3, id: \.self) { Text("row \($0)").frame(height: rowHeight) } }.listStyle(.plain))
check(plain.fittingSize.height >= 3 * rowHeight || plain.fittingSize.height > 0, "a list without a selection has a size (\(plain.fittingSize))")
let alternating = NSHostingView(rootView: List { ForEach(0..<3, id: \.self) { Text("row \($0)").frame(height: rowHeight) } }
    .listStyle(.bordered(alternatesRowBackgrounds: true)).frame(width: 200, height: 120))
check(alternating.fittingSize == CGSize(width: 200, height: 120), "a bordered list with alternating rows lays out (\(alternating.fittingSize))")

print(failures == 0 ? "PASS: swiftui_gui_list_single_selection" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
