// Copyright (C) 2026 Darling contributors
//
// _CALayerView shows a layer of the requested class in the place of the view, and runs its function when the view changes, on the
// same layer.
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
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

final class ColorLayer: CALayer {}
final class Model: ObservableObject {
    @Published var red = true
    @Published var shown = true
}
var updates: [(layer: CALayer, red: Bool, main: Bool)] = []
struct Content: View {
    @ObservedObject var model: Model
    var body: some View {
        let red = model.red
        HStack(spacing: 0) {
            Color.clear.frame(width: 50, height: 40)
            if model.shown {
                _CALayerView(type: ColorLayer.self) { layer in
                    updates.append((layer, red, Thread.isMainThread))
                    layer.backgroundColor = red ? CGColor(red: 1, green: 0, blue: 0, alpha: 1) : CGColor(red: 0, green: 0, blue: 1, alpha: 1)
                }
                .frame(width: 60, height: 40)
            }
            Spacer(minLength: 0)
        }
        .frame(width: 200, height: 60)
    }
}
func show(_ view: some View) -> NSView {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 200, height: 60), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view)
    window.makeKeyAndOrderFront(nil)
    return window.contentView!
}

/// The colour of the middle row of what the layers of a view draw: one letter for each column.
func row(_ view: NSView) -> [Character] {
    CATransaction.flush()
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = CGBitmapContextCreate(buffer.baseAddress, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue()
        view.layer!.render(in: context)
    }
    return (0 ..< width).map { x in
        let p = (height / 2 * width + x) * 4
        guard bytes[p + 3] > 128 else { return "." }
        return bytes[p] > 128 ? "r" : bytes[p + 1] > 128 ? "g" : "b"
    }
}
func columns(_ row: [Character], _ colour: Character) -> ClosedRange<Int>? {
    guard let first = row.firstIndex(of: colour), let last = row.lastIndex(of: colour) else { return nil }
    return first ... last
}

let model = Model()
let view = show(Content(model: model))
spin(0.5)
check(!updates.isEmpty && updates.allSatisfy { type(of: $0.layer) == ColorLayer.self }, "the layer has the requested class")
check(columns(row(view), "r") == 50 ... 109, "the layer is in the place of the view: \(String(row(view)))")

let first = updates.last?.layer
updates = []
model.red = false
spin(0.3)
check(!updates.isEmpty && updates.last?.red == false, "the function runs when the view changes (\(updates.count) times)")
check(updates.allSatisfy { $0.layer === first }, "it gets the same layer")
check(columns(row(view), "b") == 50 ... 109, "the change shows: \(String(row(view)))")
updates = []
spin(0.3)
check(updates.isEmpty, "it does not run when nothing changes")

model.shown = false
spin(0.3)
check(columns(row(view), "b") == nil, "the layer goes away with the view")
model.shown = true
model.red = true
spin(0.3)
check(columns(row(view), "r") == 50 ... 109, "it comes back")
check(!updates.isEmpty && updates.allSatisfy { $0.main }, "the function runs on the main thread")

print(failures == 0 ? "PASS: swiftui_gui_ca_layer_view" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
