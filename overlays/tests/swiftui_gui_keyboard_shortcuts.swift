// Copyright (C) 2026 Darling contributors
//
// The keyboard shortcuts of buttons: the first enabled one with the shortcut acts, and Return and Escape reach the default
// and the cancel action. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

var hits: [String: Int] = [:]
func hit(_ name: String) { hits[name, default: 0] += 1 }

struct Content: View {
    var body: some View {
        VStack {
            Button("k") { hit("first") }.keyboardShortcut("k")
            Button("k") { hit("second") }.keyboardShortcut("k")
            Button("off") { hit("disabled") }.keyboardShortcut("d").disabled(true)
            Button("cancel") { hit("cancel") }.keyboardShortcut(.cancelAction)
            Button("default") { hit("default") }.keyboardShortcut(.defaultAction)
        }
    }
}
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 320), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
let host = NSHostingView(rootView: Content())
window.contentView = host
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
spin(1)

func key(_ characters: String, _ modifiers: NSEvent.ModifierFlags = []) {
    app.sendEvent(NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: ProcessInfo.processInfo.systemUptime,
        windowNumber: window.windowNumber, context: nil, characters: characters,
        charactersIgnoringModifiers: characters, isARepeat: false, keyCode: 0
    )!)
    spin(0.05)
}

key("k")
check(hits["first"] == nil, "a key without the modifier")
key("k", .command)
check(hits["first"] == 1 && hits["second"] == nil, "the first control with the shortcut")
key("d", .command)
check(hits["disabled"] == nil, "a disabled control")
key("\u{1b}")
check(hits["cancel"] == 1, "the cancel action")
key("\r")
check(hits["default"] == 1, "the default action")

print(failures == 0 ? "PASS: swiftui_gui_keyboard_shortcuts" : "FAILED")
exit(failures == 0 ? 0 : 1)
