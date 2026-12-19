// Copyright (C) 2026 Lubos Dolezel
//
// Typed Environment values (Environment(Type.self), View.environment(_:) for an Observable object) of SwiftUI: a hosted view reads an
// observable object from the environment, is evaluated again when a property it read changes, and sees nil for an optional that no
// ancestor provided. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui). The same file
// compiles and passes with Apple's SwiftUI on a Mac; the expected values are what macOS answers.
import AppKit
import Observation
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

final class Counter: Observable {
    private let registrar = ObservationRegistrar()
    private var stored = 0
    var other = 0

    var count: Int {
        get {
            registrar.access(self, keyPath: \.count)
            return stored
        }
        set {
            registrar.withMutation(of: self, keyPath: \.count) {
                stored = newValue
            }
        }
    }
}

var seen: [Int] = []
struct Reader: View {
    @Environment(Counter.self) var counter
    var body: some View {
        seen.append(counter.count)
        return Text("count \(counter.count)")
    }
}

var optionalSeen: [Bool] = []
struct OptionalReader: View {
    @Environment(Counter.self) var counter: Counter?
    var body: some View {
        optionalSeen.append(counter != nil)
        return Text("optional")
    }
}

let model = Counter()
_ = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: VStack { Reader().environment(model); OptionalReader(); OptionalReader().environment(model) })
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)

check(seen.first == 0, "the view reads the object that was put in the environment (\(seen))")
check(optionalSeen.contains(false) && optionalSeen.contains(true), "an optional is nil without an object and set with one (\(optionalSeen))")

let before = seen.count
model.count = 5
spin(1.0)
check(seen.count > before && seen.last == 5, "a change of a property the body read evaluates it again (\(seen))")

let afterCount = seen.count
model.other = 9
spin(0.5)
check(seen.count == afterCount, "a change of a property the body did not read does not (\(seen.count) -> \(afterCount))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_observation" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
