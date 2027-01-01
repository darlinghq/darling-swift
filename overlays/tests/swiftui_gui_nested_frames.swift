// Copyright (C) 2026 Darling contributors
//
// Nested frames ask for the alignment guides of their content a bounded number of times, also when a dimension of the
// proposal is unspecified. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
_ = NSApplication.shared

var calls = 0
enum Marked: AlignmentID { static func defaultValue(in context: ViewDimensions) -> CGFloat { 0 } }
let alignment = Alignment(horizontal: HorizontalAlignment(Marked.self), vertical: .center)

let depth = 9
/// Frames of 101, 102 ... points around a view of 10 by 10 points, with or without a stack around each.
func nested(_ level: Int, stacks: Bool) -> AnyView {
    if level == 0 {
        return AnyView(Color.red.frame(width: 10, height: 10).alignmentGuide(alignment.horizontal) { _ in calls += 1; return 3 })
    }
    let frame = nested(level - 1, stacks: stacks).frame(width: 100 + CGFloat(level), alignment: alignment)
    return stacks ? AnyView(VStack(alignment: alignment.horizontal) { frame }) : AnyView(frame)
}

for stacks in [false, true] {
    for (name, horizontal, vertical) in [("both dimensions", false, false), ("no height", false, true), ("no dimension", true, true)] {
        calls = 0
        let content = nested(depth, stacks: stacks).fixedSize(horizontal: horizontal, vertical: vertical)
        let host = NSHostingView(rootView: content)
        host.frame = NSRect(x: 0, y: 0, width: 300, height: 300)
        host.layoutSubtreeIfNeeded()
        let label = "\(depth) frames\(stacks ? " in stacks" : ""), proposal with \(name)"
        check(calls > 0 && calls <= 10 * depth, "\(label): \(calls) calls of the guide")
        check(host.fittingSize == NSSize(width: 100 + depth, height: 10), "\(label): size \(host.fittingSize)")
    }
}
print(failures == 0 ? "PASS: swiftui_gui_nested_frames" : "FAIL: swiftui_gui_nested_frames")
exit(failures == 0 ? 0 : 1)
