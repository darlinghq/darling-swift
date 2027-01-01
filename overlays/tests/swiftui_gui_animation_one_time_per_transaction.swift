// Copyright (C) 2026 Darling contributors
//
// While AppKit lays out a window several times in one transaction, an animation shows one moment. Here an animated height in a nested
// hosting view changes the size of the window, which makes AppKit lay out again.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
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

// The values that the animation showed, for each transaction.
var transactions: [[Double]] = []

func record(_ value: Double) {
    let key = "NestedHostTestSeen"
    if CATransaction.value(forKey: key) == nil {
        CATransaction.setValue(true, forKey: key)
        transactions.append([])
    }
    transactions[transactions.count - 1].append(value)
}

struct Nested: NSViewRepresentable {
    let value: Double

    var content: AnyView { AnyView(Color.green.frame(width: 80, height: 20 + 10 * value)) }

    func makeNSView(context: Context) -> NSHostingView<AnyView> { NSHostingView(rootView: content) }
    func updateNSView(_ view: NSHostingView<AnyView>, context: Context) { view.rootView = content }
}

struct Shown: View {
    let value: Double

    var body: some View {
        record(value)
        return Nested(value: value)
    }
}

final class Model: ObservableObject {
    @Published var runs = 0
}

struct Content: View {
    @ObservedObject var model: Model

    var body: some View {
        KeyframeAnimator(initialValue: 0.0, trigger: model.runs) {
            Shown(value: $0)
        } keyframes: { _ in
            LinearKeyframe(1.0, duration: 1)
        }
        .padding(8)
    }
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)

let model = Model()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 240, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Content(model: model))
window.makeKeyAndOrderFront(nil)
spin(1)

transactions = []
model.runs = 1
spin(2)
let moments = transactions.map { Set($0).count }
check(moments.allSatisfy { $0 == 1 }, "one moment in each transaction (at most \(moments.max() ?? 0))")
check(moments.count >= 5, "the animation has frames (\(moments.count) transactions)")
let values = transactions.flatMap { $0 }
check(zip(values, values.dropFirst()).allSatisfy { $0 <= $1 }, "it never goes back")
check(values.last == 1, "it reaches its end (\(values.last ?? -1))")

transactions = []
spin(0.5)
check(transactions.isEmpty, "nothing is laid out after its end (\(transactions.count) transactions)")

print(failures == 0 ? "PASS: swiftui_gui_animation_one_time_per_transaction" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
