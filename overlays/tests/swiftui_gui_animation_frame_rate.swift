// Copyright (C) 2026 Darling contributors
//
// The time that a view takes to make a frame of an animation does not delay the next frame, as long as it fits between two frames, and
// there is one frame in each 1/60 s.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import QuartzCore
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

nonisolated(unsafe) var frames: [(at: Double, end: Double, width: Double)] = []

// Takes 8 of the 16.7 ms that there are at 60 frames per second.
struct Slow: View, Animatable {
    var width: Double
    var animatableData: Double {
        get { width }
        set { width = newValue }
    }

    var body: some View {
        let start = CACurrentMediaTime()
        while CACurrentMediaTime() - start < 0.008 {}
        frames.append((start, CACurrentMediaTime(), width))
        return Color.blue.frame(width: width, height: 20)
    }
}

final class Model: ObservableObject {
    @Published var width = 20.0
}

struct Content: View {
    @ObservedObject var model: Model
    var body: some View {
        Slow(width: model.width).frame(width: 240, height: 40)
    }
}

// The event loop of an application.
func pump(_ seconds: Double) {
    let end = Date(timeIntervalSinceNow: seconds)
    while Date() < end {
        autoreleasepool {
            if let event = NSApp.nextEvent(matchingMask: -1, until: Date(timeIntervalSinceNow: 0.005), inMode: .default, dequeue: true) {
                NSApp.sendEvent(event)
            }
        }
    }
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)
let model = Model()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Content(model: model))
window.makeKeyAndOrderFront(nil)
pump(0.5)

frames = []
withAnimation(.linear(duration: 2)) { model.width = 220 }
pump(2.5)

// From the end of the work for one width to the next one that is different.
var pauses: [Double] = []
var last = frames.first ?? (0, 0, 0)
for frame in frames where frame.width != last.width {
    pauses.append((frame.at - last.end) * 1000)
    last = frame
}
check(last.width == 220, "the animation reaches its end (\(last.width))")
check(pauses.count > 20, "it has frames (\(pauses.count))")
// A frame that waits for 1/60 s after the work never has a shorter pause, on any machine. When the work does not count, the pause is
// 8.7 ms, and on a busy machine some are longer.
let short = pauses.filter { $0 < 1000.0 / 60 }.count
check(short * 4 > pauses.count, "\(short) of \(pauses.count) pauses after the work are shorter than 1/60 s")
// The frames are at multiples of 1/60 s, so none has another one right behind it; a late one can on a busy machine.
var slots: [Int: Int] = [:]
for frame in frames { slots[Int(frame.at * 60), default: 0] += 1 }
let twice = slots.values.filter { $0 > 1 }.count
check(twice * 20 <= frames.count, "at most a twentieth of the frames is in the same 1/60 s as another one (\(twice))")

print(failures == 0 ? "PASS: swiftui_gui_animation_frame_rate" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
