// Copyright (C) 2026 Darling contributors
//
// Gestures that the first event does not settle: two taps, and a drag of some distance. A tap that no second one follows
// in time does not take the next two with it. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

var hits: [String: Int] = [:]
func hit(_ name: String) { hits[name, default: 0] += 1 }

/// Rows of 200 by 40 points, from the top.
struct Content: View {
    var body: some View {
        VStack(spacing: 0) {
            Color.red.frame(width: 200, height: 40).gesture(TapGesture(count: 2).onEnded { hit("double") })
            Color.green.frame(width: 200, height: 40)
                .gesture(DragGesture(minimumDistance: 10).onChanged { _ in hit("drag") }.onEnded { _ in hit("drop") })
        }
    }
}
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
let host = NSHostingView(rootView: Content())
window.contentView = host
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
spin(1)

func mouse(_ type: NSEvent.EventType, _ x: CGFloat, _ row: Int, clicks: Int = 1) {
    app.sendEvent(NSEvent.mouseEvent(
        with: type, location: NSPoint(x: x, y: 80 - CGFloat(row) * 40 - 20), modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
        eventNumber: 0, clickCount: clicks, pressure: 1
    )!)
    spin(0.02)
}
func click(_ row: Int, clicks: Int = 1) {
    mouse(.leftMouseDown, 100, row, clicks: clicks)
    mouse(.leftMouseUp, 100, row, clicks: clicks)
}

click(0)
spin(0.6)
check(hits["double"] == nil, "one tap is not two")
click(0)
click(0, clicks: 2)
check(hits["double"] == 1, "two taps, after one that was not followed in time")

mouse(.leftMouseDown, 50, 1)
mouse(.leftMouseDragged, 55, 1)
check(hits["drag"] == nil, "a drag below the minimum distance")
mouse(.leftMouseDragged, 90, 1)
mouse(.leftMouseUp, 90, 1)
check(hits["drag"] ?? 0 > 0 && hits["drop"] == 1, "a drag beyond the minimum distance")

print(failures == 0 ? "PASS: swiftui_gui_pending_gestures" : "FAILED")
exit(failures == 0 ? 0 : 1)
