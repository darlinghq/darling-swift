// Modifiers that take a namespace, a closure or a view: focusScope, prefersDefaultFocus, safeAreaBar, onModifierKeysChanged,
// help, disableAutocorrection, contextMenu and accessibilityRepresentation of SwiftUI, hosted once so that they are built.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh. The same file compiles with Apple's SwiftUI on a Mac.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

var modifierEvents: [(EventModifiers, EventModifiers)] = []
struct Root: View {
    @Namespace var scope
    @State var presented = false
    var body: some View {
        VStack {
            Text("bar")
                .safeAreaBar(edge: .bottom) { Color.blue.frame(height: 10) }
                .frame(width: 100, height: 60)
            Button("a") {}
                .focusScope(scope)
                .prefersDefaultFocus(true, in: scope)
                .help(Text("Tip"))
                .help("Other")
                .contextMenu { Button("Item") {} }
                .accessibilityRepresentation { Text("Representation") }
                .disableAutocorrection(true)
                .autocorrectionDisabled(false)
                .onModifierKeysChanged(mask: .shift) { old, new in modifierEvents.append((old, new)) }
            Text("pop").popover(isPresented: $presented) { Text("content") }
        }
        .toolbar { Text("tool") }
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: Root())
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(hosting.fittingSize.width > 0 && hosting.fittingSize.height > 70, "the hierarchy is built and has a size (\(hosting.fittingSize))")

print(failures == 0 ? "PASS: swiftui_gui_xcode_modifiers" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
