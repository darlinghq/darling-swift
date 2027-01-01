// Copyright (C) 2026 Darling contributors
//
// A layout of an NSHostingView clears its `needsLayout`, as that of any other view does (overrides have to call `super`),
// so a layout pass that another view asked for leaves it alone. Changes of its content, its size and an animation still
// lay it out. Not compared with macOS. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

final class Model: ObservableObject { @Published var height: CGFloat = 20 }
struct Content: View {
    @ObservedObject var model: Model
    var body: some View { Color.red.frame(height: model.height) }
}
nonisolated(unsafe) var hostingLayouts = 0, neighbourLayouts = 0
final class Hosting: NSHostingView<Content> {
    override func layout() {
        hostingLayouts += 1
        super.layout()
    }
}
final class Neighbour: NSView {
    override func layout() {
        super.layout()
        neighbourLayouts += 1
    }
}

let model = Model()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let container = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 300))
let hosting = Hosting(rootView: Content(model: model))
let neighbour = Neighbour(frame: NSRect(x: 0, y: 200, width: 50, height: 50))
hosting.sizingOptions = []
hosting.frame = NSRect(x: 0, y: 0, width: 100, height: 100)
container.addSubview(hosting)
container.addSubview(neighbour)
window.contentView = container
window.makeKeyAndOrderFront(nil)
run(1)
check(hostingLayouts > 0, "the view is laid out when the window is shown", hostingLayouts)
check(!hosting.needsLayout, "then it needs no layout", hosting.needsLayout)

func layouts(_ change: () -> Void, for seconds: Double = 0.5) -> Int {
    hostingLayouts = 0
    change()
    run(seconds)
    return hostingLayouts
}
neighbourLayouts = 0
let passes = layouts {
    for _ in 0..<10 {
        neighbour.needsLayout = true
        run(0.05)
    }
}
check(neighbourLayouts == 10, "another view is laid out 10 times", neighbourLayouts)
check(passes == 0, "the hosting view is not laid out with it", passes)
let changed = layouts { model.height = 40 }
check(changed > 0, "a change of the content lays it out", changed)
let resized = layouts { hosting.setFrameSize(NSSize(width: 120, height: 100)) }
check(resized > 0, "a new size lays it out", resized)
let animated = layouts({ withAnimation(.linear(duration: 0.5)) { model.height = 80 } }, for: 1)
check(animated >= 5, "an animation lays it out for its steps", animated)
check(!hosting.needsLayout, "at the end it needs no layout", hosting.needsLayout)

print(failures == 0 ? "PASS: swiftui_gui_hosting_view_laid_out_once" : "FAILED")
exit(failures == 0 ? 0 : 1)
