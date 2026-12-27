// Copyright (C) 2026 Darling contributors
//
// A stack passes the alignment guides of its views on in its own coordinates, so stacks can line up views inside other stacks.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared

extension HorizontalAlignment {
    enum Second: AlignmentID { static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.leading] } }
    static let second = HorizontalAlignment(Second.self)
}

func size(_ view: some View) -> CGSize {
    NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 400, height: 400))
}
func box(_ width: CGFloat, _ height: CGFloat) -> some View { Color.red.frame(width: width, height: height) }
func row(_ first: CGFloat, _ second: CGFloat) -> some View {
    HStack(spacing: 5) {
        box(first, 10)
        box(second, 10).alignmentGuide(.second) { $0[.leading] }
    }
}

// The second views start at 65 in both rows: 65 + 100.
let rows = size(VStack(alignment: .second, spacing: 0) { row(60, 20); row(10, 100) })
check(rows == CGSize(width: 165, height: 20), "the second views of two rows start together (\(rows))")

// The last baseline of the column is 35 from its top and the first 20; the box of 60 next to it ends there.
func column(_ guide: VerticalAlignment) -> some View {
    VStack(spacing: 5) {
        box(10, 20).alignmentGuide(guide) { $0[.bottom] }
        box(10, 20).alignmentGuide(guide) { $0[.top] + 10 }
    }
}
let last = size(HStack(alignment: .lastTextBaseline, spacing: 0) { column(.lastTextBaseline); box(10, 60) })
check(last == CGSize(width: 20, height: 70), "the last baseline of a column is that of its last view (\(last))")
let first = size(HStack(alignment: .firstTextBaseline, spacing: 0) { column(.firstTextBaseline); box(10, 60) })
check(first == CGSize(width: 20, height: 85), "the first baseline of a column is that of its first view (\(first))")

print(failures == 0 ? "PASS: swiftui_gui_stack_alignment_guides" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
