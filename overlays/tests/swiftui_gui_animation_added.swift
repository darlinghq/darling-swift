// Copyright (C) 2026 Lubos Dolezel
//
// An animation added to one that has not had its first frame, as when a hosting view follows the size of its content,
// starts with it: after a pause the change still moves at once, and the value stays near its target. Needs a window
// server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

var widths: [(time: Date, width: CGFloat)] = []

final class Measured: NSView {
    override func setFrameSize(_ size: NSSize) {
        guard size.width < 2000 else {
            // End here: a window of that size could need all of the memory.
            print("FAIL: the view became \(size.width) wide")
            exit(1)
        }
        widths.append((Date(), size.width))
        super.setFrameSize(size)
    }
}
struct Behind: NSViewRepresentable {
    func makeNSView(context: Context) -> Measured { Measured() }
    func updateNSView(_ view: Measured, context: Context) {}
}
final class Model: ObservableObject {
    @Published var width: CGFloat = 100
}
struct Content: View {
    @ObservedObject var model: Model
    let animation: Animation
    var body: some View {
        Color.white.frame(width: model.width, height: 30)
            .background(Behind())
            .padding(40)
            .transaction { $0.animation = animation }
    }
}

let animations: [(name: String, animation: Animation)] = [
    ("linear", .linear(duration: 0.25)),
    ("smooth", .smooth(duration: 0.25)),
    ("spring", .spring(response: 0.25, dampingFraction: 0.8)),
    ("interpolating spring", .interpolatingSpring(stiffness: 300, damping: 25)),
]

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)

for (name, animation) in animations {
    let model = Model()
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 600, height: 110), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: Content(model: model, animation: animation))
    window.makeKeyAndOrderFront(nil)
    spin(1)
    for target in [200, 100, 200] as [CGFloat] {
        widths = []
        let start = Date()
        model.width = target
        spin(1.5)
        let half = widths.first { abs($0.width - target) < 50 }.map { $0.time.timeIntervalSince(start) } ?? .infinity
        check(half < 0.5, "\(name) to \(target): half of the way is done in time (\(half) s)")
        check(widths.allSatisfy { $0.width > 80 && $0.width < 220 }, "\(name) to \(target): the width stays in range (\(widths.map(\.width).min() ?? 0) to \(widths.map(\.width).max() ?? 0))")
    }
    window.close()
}

print(failures == 0 ? "PASS: swiftui_gui_animation_added" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
