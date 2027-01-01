// Copyright (C) 2026 Lubos Dolezel
//
// PreviewProvider, its untyped form that a preview tool reads, and previewLayout, which leaves a view as it is. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

struct Plain: PreviewProvider {
    static var previews: some View { Color.red }
}
struct Watch: PreviewProvider {
    static var previews: some View { Color.red; Color.blue }
    static var platform: PreviewPlatform? { .watchOS }
}

let plain: any _PreviewProvider.Type = Plain.self
check(plain._previews is Color, "the previews of a provider")
check(plain._platform == nil, "no platform by default")
let watch: any _PreviewProvider.Type = Watch.self
check(watch._previews is TupleView<(Color, Color)>, "a provider with two previews")
check(watch._platform == .watchOS, "the platform of a provider")

let (_, hosting) = host(Probe(id: 1).frame(width: 40, height: 30).previewLayout(.fixed(width: 90, height: 90)))
check(probes(in: hosting)[1]?.frame.size == NSSize(width: 40, height: 30), "previewLayout does not change the view outside a preview")

print(failures == 0 ? "PASS: swiftui_gui_preview_provider" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
