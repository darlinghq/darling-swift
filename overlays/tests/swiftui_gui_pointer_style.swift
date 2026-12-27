// Copyright (C) 2026 Darling contributors
//
// pointerStyle(_:) changes the cursor while the pointer is over the view, follows changes of the style and leaves clicks to the
// view. Moves the real pointer. Needs a window server (X11; skipped on Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
// Wayland does not let a program move the pointer.
if ProcessInfo.processInfo.environment["DARLING_APPKIT_BACKEND"] == "wayland" {
    print("ok: skipped on Wayland, where the pointer cannot be moved")
    print("PASS: swiftui_gui_pointer_style")
    exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)

func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

final class Model: ObservableObject {
    @Published var style: PointerStyle? = .link
    var taps = 0
}

struct Content: View {
    @ObservedObject var model: Model

    var body: some View {
        HStack(spacing: 0) {
            Color.red.frame(width: 100, height: 100)
                .onTapGesture { model.taps += 1 }
                .pointerStyle(model.style)
            Color.green.frame(width: 100, height: 100)
            // The style reaches the views inside; nil on one of them leaves it.
            HStack(spacing: 0) {
                Color.blue.frame(width: 50, height: 100)
                Color.yellow.frame(width: 50, height: 100).pointerStyle(nil)
            }
            .pointerStyle(.link)
        }
    }
}

let model = Model()
let window = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 300, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
let host = NSHostingView(rootView: Content(model: model))
host.sizingOptions = []
window.contentView = host

/// Moves the pointer to `x` and waits for the cursor.
func pointer(at x: CGFloat, shows cursor: NSCursor) -> Bool {
    let point = window.convertPoint(toScreen: host.convert(CGPoint(x: x, y: 50), to: nil))
    CGWarpMouseCursorPosition(CGPoint(x: point.x, y: NSScreen.screens[0].frame.maxY - point.y))
    spin(0.3)
    for _ in 0 ..< 20 where NSCursor.current != cursor { spin(0.1) }
    return NSCursor.current == cursor
}

func click(x: CGFloat) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        window.sendEvent(NSEvent.mouseEvent(
            with: type, location: host.convert(CGPoint(x: x, y: 50), to: nil), modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            eventNumber: 0, clickCount: 1, pressure: 1
        )!)
        spin(0.1)
    }
}

func run() {
    app.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    spin(1)
    check(window.isKeyWindow, "the window is key")

    check(pointer(at: 150, shows: .arrow), "the arrow shows over a view without a style")
    check(pointer(at: 50, shows: .pointingHand), "the pointing hand shows over the view with the link style")
    click(x: 50)
    check(model.taps == 1, "the view still gets clicks (\(model.taps))")
    check(pointer(at: 150, shows: .arrow), "the arrow is back outside the view")

    check(pointer(at: 225, shows: .pointingHand), "the style applies to the views inside")
    check(pointer(at: 275, shows: .pointingHand), "nil on an inner view keeps the style around it")

    model.style = nil
    spin(0.5)
    check(pointer(at: 50, shows: .arrow), "no style leaves the arrow")
    model.style = .link
    spin(0.5)
    check(pointer(at: 55, shows: .pointingHand), "a style set later applies")

    print(failures == 0 ? "PASS: swiftui_gui_pointer_style" : "FAILED: \(failures)")
    exit(failures == 0 ? 0 : 1)
}

Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { _ in run() }
app.run()
