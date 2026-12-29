// Copyright (C) 2026 Darling contributors
//
// displayScale of a hosting view: the scale of its window, also after the scale changed or the view moved to another
// window. The image renderer keeps the scale that its caller set. Not compared with macOS. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

var seen: [String: CGFloat] = [:]
struct Scale: View {
    @Environment(\.displayScale) private var scale
    let name: String
    var body: some View {
        seen[name] = scale
        return Color.red.frame(width: 20, height: 20)
    }
}
struct Hosted: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { NSHostingView(rootView: Scale(name: "nested")) }
    func updateNSView(_ view: NSView, context: Context) {}
}

// A window on a screen with the scale, whatever the screen of the test has
final class ScaledWindow: NSWindow {
    var scale: CGFloat = 2
    override var backingScaleFactor: CGFloat { scale }
}
@MainActor func window(_ scale: CGFloat) -> ScaledWindow {
    let window = ScaledWindow(
        contentRect: NSRect(x: 50, y: 50, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.scale = scale
    return window
}
@MainActor func settle() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5)) }

MainActor.assumeIsolated {
    NSApplication.shared.setActivationPolicy(.regular)
    let first = window(2)
    let view = NSHostingView(rootView: VStack {
        Scale(name: "view")
        Scale(name: "own").environment(\.displayScale, 5)
        Hosted()
    })
    first.contentView = view
    first.orderFront(nil)
    settle()
    check(seen["view"] == 2, "the scale of the window: \(seen["view"] ?? 0)")
    check(seen["own"] == 5, "a scale set in the content: \(seen["own"] ?? 0)")
    check(seen["nested"] == 2, "a hosting view in a hosting view: \(seen["nested"] ?? 0)")

    first.scale = 3
    view.viewDidChangeBackingProperties()
    settle()
    check(seen["view"] == 3, "the scale changed: \(seen["view"] ?? 0)")

    let second = window(1)
    first.contentView = nil
    second.contentView = view
    second.orderFront(nil)
    settle()
    check(seen["view"] == 1, "moved to a window with scale 1: \(seen["view"] ?? 0)")

    let renderer = ImageRenderer(content: Scale(name: "image"))
    renderer.scale = 4
    let image = renderer.cgImage
    check(seen["image"] == 4 && image?.width == 80, "the image renderer: \(seen["image"] ?? 0), \(image?.width ?? 0) pixels")

    print(failures == 0 ? "PASS: swiftui_gui_display_scale" : "FAIL")
    exit(failures == 0 ? 0 : 1)
}
