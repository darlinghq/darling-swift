// Copyright (C) 2027 Lubos Dolezel
//
// A representable that shows the view of an NSHostingController, without the intrinsicContentSize sizing option, and
// asks the controller for its size: a change of the controller's content makes it be asked again, also with the view
// inside plain views, and nothing asks at rest. Not compared with macOS. Needs a window server (X11 or Wayland); run
// by run_swiftui_gui.sh.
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

final class Model: ObservableObject {
    @Published var height: CGFloat = 40
    var animates = false
}
final class Record {
    var asked = 0
    var view: NSView?
}
// Animatable, so that an animation evaluates the body with each height on the way.
struct Bar: View, Animatable {
    var height: CGFloat
    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }
    var body: some View { Color.red.frame(width: 120, height: height) }
}
struct Content: View {
    @ObservedObject var model: Model
    var body: some View {
        Bar(height: model.height).animation(model.animates ? .linear(duration: 1) : nil, value: model.height)
    }
}
struct Hosted: NSViewRepresentable {
    let model: Model
    let record: Record
    let wrappers: Int

    final class Coordinator {
        var controller: NSHostingController<Content>?
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> NSView {
        let controller = NSHostingController(rootView: Content(model: model))
        controller.sizingOptions = []
        context.coordinator.controller = controller
        // Optional here, not in the macOS SDK.
        var view = (controller.view as NSView?)!
        for _ in 0 ..< wrappers {
            let outer = NSView(frame: view.frame)
            view.autoresizingMask = [.width, .height]
            outer.addSubview(view)
            view = outer
        }
        record.view = view
        return view
    }
    func updateNSView(_ nsView: NSView, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSView, context: Context) -> CGSize? {
        record.asked += 1
        return context.coordinator.controller?.sizeThatFits(in: CGSize(width: 300, height: 1000))
    }
}

for wrappers in [0, 3] {
    let label = wrappers == 0 ? "directly" : "inside plain views"
    let model = Model()
    let record = Record()
    let window = NSWindow(contentRect: NSRect(x: 60, y: 60, width: 320, height: 320), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: VStack { Hosted(model: model, record: record, wrappers: wrappers) }
        .frame(width: 320, height: 320))
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    spin(1)
    func height() -> CGFloat { record.view?.frame.height ?? -1 }
    check(record.asked > 0 && height() == 40, "\(label): first size (asked \(record.asked), height \(height()))")

    var before = record.asked
    spin(1)
    check(record.asked == before, "\(label): not asked at rest (\(record.asked - before))")

    before = record.asked
    model.height = 90
    spin(0.5)
    check(record.asked > before && height() == 90, "\(label): a state change is followed (asked \(record.asked - before), height \(height()))")

    before = record.asked
    let start = Date()
    model.animates = true
    model.height = 200
    spin(1.5)
    let asks = record.asked - before
    // At most one for each 1/60 s of the animation, and one for its last step.
    check(asks > 10 && asks <= 63, "\(label): asks during an animation of 1 s (\(asks), \(-start.timeIntervalSinceNow) s)")
    check(height() == 200, "\(label): the last step is followed (height \(height()))")

    before = record.asked
    spin(1)
    check(record.asked == before, "\(label): at rest again (\(record.asked - before))")
    window.close()
}

if failures == 0 { print("PASS: swiftui_gui_hosting_size_change") }
exit(failures == 0 ? 0 : 1)
