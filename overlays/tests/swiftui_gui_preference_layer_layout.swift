// Copyright (C) 2026 Darling contributors
//
// Clients build _OverlayPreferenceModifier and _BackgroundPreferenceModifier inline (the functions that make them are inlined into
// the client), so both must have the stored properties of macOS: the transform, then the alignment, 32 bytes. When they are smaller
// than that, a client writes past the room it reserved, into the value next to it. Only an optimized program has the modifiers inline,
// so this test has to be compiled with -O. run_swiftui_gui.sh takes the options from the next line.
// swiftc: -O

import AppKit
import SwiftUI

func check(_ ok: Bool, _ what: String) {
    print(ok ? "ok: \(what)" : "FAIL: \(what)")
    if !ok { exit(1) }
}

struct WidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Builds the modified view in a buffer of the size that the library reports for it, as a client does for a view of which only the
/// library knows the size, and tells whether the bytes after the buffer are untouched.
@inline(never) func staysInside<Content: View, Modifier: ViewModifier>(_ content: Content, _ modifier: Modifier.Type, _ make: (UnsafeMutableRawPointer) -> Void) -> Bool {
    let size = MemoryLayout<ModifiedContent<Content, Modifier>>.size
    let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: size + 64, alignment: 16)
    _ = buffer.initializeMemory(as: UInt8.self, repeating: 0xab)
    make(buffer.baseAddress! + MemoryLayout<ModifiedContent<Content, Modifier>>.offset(of: \.modifier)!)
    return buffer[size...].allSatisfy { $0 == 0xab }
}
typealias Overlay = _OverlayPreferenceModifier<WidthKey, Color>
typealias Background = _BackgroundPreferenceModifier<WidthKey, Color>
let rows = ForEach([1], id: \.self) { _ in Text("row") }
check(staysInside(rows, Overlay.self) { $0.initializeMemory(as: Overlay.self, to: Overlay { _ in .red }) }, "an overlay modifier stays inside its view")
check(staysInside(rows, Background.self) { $0.initializeMemory(as: Background.self, to: Background { _ in .red }) }, "a background modifier stays inside its view")

nonisolated(unsafe) var seen: CGFloat = 0

/// A timeline with dates between two views with layers. When the layers are written past their views, the array of dates is hit.
struct Rows: View {
    var steps: [Double]
    @State var start = Date()

    var body: some View {
        let first = ForEach(steps, id: \.self) { _ in Text("row") }
            .backgroundPreferenceValue(WidthKey.self) { width in Color.red.frame(width: width) }
        let timeline = TimelineView(ExplicitTimelineSchedule(steps.map { start.addingTimeInterval($0) })) { context in
            Text("\(context.date.timeIntervalSince(start))").preference(key: WidthKey.self, value: 40)
        }
        let second = ForEach(steps, id: \.self) { _ in Text("row") }
            .backgroundPreferenceValue(WidthKey.self) { width in Color.red.frame(width: width) }
        return ZStack { first; timeline; second }
            .overlayPreferenceValue(WidthKey.self) { width in
                seen = width
                return Color.blue.frame(width: width, height: 1)
            }
    }
}

let application = NSApplication.shared
application.setActivationPolicy(.regular)
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Rows(steps: [0, 0.2, 0.4]))
window.orderFront(nil)
let end = Date(timeIntervalSinceNow: 2)
while Date() < end { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }
check(seen == 40, "the timeline between two layers drew its content")
print("PASS: swiftui_gui_preference_layer_layout")
exit(0)
