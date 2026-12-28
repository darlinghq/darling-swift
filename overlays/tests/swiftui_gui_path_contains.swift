// Copyright (C) 2026 Darling contributors
//
// Path.contains(_:eoFill:) for paths of any kind, and clicks on views whose shape is such a path. The events are sent by the test
// itself. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)

func check(_ path: Path, _ label: String, inside: [CGPoint], outside: [CGPoint]) {
    for eoFill in [false, true] {
        check(inside.allSatisfy { path.contains($0, eoFill: eoFill) } && !outside.contains { path.contains($0, eoFill: eoFill) },
              "\(label), \(eoFill ? "even-odd" : "nonzero")")
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.addLines([CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.minX, y: rect.maxY)]); $0.closeSubpath() }
    }
}
let square = CGRect(x: 0, y: 0, width: 100, height: 100)
check(Triangle().path(in: square), "a triangle", inside: [CGPoint(x: 20, y: 20), CGPoint(x: 45, y: 45)], outside: [CGPoint(x: 80, y: 80), CGPoint(x: -5, y: 5)])
check(Triangle().path(in: square).offsetBy(dx: 30, dy: 0), "a moved triangle", inside: [CGPoint(x: 50, y: 20)], outside: [CGPoint(x: 20, y: 20)])
check(Path(CGPath(roundedRect: square, cornerWidth: 20, cornerHeight: 20, transform: nil)), "a CGPath", inside: [CGPoint(x: 50, y: 50)], outside: [CGPoint(x: 1, y: 1), CGPoint(x: 150, y: 50)])
check(Path(square).strokedPath(StrokeStyle(lineWidth: 10)), "an outline", inside: [CGPoint(x: 3, y: 50)], outside: [CGPoint(x: 50, y: 50)])
let nested = Path { $0.addRect(square); $0.addRect(square.insetBy(dx: 25, dy: 25)) }, center = CGPoint(x: 50, y: 50)
check(nested.contains(center) && !nested.contains(center, eoFill: true), "the fill rule decides in the inner one of two squares")
check(!Path().contains(.zero), "an empty path")

// Left: a filled triangle. Right: a clear square that takes clicks in a triangle.
var filled = 0, clear = 0
struct Root: View {
    var body: some View {
        HStack(spacing: 0) {
            Triangle().fill(.red).frame(width: 100, height: 100).onTapGesture { filled += 1 }
            Color.clear.frame(width: 100, height: 100).contentShape(Triangle()).onTapGesture { clear += 1 }
        }
    }
}
let app = NSApplication.shared
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root())
window.makeKeyAndOrderFront(nil)
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
spin(1)
var number = 0
func click(_ x: CGFloat, _ yFromTop: CGFloat) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        number += 1
        window.sendEvent(NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: 100 - yFromTop), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: number, clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)!)
        spin(0.1)
    }
    spin(0.4)
}
click(20, 20); check(filled == 1, "a click inside a filled shape (\(filled))")
click(80, 80); check(filled == 1, "a click beside it (\(filled))")
click(120, 20); check(clear == 1, "a click inside a content shape (\(clear))")
click(180, 80); check(clear == 1, "a click beside it (\(clear))")

print(failures == 0 ? "PASS: swiftui_gui_path_contains" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
