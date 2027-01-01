// Copyright (C) 2026 Lubos Dolezel
//
// ButtonToggleStyle: a button that changes the toggle, filled with the tint while the toggle is on. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

/// The colour in the middle of a 200 by 100 layer.
func middle(of layer: CALayer) -> (red: Int, green: Int, blue: Int) {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 200, pixelsHigh: 100, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: "NSDeviceRGBColorSpace", bytesPerRow: 800, bitsPerPixel: 32)!
    layer.render(in: NSGraphicsContext(bitmapImageRep: image)!.cgContext)
    let pixels = image.bitmapData()!
    let offset = 50 * 800 + 100 * 4
    return (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]))
}

// The label is empty, so the middle of the button shows its fill.
let (tinted, tintedHost) = host(Toggle(isOn: .constant(true)) { Color.clear.frame(width: 40, height: 20) }
    .toggleStyle(.button)
    .tint(Color(red: 0, green: 1, blue: 0))
    .frame(width: 200, height: 100), width: 200, height: 100)
if let layer = tintedHost.layer {
    settle { let c = middle(of: layer); return c.green > 200 && c.red < 80 && c.blue < 80 }
    let color = middle(of: layer)
    check(color.green > 200 && color.red < 80 && color.blue < 80, "an on toggle is filled with the tint \(color)")
} else {
    check(false, "the hosting view has a layer")
}
tinted.close()

// The label keeps its state when the toggle changes.
var born: [Int] = []
var prominences: [BackgroundProminence] = []
struct StatefulLabel: View {
    @Environment(\.backgroundProminence) private var prominence
    @State private var first: Int
    let generation: Int
    init(generation: Int) { self.generation = generation; _first = State(initialValue: generation) }
    var body: some View {
        born.append(first)
        prominences.append(prominence)
        return Probe(id: generation).frame(width: 40, height: 20)
    }
}
func content(_ generation: Int, _ isOn: Bool) -> some View {
    Toggle(isOn: .constant(isOn)) { StatefulLabel(generation: generation) }.toggleStyle(.button)
}
let (window, hosting) = host(content(1, false))
for (generation, isOn) in [(1, false), (2, true), (3, false)] {
    prominences = []
    hosting.rootView = content(generation, isOn)
    settle { probes(in: hosting)[generation] != nil && (generation == 1 || !prominences.isEmpty) }
    check(probes(in: hosting)[generation] != nil, "the label of step \(generation) is shown")
    if generation > 1 {
        check(prominences.last == (isOn ? .increased : .standard), "the label of a toggle that is \(isOn ? "on" : "off") sees its background")
    }
}
check(born.allSatisfy { $0 == 1 }, "the label keeps its state \(born)")
window.close()

print(failures == 0 ? "PASS: swiftui_gui_button_toggle" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
