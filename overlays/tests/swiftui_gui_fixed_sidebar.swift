// Copyright (C) 2026 Lubos Dolezel
//
// fixedSidebar(true), on a navigation split view or inside its sidebar, keeps the sidebar from being collapsed with
// the divider. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

func splitView(in view: NSView) -> NSSplitView? {
    if let split = view as? NSSplitView { return split }
    return view.subviews.lazy.compactMap(splitView(in:)).first
}
func sidebarCanCollapse(_ root: some View) -> Bool? {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 500, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: root.frame(width: 500, height: 300))
    window.makeKeyAndOrderFront(nil)
    spin(1.5)
    defer { window.close() }
    let controller = splitView(in: window.contentView!)?.delegate as? NSSplitViewController
    return controller?.splitViewItems.first?.canCollapse
}

check(sidebarCanCollapse(NavigationSplitView { Text("side") } detail: { Text("detail") }) == true, "a plain sidebar can be collapsed")
check(sidebarCanCollapse(NavigationSplitView { Text("side") } detail: { Text("detail") }.fixedSidebar(true)) == false, "fixed on the split view")
check(sidebarCanCollapse(NavigationSplitView { Text("side").fixedSidebar(true) } detail: { Text("detail") }) == false, "fixed inside the sidebar")
check(sidebarCanCollapse(NavigationSplitView { Text("side") } detail: { Text("detail") }.fixedSidebar(false)) == true, "fixedSidebar(false)")
print(failures == 0 ? "PASS: swiftui_gui_fixed_sidebar" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
