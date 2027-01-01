// Copyright (C) 2026 Lubos Dolezel
//
// Stepper with a value and a range: each click steps the value and keeps it in the range. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)

func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
/// Runs the run loop until the condition holds, at most three seconds.
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { spin(0.05) } while !condition() && Date() < end
}
func find<T>(_ type: T.Type, in view: NSView) -> T? {
    (view as? T) ?? view.subviews.lazy.compactMap { find(type, in: $0) }.first
}
/// Hosts a view in a window of the given size.
func host<Content: View>(_ content: Content, width: CGFloat = 200, height: CGFloat = 200) -> (NSWindow, NSHostingView<Content>) {
    let frame = NSRect(x: 100, y: 100, width: width, height: height)
    let hosting = NSHostingView(rootView: content)
    let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    hosting.layoutSubtreeIfNeeded()
    return (window, hosting)
}

/// A view that shows where SwiftUI put it and what it last gave it.
final class ProbeView: NSView { var id = 0 }
struct Probe: NSViewRepresentable {
    let id: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.id = id }
}
func probes(in view: NSView) -> [Int: ProbeView] {
    var found: [Int: ProbeView] = [:]
    func visit(_ view: NSView) {
        if let probe = view as? ProbeView { found[probe.id] = probe }
        view.subviews.forEach(visit)
    }
    visit(view)
    return found
}

final class Model<V: Strideable> {
    var value: V
    let bounds: ClosedRange<V>
    var editing: [Bool] = []
    init(_ value: V, in bounds: ClosedRange<V>) { self.value = value; self.bounds = bounds }
    /// The control of a hosting view made for the current value.
    func show(step: V.Stride = 1) -> (NSView, NSStepper) {
        let hosting = NSHostingView(rootView: Stepper("Count",
            value: Binding(get: { self.value }, set: { self.value = $0 }), in: bounds, step: step,
            onEditingChanged: { self.editing.append($0) }))
        hosting.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
        hosting.layoutSubtreeIfNeeded()
        return (hosting, find(NSStepper.self, in: hosting)!)
    }
    func click(up: Bool, step: V.Stride = 1) { press(show(step: step), up: up) }
}
/// A click on one half of the control; a disabled half does nothing.
func press(_ shown: (NSView, NSStepper), up: Bool) {
    let control = shown.1
    let changed = up ? control.maxValue : control.minValue
    guard changed != 0 else { return }
    control.doubleValue = changed
    control.sendAction(control.action, to: control.target)
}

let model = Model(4, in: 0 ... 10)
model.click(up: true)
check(model.value == 5, "a click steps up")
model.click(up: false, step: 3)
check(model.value == 2, "and down by the step")
check(model.editing == [true, false, true, false], "onEditingChanged runs around each change")

let ends = Model(9, in: 0 ... 10)
ends.click(up: true, step: 5)
check(ends.value == 10, "a step stops at the end of the range")
ends.click(up: true)
check(ends.value == 10 && ends.editing == [true, false], "nothing is offered beyond it")
ends.click(up: false, step: 20)
check(ends.value == 0, "and at the other end")

let zero = Model(UInt(0), in: 0 ... 10)
zero.click(up: true)
check(zero.value == 1, "an unsigned value at zero")
let full = Model(UInt8(255), in: 0 ... 255)
full.click(up: false)
check(full.value == 254, "a value at the end of its type")
let small = Model(UInt(3), in: 0 ... 10)
small.click(up: false, step: 5)
check(small.value == 0, "a step below zero of an unsigned value")

let unsigned = Model(UInt(0), in: 0 ... UInt.max)
unsigned.click(up: true)
check(unsigned.value == 1, "a range wider than the step type, unsigned")
let signed = Model(Int.max, in: Int.min ... Int.max)
signed.click(up: false)
check(signed.value == Int.max - 1, "a range wider than the step type, signed")

let later = Model(4, in: 0 ... 10)
let fixture = later.show()
press(fixture, up: true)
press(fixture, up: true)
check(later.value == 6, "a click starts from the value at that time")
later.value = 10
press(fixture, up: true)
check(later.value == 10, "also at the end")

let above = Model(20, in: 0 ... 10)
above.click(up: true)
check(above.value == 20, "a value above the range does not go further up")
above.click(up: false)
check(above.value == 10, "but comes back")
let below = Model(-5, in: 0 ... 10)
below.click(up: true)
check(below.value == 0, "a value below the range comes back")

print(failures == 0 ? "PASS: swiftui_gui_stepper_range" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
