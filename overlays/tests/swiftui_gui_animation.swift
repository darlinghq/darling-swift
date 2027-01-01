// Copyright (C) 2026 Lubos Dolezel
//
// An animation in a hosted view advances by itself: withAnimation shows values between the old and the new one, ends on
// the new one and runs its completion, also for a second animation started after the view has been idle. Needs a window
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

// Every value the animated modifier was evaluated with.
var seen: [Double] = []
var setTarget: ((Double, @escaping () -> Void) -> Void)?

struct Recorder: ViewModifier, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }
    func body(content: Content) -> some View {
        seen.append(value)
        return content.opacity(0.5 + value / 4)
    }
}

struct Root: View {
    @State var target = 0.0
    var body: some View {
        setTarget = { newValue, completion in
            withAnimation(.linear(duration: 0.5)) { target = newValue } completion: { completion() }
        }
        return Text("animated").modifier(Recorder(value: target)).frame(width: 200, height: 80)
    }
}

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)

for (label, target) in [("the first animation", 1.0), ("an animation after idling", 2.0)] {
    let start = target - 1.0
    seen = []
    var completions = 0
    setTarget?(target) { completions += 1 }
    spin(2.0)
    let between = seen.filter { $0 > start + 0.01 && $0 < target - 0.01 }
    check(between.count >= 3, "\(label) shows values between \(start) and \(target) (\(between.count))")
    check(seen.last == target, "\(label) ends on \(target) (\(seen.last ?? -1))")
    check(completions == 1, "\(label) runs its completion once (\(completions))")
    spin(1.0)
}

print(failures == 0 ? "PASS: swiftui_gui_animation" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
