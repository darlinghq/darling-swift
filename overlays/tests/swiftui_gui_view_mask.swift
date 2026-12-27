// Copyright (C) 2026 Darling contributors
//
// A view that is not a shape masks another one: the masked view shows where the mask is opaque, and the mask can change.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import QuartzCore
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)

func show(_ view: some View) -> NSView {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 60), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view.frame(width: 200, height: 60))
    window.makeKeyAndOrderFront(nil)
    return window.contentView!
}
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

/// The alpha of each pixel of the layers of a view, and whether every visible pixel is red.
func pixels(_ view: NSView) -> (alpha: [UInt8], red: Bool) {
    CATransaction.flush()
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = CGBitmapContextCreate(buffer.baseAddress, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue()
        view.layer!.render(in: context)
    }
    let alpha = stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }
    let red = alpha.indices.allSatisfy { alpha[$0] < 200 || bytes[$0 * 4] > 150 && bytes[$0 * 4 + 2] < 120 }
    return (alpha, red)
}
func same(_ a: [UInt8], _ b: [UInt8]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= 8 } }

final class Model: ObservableObject { @Published var text = "Hello world" }
struct Masked: View {
    @ObservedObject var model: Model
    var body: some View { Rectangle().fill(.red).mask { Text(model.text) } }
}

let hello = show(Text("Hello world")), other = show(Text("Other")), model = Model(), masked = show(Masked(model: model))
spin(1)
check(pixels(hello).alpha.contains { $0 > 200 }, "text is drawn")
check(same(pixels(masked).alpha, pixels(hello).alpha), "a text masks a rectangle")
check(pixels(masked).red, "which keeps its color")
model.text = "Other"
spin(1)
check(same(pixels(masked).alpha, pixels(other).alpha), "the mask changes")

print(failures == 0 ? "PASS: swiftui_gui_view_mask" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
