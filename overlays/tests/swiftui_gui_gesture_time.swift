// Copyright (C) 2026 Lubos Dolezel
//
// Gestures in a hosted view are timed by their events' clock: a button still takes a click after the view has been
// idle for longer than a tap may last. The events are sent by the test itself. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

var clicks = 0

struct Root: View {
    var body: some View {
        Button("Press me") { clicks += 1 }.frame(width: 200, height: 80)
    }
}

let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root())
window.makeKeyAndOrderFront(nil)
spin(1.0)

var timebase = mach_timebase_info_data_t()
mach_timebase_info(&timebase)

var eventNumber = 0
func mouse(_ type: NSEvent.EventType, _ location: NSPoint) {
    eventNumber += 1
    window.sendEvent(NSEvent.mouseEvent(with: type, location: location, modifierFlags: [],
        timestamp: Double(mach_absolute_time()) * Double(timebase.numer) / Double(timebase.denom) / 1e9, windowNumber: window.windowNumber, context: nil,
        eventNumber: eventNumber, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)!)
}

let button = NSPoint(x: 100, y: 40)

for (label, idle) in [("a click", 0.0), ("a click after idling", 2.0), ("another click after idling", 2.0)] {
    spin(idle)
    let before = clicks
    mouse(.leftMouseDown, button)
    spin(0.3)
    mouse(.leftMouseUp, button)
    spin(0.5)
    check(clicks == before + 1, "\(label) runs the button's action once (\(clicks - before))")
}

print(failures == 0 ? "PASS: swiftui_gui_gesture_time" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
