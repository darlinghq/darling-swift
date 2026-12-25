// Copyright (C) 2026 Lubos Dolezel
//
// popover(item:) shows content for as long as the item has a value and new content for another identity, and a click outside closes it. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

struct Item: Identifiable { var id: Int }

var setItem: ((Item?) -> Void)?
var currentItem: (() -> Item?)?
struct Root: View {
    @State var item: Item?
    var body: some View {
        setItem = { item = $0 }
        currentItem = { item }
        return Color.red.frame(width: 100, height: 100)
            .popover(item: $item, arrowEdge: .bottom) { Probe(id: $0.id).frame(width: 40, height: 30) }
    }
}

let (window, hosting) = host(Root())
_ = hosting
/// The probe with the id in any window of the application.
func shown(_ id: Int) -> ProbeView? {
    app.windows.lazy.compactMap { $0.contentView.flatMap { probes(in: $0)[id] } }.first
}

setItem?(Item(id: 1))
settle { shown(1)?.window != nil }
let popover = shown(1)?.window
check(popover != nil && popover !== window && popover!.isVisible, "an item presents the popover")
setItem?(Item(id: 2))
settle { shown(2)?.window != nil && shown(1) == nil }
check(shown(2)?.window != nil, "another identity gets new content")
check(shown(1)?.window == nil, "and the old content is gone")
setItem?(nil)
settle { popover?.isVisible != true }
check(popover?.isVisible != true, "no item closes the popover")
setItem?(Item(id: 3))
settle { shown(3)?.window != nil }
check(shown(3)?.window?.isVisible == true, "it opens again")
// A click outside closes it, as a transient NSPopover, and clears the item.
let reopened = shown(3)?.window
app.sendEvent(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 190, y: 190), modifierFlags: [], timestamp: 0,
                                 windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
settle { reopened?.isVisible != true && currentItem?() == nil }
check(reopened?.isVisible != true, "a click outside closes it")
check(currentItem?() == nil, "and clears the item")

print(failures == 0 ? "PASS: swiftui_gui_popover_item" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
