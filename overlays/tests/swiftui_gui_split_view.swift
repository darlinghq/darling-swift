// Copyright (C) 2026 Darling contributors
//
// HSplitView and VSplitView share the space between their panes, a drag of the divider moves both panes next to it, stops at the
// limits of the panes and goes the other way in a right-to-left layout. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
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

struct Pane: NSViewRepresentable {
    let view: NSView
    func makeNSView(context: Context) -> NSView { view }
    func updateNSView(_ view: NSView, context: Context) {}
}

final class Fixture {
    let panes = [NSView(), NSView()]
    let window: NSWindow
    let host: NSHostingView<AnyView>

    init(size: CGSize, _ content: ([Pane]) -> some View) {
        window = NSWindow(contentRect: NSRect(origin: CGPoint(x: 100, y: 100), size: size), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        host = NSHostingView(rootView: AnyView(content(panes.map(Pane.init))))
        host.sizingOptions = []
        window.contentView = host
        window.makeKeyAndOrderFront(nil)
        settle()
    }

    func settle() {
        spin(0.2)
        host.layoutSubtreeIfNeeded()
    }

    /// The frames of the panes in the hosting view, from its top left.
    var frames: [CGRect] { panes.map { $0.convert($0.bounds, to: host) } }

    func drag(from start: CGPoint, by distance: CGSize) {
        func send(_ type: NSEvent.EventType, _ part: CGFloat) {
            let point = host.convert(CGPoint(x: start.x + distance.width * part, y: start.y + distance.height * part), to: nil)
            window.sendEvent(NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            )!)
            settle()
        }
        send(.leftMouseDown, 0)
        send(.leftMouseDragged, 0.5)
        send(.leftMouseDragged, 1)
        send(.leftMouseUp, 1)
    }
}

let row = Fixture(size: CGSize(width: 307, height: 200)) { panes in HSplitView { panes[0]; panes[1] } }
check(row.frames == [CGRect(x: 0, y: 0, width: 150, height: 200), CGRect(x: 157, y: 0, width: 150, height: 200)],
      "an HSplitView puts its panes side by side (\(row.frames))")
row.drag(from: CGPoint(x: 153, y: 100), by: CGSize(width: 40, height: 30))
check(row.frames == [CGRect(x: 0, y: 0, width: 190, height: 200), CGRect(x: 197, y: 0, width: 110, height: 200)],
      "a drag of its divider moves both panes (\(row.frames))")
row.drag(from: CGPoint(x: 193, y: 100), by: CGSize(width: -60, height: 0))
check(row.frames.map(\.width) == [130, 170], "and back (\(row.frames))")
row.drag(from: CGPoint(x: 60, y: 100), by: CGSize(width: 30, height: 0))
check(row.frames.map(\.width) == [130, 170], "a drag inside a pane moves nothing (\(row.frames))")
row.window.setContentSize(CGSize(width: 607, height: 200))
row.settle()
check(row.frames.map(\.width) == [260, 340], "the proportions survive a resize (\(row.frames))")
row.window.close()

let limited = Fixture(size: CGSize(width: 307, height: 200)) { panes in
    HSplitView {
        panes[0].frame(minWidth: 100)
        panes[1].frame(minWidth: 120)
    }
}
limited.drag(from: CGPoint(x: 153, y: 100), by: CGSize(width: 100, height: 0))
check(limited.frames.map(\.width) == [180, 120], "a drag stops at the minimum width of the second pane (\(limited.frames))")
limited.drag(from: CGPoint(x: 183, y: 100), by: CGSize(width: -150, height: 0))
check(limited.frames.map(\.width) == [100, 200], "and at that of the first (\(limited.frames))")
limited.window.close()

let mirrored = Fixture(size: CGSize(width: 307, height: 200)) { panes in
    HSplitView { panes[0]; panes[1] }.environment(\.layoutDirection, .rightToLeft)
}
check(mirrored.frames[0].minX == 157, "a right-to-left layout starts at the right (\(mirrored.frames))")
mirrored.drag(from: CGPoint(x: 153, y: 100), by: CGSize(width: 40, height: 0))
check(mirrored.frames[0].width == 110 && mirrored.frames[1].width == 190, "where the divider follows the pointer too (\(mirrored.frames))")
mirrored.window.close()

let column = Fixture(size: CGSize(width: 200, height: 307)) { panes in VSplitView { panes[0]; panes[1] } }
column.drag(from: CGPoint(x: 100, y: 153), by: CGSize(width: 30, height: 40))
check(column.frames == [CGRect(x: 0, y: 0, width: 200, height: 190), CGRect(x: 0, y: 197, width: 200, height: 110)],
      "a drag of the divider of a VSplitView moves both panes (\(column.frames))")
column.window.close()

print(failures == 0 ? "PASS: swiftui_gui_split_view" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
