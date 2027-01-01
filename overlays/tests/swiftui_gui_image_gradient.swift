// Copyright (C) 2026 Darling contributors
//
// A template image, and a symbol, is painted with a gradient as its foreground style. Needs a window server (X11 or Wayland);
// run by run_swiftui_gui.sh.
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

/// Opaque in its lower half.
let bitmap: CGImage = {
    let context = CGBitmapContextCreate(nil, 120, 40, 8, 480, CGColorSpaceCreateDeviceRGB(), CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
    CGContextSetRGBFillColor(context, 0, 0, 0, 1)
    CGContextFillRect(context, CGRect(x: 0, y: 0, width: 120, height: 20))
    return CGBitmapContextCreateImage(context)!.takeRetainedValue()
}()
MainActor.assumeIsolated {
    let template = Image(decorative: bitmap, scale: 1).renderingMode(.template), symbol = Image(systemName: "star.fill").resizable().frame(width: 50, height: 50)
    for (name, draw) in [("a window", { window($0) }), ("ImageRenderer", { image($0) })] as [(String, @MainActor (AnyView) -> Pixels)] {
        let plain = draw(AnyView(template.foregroundStyle(.red))), painted = draw(AnyView(template.foregroundStyle(gradient)))
        check(same(plain, painted), "\(name): the gradient has the shape of the image")
        check(painted.red?.lowerBound == 20 && painted.blue?.upperBound == 139, "\(name): from one edge to the other (\(String(describing: painted.red)), \(String(describing: painted.blue)))")
        let half = draw(AnyView(template.foregroundStyle(gradient).opacity(0.5)))
        check(half.alpha.max().map { abs(Int($0) - 128) < 4 } == true, "\(name): opacity applies (\(half.alpha.max()!))")
    }
    let plain = window(symbol.foregroundStyle(.red)), painted = window(symbol.foregroundStyle(gradient))
    check(same(plain, painted), "a symbol keeps its shape")
    check(painted.red != nil && painted.blue != nil, "and has both colors")
}

print(failures == 0 ? "PASS: swiftui_gui_image_gradient" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
