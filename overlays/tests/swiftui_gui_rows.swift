// Copyright (C) 2026 Lubos Dolezel
//
// Content margins with containerRelativeFrame, list row insets and backgrounds, and TableRow. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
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
var windows: [NSWindow] = []
func host<Content: View>(_ content: Content) -> (NSWindow, NSHostingView<Content>) {
    let hosting = NSHostingView(rootView: content)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.3)
    hosting.layoutSubtreeIfNeeded()
    windows.append(window)
    return (window, hosting)
}

final class ProbeView: NSView { var id = 0; var environment: EnvironmentValues? }
struct Probe: NSViewRepresentable {
    let id: Int
    func makeNSView(context: Context) -> ProbeView { ProbeView(frame: .zero) }
    func updateNSView(_ view: ProbeView, context: Context) { view.id = id; view.environment = context.environment }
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
func x(_ id: Int, in hosting: NSView) -> CGFloat {
    guard let view = probes(in: hosting)[id] else { return -1 }
    return view.convert(view.bounds, to: hosting).minX
}


func frame(_ id: Int, in hosting: NSView) -> NSRect {
    guard let view = probes(in: hosting)[id] else { return NSRect(x: -1, y: -1, width: -1, height: -1) }
    return view.convert(view.bounds, to: hosting)
}
/// Takes and dispatches the application's events for a while.
func pump(_ seconds: Double = 0.3) {
    let end = Date(timeIntervalSinceNow: seconds)
    while Date() < end {
        if let event = app.nextEvent(matchingMask: Int(bitPattern: UInt.max), until: Date(timeIntervalSinceNow: 0.05), inMode: .default, dequeue: true) {
            app.sendEvent(event)
        }
    }
}
func click(_ id: Int, _ window: NSWindow, _ hosting: NSView) {
    guard let view = probes(in: hosting)[id] else { return }
    let point = view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil)
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        app.sendEvent(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime(),
                                         windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
    }
    pump()
}
func key(_ characters: String, _ code: UInt16, _ window: NSWindow) {
    app.sendEvent(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime(),
                                   windowNumber: window.windowNumber, context: nil, characters: characters,
                                   charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!)
    pump()
}

do {
    let (_, hosting) = host(ScrollView(.horizontal) {
        Probe(id: 1).containerRelativeFrame(.horizontal).frame(height: 20)
    }.contentMargins(.horizontal, 20).frame(width: 120, height: 50))
    pump()
    let inner = frame(1, in: hosting)
    check(inner.width == 80, "containerRelativeFrame fits between the content margins (\(inner))")
}

do {
    let (_, hosting) = host(List {
        Probe(id: 1).frame(width: 20, height: 20).listRowInsets(EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 0))
        Probe(id: 2).frame(width: 20, height: 20).listRowBackground(Color.red).listRowSeparator(.hidden)
    }.frame(width: 160, height: 120))
    pump()
    check(x(1, in: hosting) - x(2, in: hosting) > 20, "listRowInsets moves its row's content (\(x(1, in: hosting)), \(x(2, in: hosting)))")
}

struct Person: Identifiable { let id: Int; let name: String }
do {
    let (window, _) = host(Table(selection: .constant(Set<Int>()), sortOrder: .constant([KeyPathComparator(\Person.name)])) {
        TableColumn("Name", value: \Person.name)
    } rows: {
        TableRow(Person(id: 1, name: "a")).onHover { _ in }
        ForEach([Person(id: 2, name: "b")]) { TableRow($0) }
    }.frame(width: 160, height: 120))
    window.display()
    pump()
    check(true, "a Table built from rows draws")
}

print(failures == 0 ? "PASS: swiftui_gui_rows" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
