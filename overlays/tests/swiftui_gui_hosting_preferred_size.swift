// Copyright (C) 2026 Darling contributors
//
// `NSHostingSizingOptions.preferredContentSize`: the preferred content size of a hosting controller is the ideal size of
// its content, and a window that shows the controller follows it when the content changes. The size settles at once, also
// when it is not a whole number of points. Without the option the window keeps its size, and a preferred size that the
// program sets stays. Not compared with macOS. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ ok: Bool, _ label: String, _ value: Any) {
    print(ok ? "ok:" : "FAIL:", label, ok ? "" : "\(value)")
    if !ok { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)
func run(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

final class Model: ObservableObject { @Published var height: CGFloat = 113 }
struct Content: View {
    @ObservedObject var model: Model
    var body: some View { Color.red.frame(width: 260, height: model.height) }
}
final class Controller: NSHostingController<Content> {
    var changes = 0
    override var preferredContentSize: NSSize {
        get { super.preferredContentSize }
        set { changes += 1; super.preferredContentSize = newValue }
    }
}
func show(_ model: Model, _ options: NSHostingSizingOptions) -> (NSWindow, Controller) {
    let controller = Controller(rootView: Content(model: model))
    controller.sizingOptions = options
    let window = NSWindow(contentViewController: controller)
    window.isReleasedWhenClosed = false
    window.makeKeyAndOrderFront(nil)
    run(0.5)
    return (window, controller)
}
func height(_ window: NSWindow) -> CGFloat { window.contentRect(forFrameRect: window.frame).height }

let model = Model(), (window, controller) = show(model, [.preferredContentSize])
check(height(window) == 113, "the window has the ideal size", window.frame)
let top = window.frame.maxY
for (size, points) in [(73, 73), (113, 113), (60.3, 60), (150, 150)] as [(CGFloat, CGFloat)] {
    let before = controller.changes
    model.height = size
    run(0.5)
    check(abs(height(window) - points) <= 1, "the window follows the content to \(size)", window.frame)
    check(window.frame.maxY == top, "the top edge stays at \(size)", window.frame)
    check(controller.changes == before + 1, "the size is set once for \(size)", controller.changes - before)
}
let settled = controller.changes
run(1)
check(controller.changes == settled, "no change without a change of the content", controller.changes - settled)

let still = Model(), (other, own) = show(still, [])
own.preferredContentSize = NSSize(width: 300, height: 200)
still.height = 73
run(0.5)
check(own.preferredContentSize == NSSize(width: 300, height: 200), "without the option the program's size stays", own.preferredContentSize)
check(height(other) == 200, "without the option the window has the program's size", other.frame)

print(failures == 0 ? "PASS: swiftui_gui_hosting_preferred_size" : "FAILED")
exit(failures == 0 ? 0 : 1)
