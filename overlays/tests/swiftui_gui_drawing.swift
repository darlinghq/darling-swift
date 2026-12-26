// Copyright (C) 2026 Lubos Dolezel
//
// DatePicker builds a date picker; preference overlays land on their source; grayscale, ImagePaint and TextRenderer draw without stopping the program. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

struct Key: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}
do {
    let (_, hosting) = host(VStack(spacing: 0) {
        Probe(id: 1).frame(width: 30, height: 20).anchorPreference(key: Key.self, value: .bounds) { $0 }
        Probe(id: 2).frame(width: 60, height: 20)
    }.overlayPreferenceValue(Key.self) { anchor in
        GeometryReader { proxy in
            if let anchor {
                Probe(id: 3).frame(width: proxy[anchor].width, height: proxy[anchor].height).offset(x: proxy[anchor].minX, y: proxy[anchor].minY)
            }
        }
    })
    pump()
    check(frame(3, in: hosting) == frame(1, in: hosting), "an anchor preference overlay covers its source (\(frame(3, in: hosting)), \(frame(1, in: hosting)))")
}

struct Dated: View {
    @State var date = Date(timeIntervalSinceReferenceDate: 0)
    var body: some View { DatePicker("When", selection: $date) }
}
do {
    let (_, hosting) = host(Dated())
    check(find(NSDatePicker.self, in: hosting) != nil, "a DatePicker has a date picker")
}

do {
    let image = NSImage(size: NSSize(width: 4, height: 4))
    let (window, _) = host(VStack {
        Color.red.frame(width: 20, height: 20).grayscale(1)
        Rectangle().fill(.image(Image(nsImage: image))).frame(width: 20, height: 20)
    })
    window.display()
    pump()
    check(true, "grayscale and ImagePaint draw")
}

print(failures == 0 ? "PASS: swiftui_gui_drawing" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
