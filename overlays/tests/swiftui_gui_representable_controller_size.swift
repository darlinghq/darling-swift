// Copyright (C) 2026 Darling contributors
//
// A view controller in an `NSViewControllerRepresentable` without `sizeThatFits`, whose view gets its size from constraints
// inside it, has the same ideal size as that view in an `NSViewRepresentable`. SwiftUI not compared with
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

final class Sized: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 100, height: 40) }
}
// 120 x 50: a view of 100 x 40 with a margin of 10 at the sides and 5 above and below.
func constrained() -> NSView {
    let view = NSView(), inner = Sized()
    inner.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(inner)
    NSLayoutConstraint.activate([
        inner.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
        view.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: 10),
        inner.topAnchor.constraint(equalTo: view.topAnchor, constant: 5),
        view.bottomAnchor.constraint(equalTo: inner.bottomAnchor, constant: 5),
    ])
    return view
}
final class Controller: NSViewController {
    override func loadView() { view = constrained() }
}
struct AsView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { constrained() }
    func updateNSView(_ view: NSView, context: Context) {}
}
struct AsController: NSViewControllerRepresentable {
    func makeNSViewController(context: Context) -> Controller { Controller() }
    func updateNSViewController(_ controller: Controller, context: Context) {}
}

final class Seen { var size = CGSize(width: -1, height: -1), count = 0 }
func size(_ view: some View) -> (CGSize, Int) {
    let seen = Seen()
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view.onGeometryChange(for: CGSize.self) { $0.size } action: {
        seen.size = $0
        seen.count += 1
    }.frame(width: 300, height: 300))
    window.makeKeyAndOrderFront(nil)
    run(0.5)
    let count = seen.count
    run(0.5)
    window.close()
    return (seen.size, seen.count - count)
}
let expected = CGSize(width: 120, height: 50)
let ideal = size(AsController().fixedSize()), large = size(AsController())
check(size(AsView().fixedSize()).0 == expected, "the view alone has the size of its constraints", size(AsView().fixedSize()).0)
check(ideal.0 == expected, "the controller has the same ideal size", ideal.0)
check(ideal.1 == 0, "it does not change any more after half a second", ideal.1)
check(large.0 == size(AsView()).0, "with more room it gets the size that the view gets", large.0)

print(failures == 0 ? "PASS: swiftui_gui_representable_controller_size" : "FAILED")
exit(failures == 0 ? 0 : 1)
