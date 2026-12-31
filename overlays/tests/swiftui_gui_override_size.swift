// Copyright (C) 2026 Lubos Dolezel
//
// A hosted view that overrides the default size through _overrideSizeThatFits gets that size, and a vertical text field
// grows with its text. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

var sizes: [String: CGSize] = [:]
final class Fixed: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 80, height: 24) }
}
struct Hosted: NSViewRepresentable {
    func makeNSView(context: Context) -> Fixed {
        let view = Fixed()
        for axis in [NSLayoutConstraint.Orientation.horizontal, .vertical] {
            view.setContentHuggingPriority(.defaultHigh, for: axis)
            view.setContentCompressionResistancePriority(.defaultHigh, for: axis)
        }
        return view
    }
    func updateNSView(_ view: Fixed, context: Context) {}
    func _overrideSizeThatFits(_ size: inout CGSize, in proposedSize: _ProposedSize, nsView: Fixed) {
        size = CGSize(width: 174, height: 36)
    }
}
extension View {
    func measured(_ name: String) -> some View {
        background(GeometryReader { proxy in
            let _ = (sizes[name] = proxy.size)
            Color.clear
        })
    }
}
struct Content: View {
    @State private var long = String(repeating: "abcdef ", count: 16)
    var body: some View {
        VStack {
            Hosted().measured("hosted")
            TextField("Field", text: $long, axis: .vertical).measured("field").frame(width: 200)
        }
        .frame(width: 300, height: 300)
    }
}
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
window.contentView = NSHostingView(rootView: Content())
window.makeKeyAndOrderFront(nil)
spin(1.5)
check(sizes["hosted"] == CGSize(width: 174, height: 36), "the hosted view has the size it overrides with: \(sizes["hosted"] ?? .zero)")
check((sizes["field"]?.height ?? 0) > 30, "a vertical field with long text is more than one line high: \(sizes["field"]?.height ?? 0)")
print(failures == 0 ? "PASS: swiftui_gui_override_size" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
