// Copyright (C) 2026 Darling contributors
//
// An endless animation goes on when something else in the window changes the smallest size of the content, and the window
// follows that change. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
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

// The animated values that views were made with.
var frames = Set<Double>()

// Not a view of its own: the body of a view runs on the main thread, and what an animation changes without one need not.
func shown(_ value: Double) -> some View {
    frames.insert(value)
    return Color.blue.frame(width: 60, height: 20).opacity(value)
}

enum Moving: String, CaseIterable {
    case keyframes, timeline
}

final class Model: ObservableObject {
    @Published var changes = 0
}

struct Content: View {
    @ObservedObject var model: Model
    let moving: Moving

    var body: some View {
        switch moving {
        case .keyframes: sized(KeyframeAnimator(initialValue: 0.2, repeating: true) { shown($0) } keyframes: { _ in
                LinearKeyframe(1.0, duration: 0.5)
                LinearKeyframe(0.2, duration: 0.5)
            })
        case .timeline: sized(TimelineView(.animation) { shown(0.5 + 0.5 * sin($0.date.timeIntervalSinceReferenceDate * 6)) })
        }
    }

    func sized(_ content: some View) -> some View {
        content.frame(minWidth: 200, maxWidth: .infinity, minHeight: 60 + 20 * CGFloat(model.changes), maxHeight: .infinity, alignment: .topLeading)
    }
}

// Whether the animation comes to several new values.
func goesOn() -> Bool {
    frames.removeAll()
    let end = Date(timeIntervalSinceNow: 5)
    while frames.count < 4, Date() < end { spin(0.02) }
    return frames.count >= 4
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)

for moving in Moving.allCases {
    // The first change of a window is the one that meets the animation between two frames, by chance: use several windows.
    var going = 0, sized = 0
    for _ in 0..<10 {
        let model = Model()
        let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 60), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Content(model: model, moving: moving))
        window.makeKeyAndOrderFront(nil)
        spin(0.7)
        model.changes = 1
        spin(0.2)
        if goesOn() { going += 1 }
        if window.contentRect(forFrameRect: window.frame).height == 80 { sized += 1 }
        window.close()
    }
    check(going == 10, "\(moving): goes on after the change (\(going) of 10 windows)")
    check(sized == 10, "\(moving): the window has the new smallest height (\(sized) of 10 windows)")
}

print(failures == 0 ? "PASS: swiftui_gui_animation_beside_changes" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
