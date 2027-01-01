// Copyright (C) 2026 Darling contributors
//
// ImageRenderer applies the mask of a view: a shape, a text, and a mask that is not in the corner of the view. Needs a window
// server (X11 or Wayland); run by run_swiftui_gui.sh.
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

let size = CGSize(width: 160, height: 60)
struct Pixels {
    var bytes = [UInt8](repeating: 0, count: Int(size.width * size.height) * 4)
    /// Draws into a bitmap of the size of the view.
    init(_ draw: (CGContext) -> Void) {
        bytes.withUnsafeMutableBytes { buffer in
            draw(CGBitmapContextCreate(buffer.baseAddress, Int(size.width), Int(size.height), 8, Int(size.width) * 4, CGColorSpaceCreateDeviceRGB(),
                CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue())
        }
    }
    var alpha: [UInt8] { stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] } }
    /// The columns in which a color prevails in a pixel that is nearly opaque.
    func columns(_ prevails: (_ red: Int, _ green: Int, _ blue: Int) -> Bool) -> ClosedRange<Int>? {
        var found: [Int] = []
        for pixel in 0 ..< bytes.count / 4 where bytes[pixel * 4 + 3] > 200 {
            let red = Int(bytes[pixel * 4]), green = Int(bytes[pixel * 4 + 1]), blue = Int(bytes[pixel * 4 + 2])
            if prevails(red, green, blue) { found.append(pixel % Int(size.width)) }
        }
        return found.min().map { $0 ... found.max()! }
    }
    var red: ClosedRange<Int>? { columns { $0 > $1 + 40 && $0 > $2 + 40 } }
    var green: ClosedRange<Int>? { columns { $1 > $0 + 40 && $1 > $2 + 40 } }
    var blue: ClosedRange<Int>? { columns { $2 > $0 + 40 && $2 > $1 + 40 } }
}
/// Whether both draw something, with the same shape.
func same(_ a: Pixels, _ b: Pixels) -> Bool {
    guard a.alpha.contains(where: { $0 > 200 }) else { return false }
    return zip(a.alpha, b.alpha).allSatisfy { abs(Int($0) - Int($1)) <= 8 }
}
/// What a window shows of the view.
func window(_ view: some View) -> Pixels {
    let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: 100, y: 100), size: size), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
    window.makeKeyAndOrderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
    CATransaction.flush()
    let pixels = Pixels { window.contentView!.layer!.render(in: $0) }
    window.orderOut(nil)
    return pixels
}
/// What `ImageRenderer` makes of the view.
@MainActor func image(_ view: some View) -> Pixels {
    let image = ImageRenderer(content: view.frame(width: size.width, height: size.height)).cgImage
    return Pixels { context in image.map { CGContextDrawImage(context, CGRect(origin: .zero, size: size), $0) } }
}
let gradient = LinearGradient(gradient: Gradient(colors: [Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 0, blue: 1)]), startPoint: .leading, endPoint: .trailing)

MainActor.assumeIsolated {
    let red = Color(red: 1, green: 0, blue: 0), text = Text("Mask").font(.system(size: 30))
    check(same(image(red.mask { text }), image(text)), "a text masks a color")
    check(image(red.mask { text }).red != nil, "which keeps its color")
    let ring = Circle().stroke(lineWidth: 6)
    check(same(image(red.mask { ring.opacity(1) }), image(ring)), "a stroke masks a color")
    let corner = image(red.mask(alignment: .bottomTrailing) { text.frame(width: 80, height: 30) })
    check(same(corner, image(ZStack(alignment: .bottomTrailing) { Color.clear; text.frame(width: 80, height: 30) })), "a mask has its place")
    check(!image(red.mask { Text("") }).alpha.contains { $0 > 0 }, "an empty mask hides the view")
}

print(failures == 0 ? "PASS: swiftui_gui_image_renderer_mask" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
