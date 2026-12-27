// Copyright (C) 2026 Darling contributors
//
// @AccessibilityFocusState is stored inline by the program that uses it, so its stored properties must be the ones the
// program was compiled for: a view with such states keeps its other states, the states follow an assistive technology, and
// views with them can come and go. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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
/// Runs the run loop until the condition holds, at most three seconds.
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { spin(0.05) } while !condition() && Date() < end
}
func show(_ view: some View) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view)
    window.makeKeyAndOrderFront(nil)
    return window
}

/// The state has neighbours on both sides, which a wrong size or a wrong field would damage.
struct Fields: View {
    let round: Int
    @State var before = "before"
    @AccessibilityFocusState var flag: Bool
    @State var between = "between"
    @AccessibilityFocusState var choice: String?
    @State var after = "after"

    var body: some View {
        seen = [before, between, after]
        read = (flag, choice)
        focus = { flag = $0; choice = $1 }
        return VStack {
            Color.red.frame(width: 40, height: 20).accessibilityLabel("Flag").accessibilityFocused($flag)
            ForEach(["a", "b"], id: \.self) { name in
                Color.red.frame(width: 40, height: 20).accessibilityLabel(name).accessibilityFocused($choice, equals: name)
            }
        }
    }
}
var seen: [String] = []
var read: (Bool, String?) = (true, "")
var focus: ((Bool, String?) -> Void)?

var next: ((Int) -> Void)?
struct Root: View {
    @State var round = 0
    var body: some View {
        next = { round = $0 }
        return VStack { if round % 3 != 2 { Fields(round: round).id(round) } }
    }
}

let window = show(Root())
settle { seen == ["before", "between", "after"] }
check(seen == ["before", "between", "after"], "the neighbours of the states keep their values")
check(read.0 == false && read.1 == nil, "nothing is focused at first")
focus?(true, nil)
settle { read.0 }
check(read.0 && read.1 == nil, "the Boolean state can be set")
focus?(false, "b")
settle { read.1 == "b" }
check(!read.0 && read.1 == "b", "the optional state can be set")
focus?(false, nil)
settle { read.1 == nil }
let elements = (window.contentView!.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityElementProtocol & NSObject }
check(elements.count == 3, "three elements: \(elements.count)")
if elements.count == 3 {
    (elements[0] as AnyObject).setAccessibilityFocused(true)
    settle { read.0 }
    check(read.0 && read.1 == nil, "an assistive technology that focuses the first element sets the Boolean state")
    (elements[1] as AnyObject).setAccessibilityFocused(true)
    settle { read.1 == "a" }
    check(!read.0 && read.1 == "a", "and the second one the optional state")
}
for round in 1...30 {
    seen = []
    next?(round)
    if round % 3 == 2 { spin(0.02) } else { settle { !seen.isEmpty } }
}
check(seen == ["before", "between", "after"] && !read.0 && read.1 == nil, "views that come and go start with fresh states")

print(failures == 0 ? "PASS: swiftui_gui_accessibility_focus_state" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
