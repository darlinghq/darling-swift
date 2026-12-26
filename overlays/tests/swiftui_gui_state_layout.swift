// Copyright (C) 2026 Lubos Dolezel
//
// AppStorage initializers, LazyState2, lazy stacks, OutlineGroup, VSplitView, grid cell spans, containerRelativeFrame, and Table initializers. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
@_spi(Private) import SwiftUI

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

enum Kind: String { case a, b }
var write: (() -> Void)?
struct Stored: View {
    @AppStorage("osui.double") var d = 0.0
    @AppStorage("osui.int") var i = 0
    @AppStorage("osui.string") var s = ""
    @AppStorage("osui.kind") var k = Kind.a
    var body: some View {
        write = { d = 1.5; i = 7; s = "x"; k = .b }
        return Color.red.frame(width: 20, height: 20)
    }
}
do {
    _ = host(Stored())
    write?()
    spin(0.3)
    let defaults = UserDefaults.standard
    check(defaults.double(forKey: "osui.double") == 1.5 && defaults.integer(forKey: "osui.int") == 7, "AppStorage writes numbers")
    check(defaults.string(forKey: "osui.string") == "x" && defaults.string(forKey: "osui.kind") == "b", "and strings and raw values")
    for key in ["osui.double", "osui.int", "osui.string", "osui.kind"] { defaults.removeObject(forKey: key) }
}

var thunks = 0
var bump: (() -> Void)?
struct Lazy: View {
    @LazyState2 var count: Int = { thunks += 1; return 5 }()
    var body: some View {
        bump = { count += 1 }
        return Probe(id: count).frame(width: 20, height: 20)
    }
}
do {
    let (_, hosting) = host(Lazy())
    bump?()
    settle { probes(in: hosting)[6] != nil }
    check(probes(in: hosting)[6] != nil && thunks == 1, "LazyState2 keeps its value and runs its thunk once (\(thunks))")
}

do {
    let (_, hosting) = host(LazyVStack(alignment: .leading, spacing: 0) {
        Probe(id: 1).frame(width: 20, height: 20)
        Probe(id: 2).frame(width: 40, height: 20)
    }.frame(width: 100, height: 100, alignment: .topLeading))
    check(frame(1, in: hosting).minX == frame(2, in: hosting).minX && frame(1, in: hosting).minY != frame(2, in: hosting).minY, "LazyVStack stacks at its alignment")
}

struct Node: Identifiable { let id: Int; var children: [Node]? }
do {
    let (_, hosting) = host(List([Node(id: 1, children: [Node(id: 2, children: nil)]), Node(id: 3, children: nil)], children: \.children) {
        Probe(id: $0.id).frame(width: 20, height: 20)
    })
    pump()
    check(probes(in: hosting)[1] != nil && probes(in: hosting)[3] != nil && probes(in: hosting)[2] == nil, "an outline list starts collapsed")
}

do {
    let (_, hosting) = host(VSplitView {
        Probe(id: 1)
        Probe(id: 2)
    }.frame(width: 100, height: 100))
    pump()
    let a = frame(1, in: hosting), b = frame(2, in: hosting)
    check(a.height > 20 && b.height > 20 && a.minY != b.minY, "VSplitView stacks its panes (\(a), \(b))")
}

do {
    let (_, hosting) = host(Grid(horizontalSpacing: 0, verticalSpacing: 0) {
        GridRow {
            Probe(id: 1).frame(width: 30, height: 20)
            Probe(id: 2).frame(width: 30, height: 20)
        }
        GridRow { Probe(id: 3).frame(height: 20).gridCellColumns(2) }
    }.frame(width: 60))
    check(frame(3, in: hosting).width == 60, "gridCellColumns spans the columns (\(frame(3, in: hosting)))")
}

do {
    let (_, hosting) = host(ScrollView(.horizontal) {
        Probe(id: 1).containerRelativeFrame(.horizontal).frame(height: 20)
    }.frame(width: 120, height: 50))
    pump()
    check(frame(1, in: hosting).width == 120, "containerRelativeFrame fills the scroll view (\(frame(1, in: hosting)))")
}

struct Item: Identifiable { let id: Int; let name: String }
var picked: (() -> Int?)?
struct Single: View {
    @State var selection: Int?
    var body: some View {
        picked = { selection }
        return Table([Item(id: 1, name: "a"), Item(id: 2, name: "b")], selection: $selection) {
            TableColumn("One") { (item: Item) in Probe(id: item.id * 10).frame(width: 20, height: 16) }
            TableColumn("Two") { (item: Item) in Probe(id: item.id * 10 + 1).frame(width: 20, height: 16) }
        }
    }
}
do {
    let (window, hosting) = host(Single())
    pump()
    check(probes(in: hosting)[10] != nil && probes(in: hosting)[21] != nil, "a Table shows all cells")
    click(20, window, hosting)
    check(picked?() == 2, "a click selects the row in a single-selection Table (\(String(describing: picked?())))")
}

print(failures == 0 ? "PASS: swiftui_gui_state_layout" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
