// Copyright (C) 2026 Lubos Dolezel
//
// Changing a view's .id() replaces the view with a new one that starts with fresh @State, and views that read an
// @Observable model inside the replaced content keep following it. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
import AppKit
import Observation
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
/// Runs the run loop until the condition holds, at most three seconds.
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { spin(0.05) } while !condition() && Date() < end
}

/// A view that shows what SwiftUI last gave it.
final class ProbeView: NSView { var value = -1 }
struct Probe: NSViewRepresentable {
    let value: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.value = value }
}
func probe(in view: NSView) -> ProbeView? {
    (view as? ProbeView) ?? view.subviews.lazy.compactMap { probe(in: $0) }.first
}

@Observable final class Model { var value = 0 }
let model = Model()

/// Content with state of its own, which reads the model too.
var bumpInner: (() -> Void)?
struct Inner: View {
    let identity: Int
    @State var count = 0
    var body: some View {
        bumpInner = { count += 1 }
        return Probe(value: identity * 1000 + count * 100 + model.value).frame(width: 40, height: 30)
    }
}

var setIdentity: ((Int) -> Void)?
struct Root: View {
    @State var identity = 1
    var body: some View {
        setIdentity = { identity = $0 }
        return Inner(identity: identity).id(identity)
    }
}

let hosting = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(0.3)
hosting.layoutSubtreeIfNeeded()
func shown() -> Int { probe(in: hosting)?.value ?? -1 }

settle { shown() == 1000 }
check(shown() == 1000, "the first identity shows its content")
bumpInner?()
settle { shown() == 1100 }
check(shown() == 1100, "its state changes")
setIdentity?(2)
settle { shown() == 2000 }
check(shown() == 2000, "a new identity starts with fresh state")
model.value = 7
settle { shown() == 2007 }
check(shown() == 2007, "the new content follows the model")
bumpInner?()
settle { shown() == 2107 }
check(shown() == 2107, "and its own state")
for identity in 3...12 {
    setIdentity?(identity)
    settle { shown() == identity * 1000 + 7 }
}
check(shown() == 12007, "many identity changes in a row")
model.value = 8
settle { shown() == 12008 }
check(shown() == 12008, "the last content still follows the model")

print(failures == 0 ? "PASS: swiftui_gui_identity_change" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
