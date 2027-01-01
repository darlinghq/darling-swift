// Copyright (C) 2026 Darling contributors
//
// animation(_:value:) animates a change of its value at once and at the usual speed, and nothing that changes later.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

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
    @Published var animated: CGFloat = 100
    @Published var plain: CGFloat = 0
}

struct Content: View {
    @ObservedObject var model: Model
    let animation: Animation

    // The padding makes the hosting view follow the width, so that a change of the size comes in more than one layout.
    var body: some View {
        Color.white.frame(width: model.animated + model.plain, height: 30)
            .background(Behind())
            .animation(animation, value: model.animated)
            .padding(40)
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

    widths = []
    let start = Date()
    model.animated = 200
    spin(2.5)
    let half = widths.first { $0.width > 150 }.map { $0.time.timeIntervalSince(start) } ?? .infinity
    check(half < 0.5, "\(name): half of the way is done in time (\(half) s)")
    check(widths.contains { $0.width > 105 && $0.width < 195 }, "\(name): the change is animated")
    check(widths.allSatisfy { $0.width < 210 }, "\(name): the width stays near its new value (at most \(widths.map(\.width).max() ?? 0))")

    widths = []
    model.plain = 100
    spin(1)
    let between = widths.filter { $0.width > 201 && $0.width < 299 }
    check(between.isEmpty, "\(name): a later change without an animation is not animated (\(between.count) widths between)")
    check(widths.last?.width == 300, "\(name): the later change is there")
    window.close()
}

print(failures == 0 ? "PASS: swiftui_gui_animation_ends_with_change" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
