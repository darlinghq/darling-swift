// Copyright (C) 2026 Lubos Dolezel
//
// onDelete from the keyboard, onMoveCommand on a focusable view, isFocused, a custom ButtonStyle and dismissing a sheet through presentationMode. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

var count: (() -> [Int])?
struct Deletable: View {
    @State var items = [1, 2, 3]
    @State var selection: Int?
    var body: some View {
        count = { items }
        return List(selection: $selection) {
            ForEach(items, id: \.self) { Probe(id: $0).frame(width: 100, height: 20).allowsHitTesting(false) }
                .onDelete { items.remove(atOffsets: $0) }
        }
    }
}
do {
    let (window, hosting) = host(Deletable())
    pump()
    click(2, window, hosting)
    key("\u{7f}", 51, window)
    settle { count?().count == 2 }
    check(count?() == [1, 3], "the Delete key removes the selected row (\(count?() ?? []))")
}

var moves: [String] = []
var focusIt: (() -> Void)?
struct Moving: View {
    @FocusState var focused: Bool
    var body: some View {
        focusIt = { focused = true }
        return Focused().focusable(interactions: .edit).focused($focused)
            .onMoveCommand { moves.append("\($0)") }
    }
}
struct Focused: View {
    @Environment(\.isFocused) var isFocused
    var body: some View { Probe(id: isFocused ? 2 : 1).frame(width: 40, height: 40) }
}
do {
    let (window, hosting) = host(Moving())
    pump()
    window.makeFirstResponder(nil)
    pump()
    check(probes(in: hosting)[1] != nil, "isFocused is false without focus")
    focusIt?()
    pump(0.5)
    check(probes(in: hosting)[2] != nil, "and true with focus")
    key("\u{F702}", 123, window)
    check(moves == ["left"], "onMoveCommand gets the left arrow (\(moves))")
}

struct Probing: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.padding(5).background(Probe(id: configuration.isPressed ? 8 : 7))
    }
}
var pressed = 0
do {
    let (window, hosting) = host(Button(action: { pressed += 1 }) { Color.red.frame(width: 40, height: 20) }.buttonStyle(Probing()))
    check(probes(in: hosting)[7] != nil, "a custom ButtonStyle builds the button")
    click(7, window, hosting)
    check(pressed == 1, "and a click runs the action (\(pressed))")
}

var present: (() -> Void)?
var dismiss: (() -> Void)?
struct Sheeted: View {
    @State var shown = false
    var body: some View {
        present = { shown = true }
        return Color.red.frame(width: 100, height: 100).sheet(isPresented: $shown) { Content() }
    }
}
struct Content: View {
    @Environment(\.presentationMode) var mode
    var body: some View {
        dismiss = { mode.wrappedValue.dismiss() }
        return Probe(id: 1).frame(width: 40, height: 40)
    }
}
do {
    let (window, _) = host(Sheeted())
    present?()
    settle { window.attachedSheet != nil }
    check(window.attachedSheet != nil, "a sheet opens")
    pump()
    dismiss?()
    settle { window.attachedSheet == nil }
    check(window.attachedSheet == nil, "presentationMode dismisses it")
}

print(failures == 0 ? "PASS: swiftui_gui_input" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
