// Copyright (C) 2026 Darling contributors
//
// A hosted NSView that calls `invalidateIntrinsicContentSize()` is measured again, and the views around it move: with the
// size from the view, with the size from the representable's `sizeThatFits`, and for a hosting view and a hosting
// controller whose content changes. Several calls before the next update are one measurement. A call while the view is
// measured, or from `setFrameSize(_:)` for the same size, does not start another one. Not compared with macOS. Needs a
// window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

final class Plain: NSView {
    var height: CGFloat = 40 { didSet { invalidateIntrinsicContentSize() } }
    override var intrinsicContentSize: NSSize { NSSize(width: 100, height: height) }
}
struct Intrinsic: NSViewRepresentable {
    let view: Plain
    func makeNSView(context: Context) -> Plain { view }
    func updateNSView(_ view: Plain, context: Context) {}
}
final class Counter { var measured = 0, invalidates = false }
struct Fitting: NSViewRepresentable {
    let view: Plain, counter: Counter
    func makeNSView(context: Context) -> Plain { view }
    func updateNSView(_ view: Plain, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: Plain, context: Context) -> CGSize? {
        counter.measured += 1
        if counter.invalidates { nsView.invalidateIntrinsicContentSize() }
        return CGSize(width: 100, height: nsView.height)
    }
}
final class Restless: NSView {
    var asked = 0
    override var intrinsicContentSize: NSSize { asked += 1; return NSSize(width: 100, height: 40) }
    override func setFrameSize(_ size: NSSize) { super.setFrameSize(size); invalidateIntrinsicContentSize() }
}
struct Resting: NSViewRepresentable {
    let view: Restless
    func makeNSView(context: Context) -> Restless { view }
    func updateNSView(_ view: Restless, context: Context) {}
}
final class Model: ObservableObject { @Published var height: CGFloat = 40 }
struct Content: View {
    @ObservedObject var model: Model
    var body: some View { Color.red.frame(width: 100, height: model.height) }
}
struct Hosting: NSViewRepresentable {
    let model: Model
    func makeNSView(context: Context) -> NSHostingView<Content> { NSHostingView(rootView: Content(model: model)) }
    func updateNSView(_ view: NSHostingView<Content>, context: Context) {}
}
struct Controlling: NSViewControllerRepresentable {
    let model: Model
    func makeNSViewController(context: Context) -> NSHostingController<Content> { NSHostingController(rootView: Content(model: model)) }
    func updateNSViewController(_ controller: NSHostingController<Content>, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, nsViewController: NSHostingController<Content>, context: Context) -> CGSize? {
        nsViewController.sizeThatFits(in: CGSize(width: 100, height: CGFloat.greatestFiniteMagnitude))
    }
}

// Shows a view above a marker and returns the height that layout gives the view.
final class Below { var y: CGFloat = -1 }
func show(_ view: some View) -> (NSWindow, () -> CGFloat) {
    let below = Below()
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: VStack(spacing: 0) {
        view.fixedSize()
        Color.blue.onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { below.y = $0 }
    }.frame(width: 300, height: 300))
    window.makeKeyAndOrderFront(nil)
    run(0.5)
    let start = below.y
    return (window, { below.y - start + 40 })
}
func follows(_ name: String, _ view: some View, _ set: (CGFloat) -> Void) {
    let (window, height) = show(view)
    for size in [100, 60, 40] as [CGFloat] {
        set(size)
        run(0.3)
        check(height() == size, "\(name): layout follows to \(size)", height())
    }
    window.close()
}

let plain = Plain()
follows("intrinsic size", Intrinsic(view: plain)) { plain.height = $0 }
let first = Model()
follows("hosting view", Hosting(model: first)) { first.height = $0 }
let second = Model()
follows("hosting controller", Controlling(model: second)) { second.height = $0 }
let fitting = Plain(), counter = Counter()
follows("sizeThatFits", Fitting(view: fitting, counter: counter)) { fitting.height = $0 }

let many = Plain(), count = Counter(), (window, height) = show(Fitting(view: many, counter: count))
count.measured = 0
run(0.3)
check(count.measured == 0, "nothing is measured without a call", count.measured)
many.invalidateIntrinsicContentSize()
run(0.3)
let once = count.measured
check(once > 0, "a call has the view measured again", once)
count.measured = 0
for size in [70, 80, 90] as [CGFloat] { many.height = size }
run(0.3)
check(count.measured <= once && height() == 90, "several calls are one measurement", (count.measured, once, height()))
count.invalidates = true
count.measured = 0
many.height = 50
run(1)
check(count.measured <= once && height() == 50, "a call while measuring does not start another measurement", (count.measured, once, height()))
window.close()

let restless = Restless(), (other, _) = show(Resting(view: restless))
let asked = restless.asked
run(0.5)
check(restless.asked == asked, "a view that calls it whenever its frame is set comes to rest", restless.asked - asked)
other.close()

print(failures == 0 ? "PASS: swiftui_gui_representable_invalidate" : "FAILED")
exit(failures == 0 ? 0 : 1)
