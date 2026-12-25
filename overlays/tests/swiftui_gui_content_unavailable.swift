// Copyright (C) 2026 Lubos Dolezel
//
// ContentUnavailableView stacks and centres its icon, title, description and actions. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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
func find<T>(_ type: T.Type, in view: NSView) -> T? {
    (view as? T) ?? view.subviews.lazy.compactMap { find(type, in: $0) }.first
}
/// Hosts a view in a window of the given size.
func host<Content: View>(_ content: Content, width: CGFloat = 200, height: CGFloat = 200) -> (NSWindow, NSHostingView<Content>) {
    let frame = NSRect(x: 100, y: 100, width: width, height: height)
    let hosting = NSHostingView(rootView: content)
    let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    hosting.layoutSubtreeIfNeeded()
    return (window, hosting)
}

/// A view that shows where SwiftUI put it and what it last gave it.
final class ProbeView: NSView { var id = 0 }
struct Probe: NSViewRepresentable {
    let id: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.id = id }
}
func probes(in view: NSView) -> [Int: ProbeView] {
    var found: [Int: ProbeView] = [:]
    func visit(_ view: NSView) {
        if let probe = view as? ProbeView { found[probe.id] = probe }
        view.subviews.forEach(visit)
    }
    visit(view)
    return found
}

/// The frames of the probes of a 300 by 200 hosting view, from its top left corner.
func frames<Content: View>(_ content: Content) -> [Int: CGRect] {
    let (window, hosting) = host(content, width: 300, height: 200)
    defer { window.close() }
    var result: [Int: CGRect] = [:]
    for (id, probe) in probes(in: hosting) {
        let rect = probe.convert(probe.bounds, to: hosting)
        let y = hosting.isFlipped ? rect.minY : hosting.bounds.height - rect.maxY
        result[id] = CGRect(x: rect.minX, y: y, width: rect.width, height: rect.height)
    }
    return result
}
func probe(_ id: Int) -> some View { Probe(id: id).frame(width: 40, height: 20) }

let all = frames(ContentUnavailableView {
    Label { probe(2) } icon: { probe(1) }
} description: {
    probe(3)
} actions: {
    probe(4)
})
let parts = (1...4).compactMap { all[$0] }
check(parts.count == 4, "icon, title, description and actions are shown (\(all.count))")
if parts.count == 4 {
    check(zip(parts, parts.dropFirst()).allSatisfy { $0.maxY < $1.minY }, "they are stacked in this order: \(parts)")
    check(parts.allSatisfy { abs($0.midX - 150) <= 0.5 }, "and centred horizontally")
    check(abs(parts[0].minY - (200 - parts[3].maxY)) <= 1, "and vertically")
}
let only = frames(ContentUnavailableView { probe(1) })
check(only == [1: CGRect(x: 130, y: 90, width: 40, height: 20)], "missing parts take no space: \(only)")

let name = "Name"
let titled: [ContentUnavailableView<Label<Text, Image>, Text?, EmptyView>] = [
    ContentUnavailableView("Title", systemImage: "star"),
    ContentUnavailableView("Title", image: "star", description: Text("Why")),
    ContentUnavailableView(name, systemImage: "star"),
    ContentUnavailableView(name, image: "star", description: Text("Why")),
]
let (_, hosted) = host(titled[1], width: 300, height: 200)
check(hosted.fittingSize.width > 0, "a titled view is hosted")

print(failures == 0 ? "PASS: swiftui_gui_content_unavailable" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
