// Copyright (C) 2026 Darling contributors
//
// A keyframe animator in a hosted view advances by itself: a changed trigger plays the keyframes once, a trigger that changes
// meanwhile continues from the value in motion, and repeating keyframes run until they are switched off. Needs a window
// server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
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

struct Values {
    var opacity = 1.0
    var offset = 0.0
}

// Every value the content was made with, and every value the keyframes were asked for.
var seen: [Values] = []
var looped: [Double] = []
var starts: [Double] = []

final class Model: ObservableObject {
    @Published var trigger = 0
    @Published var repeating = false
}

struct Root: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack {
            Text("trigger")
                .keyframeAnimator(initialValue: Values(), trigger: model.trigger) { content, value in
                    let _ = seen.append(value)
                    content.opacity(value.opacity).offset(x: value.offset)
                } keyframes: { value in
                    let _ = starts.append(value.offset)
                    KeyframeTrack(\.opacity) {
                        LinearKeyframe(0.5, duration: 0.3)
                    }
                    KeyframeTrack(\.offset) {
                        CubicKeyframe(value.offset + 50, duration: 0.3)
                        SpringKeyframe(value.offset + 100, duration: 0.5)
                        MoveKeyframe(value.offset + 10)
                    }
                }
            KeyframeAnimator(initialValue: 0.0, repeating: model.repeating) { value in
                let _ = looped.append(value)
                Text("repeating").offset(x: value)
            } keyframes: { _ in
                MoveKeyframe(1.0)
                LinearKeyframe(20.0, duration: 0.4)
            }
        }
        .frame(width: 200, height: 80)
    }
}

let app = NSApplication.shared
let model = Model()
let hosting = NSHostingView(rootView: Root(model: model))
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(!seen.isEmpty && seen.allSatisfy { $0.opacity == 1 && $0.offset == 0 }, "the initial value is shown before the trigger changes")
check(starts.isEmpty, "the keyframes are not asked for before the trigger changes")
check(!looped.isEmpty && looped.allSatisfy { $0 == 1 }, "keyframes that do not repeat show their beginning")

for (label, start) in [("the first run", 0.0), ("a run after idling", 10.0)] {
    seen = []
    starts = []
    model.trigger += 1
    spin(2.0)
    check(starts == [start], "\(label) starts from \(start) (\(starts))")
    let moving = seen.filter { $0.offset > start + 0.5 && $0.offset < start + 99 }
    check(moving.count >= 5, "\(label) shows the values between the keyframes (\(moving.count))")
    check(seen.contains { $0.offset > start + 60 }, "\(label) reaches the spring keyframe")
    check(seen.last?.offset == start + 10 && seen.last?.opacity == 0.5, "\(label) stays at the end value (\(String(describing: seen.last)))")
    let count = seen.count
    spin(0.5)
    check(seen.count == count, "\(label) ends: the content is not updated any more")
}

seen = []
starts = []
model.trigger += 1
spin(0.2)
let before = seen.last?.offset ?? 0
model.trigger += 1
spin(2.0)
check(starts.count == 2 && starts[0] == 20 && starts[1] >= before && starts[1] < 70, "a run that is interrupted continues from its current value (\(starts), \(before) before)")
check(seen.last?.offset == starts.last! + 10, "the second run ends at its own end value (\(String(describing: seen.last)))")

looped = []
model.repeating = true
spin(2.0)
let restarts = zip(looped, looped.dropFirst()).filter { $1 < $0 }.count
check(restarts >= 3, "repeating keyframes start over (\(restarts) times)")
model.repeating = false
spin(0.5)
check(looped.last == 1, "keyframes that stop repeating return to their beginning (\(looped.last ?? -1))")
let count = looped.count
spin(0.5)
check(looped.count == count, "keyframes that stopped repeating are not updated any more")

print(failures == 0 ? "PASS: swiftui_gui_keyframes" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
