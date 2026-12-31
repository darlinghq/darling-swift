// Copyright (C) 2026 Darling contributors
//
// A hosting view that constraints hold at the four edges of another view: its default sizing options (`minSize`,
// `intrinsicContentSize`, `maxSize`) give it constraints with the sizes of its content, so the window follows the content
// when that gets smaller or larger, and the top edge stays. Without the options for the minimum and the maximum the window
// only grows. Needs an AppKit whose -needsUpdateConstraints is still set inside -updateConstraints. Not compared with
// macOS. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

func show(_ model: Model, _ options: NSHostingSizingOptions?) -> (NSWindow, NSView) {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 300, width: 260, height: 113), styleMask: [.borderless],
                          backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 113)), view = NSHostingView(rootView: Content(model: model))
    if let options { view.sizingOptions = options }
    view.translatesAutoresizingMaskIntoConstraints = false
    window.contentView = container
    container.addSubview(view)
    NSLayoutConstraint.activate([
        view.topAnchor.constraint(equalTo: container.topAnchor), view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        view.leadingAnchor.constraint(equalTo: container.leadingAnchor), view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
    ])
    window.makeKeyAndOrderFront(nil)
    run(0.5)
    return (window, view)
}

let model = Model(), (window, view) = show(model, nil), top = window.frame.maxY
check(view.constraints.count == 4, "constraints for the minimum and the maximum", view.constraints)
for height in [73, 113, 60, 150] as [CGFloat] {
    model.height = height
    run(0.3)
    check(window.frame.height == height && view.frame.height == height, "the window follows the content to \(height)", (window.frame, view.frame))
    check(window.frame.maxY == top, "the top edge stays at \(height)", window.frame)
}

let growing = Model(), (other, _) = show(growing, [.intrinsicContentSize])
growing.height = 150
run(0.3)
check(other.frame.height == 150, "with the ideal size only, the window grows", other.frame)
growing.height = 73
run(0.3)
check(other.frame.height == 150, "with the ideal size only, the window does not shrink", other.frame)

print(failures == 0 ? "PASS: swiftui_gui_hosting_view_constraints" : "FAILED")
exit(failures == 0 ? 0 : 1)
