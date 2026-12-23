// onDeleteCommand and onExitCommand of a focused view: AppKit's Delete and Escape commands reach the action of the view that
// has the focus, and not the action of one that does not. Needs a window server
// (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

func descendants(of view: NSView) -> [NSView] {
    var result: [NSView] = [view]
    for sub in view.subviews { result += descendants(of: sub) }
    return result
}

func host<V: View>(_ root: V, width: CGFloat = 300, height: CGFloat = 200) -> (NSWindow, NSHostingView<V>) {
    _ = NSApplication.shared
    let hosting = NSHostingView(rootView: root)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return (window, hosting)
}

// A left mouse click at a point of the window (origin at the lower left), with modifier flags.
func click(_ window: NSWindow, x: CGFloat, y: CGFloat, modifiers: NSEvent.ModifierFlags = []) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        if let event = NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: y), modifierFlags: modifiers, timestamp: 0,
                                          windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0) {
            window.sendEvent(event)
        }
    }
    spin(0.15)
}

func finish(_ name: String) -> Never {
    print(failures == 0 ? "PASS: \(name)" : "FAIL: \(failures) check(s)")
    exit(failures == 0 ? 0 : 1)
}


var deletes = 0
var exits = 0
var focusedState = false
struct Root: View {
    @FocusState private var focused: Bool
    var body: some View {
        Text("target")
            .frame(width: 120, height: 60)
            .focusable()
            .focused($focused)
            .onDeleteCommand { deletes += 1 }
            .onExitCommand { exits += 1 }
            .onAppear { focused = true }
    }
}

let (window, hosting) = host(Root(), width: 200, height: 100)
spin(0.5)
let responder: NSResponder = window.firstResponder
check(responder is NSView && responder !== window, "the focused view is the first responder (\(String(describing: responder)))")
func key(_ characters: String, code: UInt16) {
    for type in [NSEvent.EventType.keyDown, .keyUp] {
        if let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                        characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code) {
            window.sendEvent(event)
        }
    }
    spin(0.2)
}
if responder is NSView {
    key("\u{7f}", code: 51)
    check(deletes == 1, "Backspace reaches onDeleteCommand (\(deletes))")
    key(String(UnicodeScalar(0xF728)!), code: 117)
    check(deletes == 2, "forward Delete reaches onDeleteCommand (\(deletes))")
    _ = NSApp.sendAction(NSSelectorFromString("delete:"), to: nil, from: nil)
    spin(0.2)
    check(deletes == 3, "the Delete menu action reaches onDeleteCommand (\(deletes))")
    key("\u{1b}", code: 53)
    check(exits == 1, "Escape reaches onExitCommand (\(exits))")
}
// A window without focus does not run the actions.
_ = window.makeFirstResponder(nil)
spin(0.2)
let before = (deletes, exits)
_ = NSApp.sendAction(NSSelectorFromString("delete:"), to: nil, from: nil)
key("\u{7f}", code: 51)
key("\u{1b}", code: 53)
spin(0.2)
check(before == (deletes, exits), "without the focus neither action runs (\(deletes), \(exits))")
finish("swiftui_gui_delete_exit_command")

