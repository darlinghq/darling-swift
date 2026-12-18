// ButtonSizing and the glass button styles of SwiftUI. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
// The same file compiles and passes with Apple's SwiftUI on a Mac (macOS 26).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

check(ButtonSizing.automatic == .automatic && ButtonSizing.automatic != .flexible, "automatic differs from flexible")
check(ButtonSizing.flexible != .fitted, "flexible differs from fitted")
check(Set([ButtonSizing.automatic, .flexible, .fitted, .automatic]).count == 3, "the three sizings hash apart")

var seen: [String: ButtonSizing] = [:]
struct SizingProbe: View {
    var name: String
    @Environment(\.buttonSizing) var sizing
    var body: some View {
        seen[name] = sizing
        return Color.clear.frame(width: 1, height: 1)
    }
}
struct Root: View {
    var body: some View {
        VStack {
            SizingProbe(name: "default")
            SizingProbe(name: "flexible").buttonSizing(.flexible)
            SizingProbe(name: "fitted").buttonSizing(.fitted)
            SizingProbe(name: "nested").buttonSizing(.fitted).buttonSizing(.flexible)
            Button("Glass") {}.buttonStyle(.glass)
            Button("Prominent") {}.buttonStyle(.glassProminent)
        }
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: Root())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(seen["default"] == .automatic, "the default sizing is automatic")
check(seen["flexible"] == .flexible, "buttonSizing(.flexible) reaches the view's environment")
check(seen["fitted"] == .fitted, "buttonSizing(.fitted) reaches the view's environment")
check(seen["nested"] == .fitted, "the modifier closest to the view wins")
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 0, "a hierarchy with glass buttons has a size (\(hosting.fittingSize))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_buttons" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
