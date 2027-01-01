// Copyright (C) 2026 Darling contributors
//
// The size of a window whose content is a hosting view: a window without a size gets the ideal size of the content when
// its constraints are updated (QUIRK, see NSHostingView), and a window with a size keeps it within the minimum and the
// maximum. Not compared with macOS. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ window: NSWindow, _ width: CGFloat, _ height: CGFloat, _ label: String) {
    let size = window.contentRect(forFrameRect: window.frame).size
    let ok = size == CGSize(width: width, height: height)
    print(ok ? "ok:" : "FAIL:", label, ok ? "" : "\(size)")
    if !ok { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)

func content() -> some View {
    Color.red.frame(minWidth: 100, idealWidth: 250, maxWidth: 400, minHeight: 50, idealHeight: 150, maxHeight: 300)
}
func window(_ width: CGFloat, _ height: CGFloat) -> NSWindow {
    NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled, .resizable],
             backing: .buffered, defer: false)
}
func show(_ window: NSWindow) {
    window.isReleasedWhenClosed = false
    window.makeKeyAndOrderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
}

let made = NSWindow(contentViewController: NSHostingController(rootView: content()))
show(made)
check(made, 250, 150, "a window made for a controller")
made.setContentSize(NSSize(width: 120, height: 60))
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
check(made, 120, 60, "a later size stays")

let flexible = NSWindow(contentViewController: NSHostingController(rootView: Color.red.frame(idealWidth: 220, idealHeight: 90)))
show(flexible)
check(flexible, 220, 90, "content without a minimum")

let replaced = window(300, 200)
replaced.contentViewController = NSHostingController(rootView: content())
show(replaced)
check(replaced, 250, 150, "a controller set on a window with a size")

let sized = NSWindow(contentViewController: NSHostingController(rootView: content()))
sized.setContentSize(NSSize(width: 320, height: 210))
show(sized)
check(sized, 320, 210, "a size set after the controller")

let controller = NSHostingController(rootView: content())
controller.view.frame.size = NSSize(width: 330, height: 220)
let framed = NSWindow(contentViewController: controller)
show(framed)
check(framed, 330, 220, "a controller whose view has a size")

let empty = window(0, 0)
empty.contentView = NSHostingView(rootView: content())
empty.updateConstraintsIfNeeded()
check(empty, 250, 150, "a hosting view in a window without a size, before it is shown")

let view = window(300, 200)
view.contentView = NSHostingView(rootView: content())
show(view)
check(view, 300, 200, "a hosting view in a window with a size")

let minimum = NSHostingController(rootView: content())
minimum.sizingOptions = [.minSize]
let least = NSWindow(contentViewController: minimum)
show(least)
check(least, 100, 50, "without the option for the ideal size")

print(failures == 0 ? "PASS: swiftui_gui_hosting_controller_window" : "FAILED")
exit(failures == 0 ? 0 : 1)
