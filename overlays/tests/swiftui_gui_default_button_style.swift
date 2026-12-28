// Copyright (C) 2026 Darling contributors
//
// The automatic button style makes a button look as it does without a style, also inside another style, and the button still
// runs its action. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

struct Wide: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.padding(30) }
}

/// Puts a margin around the button of the next style.
struct Margin: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Button(configuration).padding(10) }
}

func button(_ action: @escaping () -> Void = {}) -> some View {
    Button(action: action) { Color.red.frame(width: 40, height: 20) }
}

func size(_ view: some View) -> CGSize {
    NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 400, height: 200))
}

func clicks(_ content: (@escaping () -> Void) -> some View) -> Int {
    var count = 0
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: content { count += 1 })
    host.sizingOptions = []
    window.contentView = host
    window.makeKeyAndOrderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        window.sendEvent(NSEvent.mouseEvent(
            with: type, location: CGPoint(x: 100, y: 50), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    window.close()
    return count
}

let plain = size(button())
check(size(button().buttonStyle(Wide())) == CGSize(width: 100, height: 80), "the outer style of the next checks is visible")
check(size(button().buttonStyle(.automatic)) == plain, "the size is that of a button without a style (\(plain))")
check(size(button().buttonStyle(DefaultButtonStyle())) == plain, "the same with the initializer")
check(size(button().buttonStyle(.automatic).buttonStyle(Wide())) == plain, "a style around it does not apply")
check(size(button().buttonStyle(Margin()).buttonStyle(.automatic).buttonStyle(Wide())) == CGSize(width: plain.width + 20, height: plain.height + 20),
      "a button that another style makes gets it")
let group = size(ControlGroup { button() }.controlGroupStyle(.navigation))
check(size(ControlGroup { button().buttonStyle(.automatic) }.controlGroupStyle(.navigation)) == group, "a button in a control group keeps the look of the group (\(group))")

check(clicks { button($0).buttonStyle(.automatic) } == 1, "a click runs the action")
check(clicks { button($0).buttonStyle(.automatic).disabled(true) } == 0, "a disabled button does nothing")

print(failures == 0 ? "PASS: swiftui_gui_default_button_style" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
