// Copyright (C) 2026 Darling contributors
//
// A text is painted with a gradient or an image as its foreground style, for all or for some of its runs, and a style with a
// shadow. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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
func window(_ view: some View, inspect: (CALayer) -> Void = { _ in }) -> Pixels {
    let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: 100, y: 100), size: size), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
    window.makeKeyAndOrderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
    CATransaction.flush()
    let pixels = Pixels { window.contentView!.layer!.render(in: $0) }
    inspect(window.contentView!.layer!)
    window.orderOut(nil)
    return pixels
}
/// What `ImageRenderer` makes of the view.
@MainActor func image(_ view: some View) -> Pixels {
    let image = ImageRenderer(content: view.frame(width: size.width, height: size.height)).cgImage
    return Pixels { context in image.map { CGContextDrawImage(context, CGRect(origin: .zero, size: size), $0) } }
}
let gradient = LinearGradient(gradient: Gradient(colors: [Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 0, blue: 1)]), startPoint: .leading, endPoint: .trailing)

let pattern = Image(nsImage: NSImage(size: NSSize(width: 4, height: 4), flipped: false) { NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1).setFill(); $0.fill(); return true })
let green = Color(red: 0, green: 1, blue: 0)
/// The offsets of the shadows in a tree of layers.
func offsets(of layer: CALayer) -> [CGSize] {
    (layer.shadowOpacity > 0 ? [layer.shadowOffset] : []) + (layer.sublayers ?? []).flatMap { offsets(of: $0) }
}
func text(_ content: Text) -> Text { content.font(.system(size: 30)) }
MainActor.assumeIsolated {
    for (name, draw) in [("a window", { window($0) }), ("ImageRenderer", { image($0) })] as [(String, @MainActor (AnyView) -> Pixels)] {
        let plain = draw(AnyView(text(Text("gMMMMj")).italic())), painted = draw(AnyView(text(Text("gMMMMj")).italic().foregroundStyle(gradient)))
        check(same(plain, painted), "\(name): the gradient has the shape of the text")
        check(painted.red != nil && painted.blue != nil && painted.red!.upperBound < painted.blue!.lowerBound, "\(name): from red to blue (\(String(describing: painted.red)), \(String(describing: painted.blue)))")
        check(draw(AnyView(text(Text("MM")).foregroundStyle(.image(pattern)))).green != nil, "\(name): an image paints the text")
        let container = draw(AnyView(HStack { text(Text("MMMM")) }.foregroundStyle(gradient)))
        check(container.red != nil && container.blue != nil, "\(name): the gradient of a container paints the text (\(String(describing: container.red)), \(String(describing: container.blue)))")
        check(draw(AnyView(HStack { text(Text("MM")) }.foregroundStyle(.image(pattern)))).green != nil, "\(name): and so does its image")

        let all = draw(AnyView(text(Text("MMMM")))), some = draw(AnyView(text(Text("M\(Text("MM").foregroundColor(green))M")).foregroundStyle(gradient)))
        check(same(all, some), "\(name): runs with other styles have their place")
        check(some.red != nil && some.green != nil && some.blue != nil && some.red!.upperBound < some.green!.lowerBound && some.green!.upperBound < some.blue!.lowerBound,
              "\(name): a run keeps its own color (\(String(describing: some.red)), \(String(describing: some.green)), \(String(describing: some.blue)))")
        let one = draw(AnyView(text(Text("M\(Text("MM").foregroundStyle(gradient))M")).foregroundColor(green)))
        check(same(all, one) && one.green != nil && (one.red != nil || one.blue != nil), "\(name): a run has a gradient of its own")
        let line = draw(AnyView(text(Text("MMMM")).underline(color: green).foregroundStyle(gradient)))
        check(line.green != nil && line.red != nil && line.blue != nil, "\(name): an underline keeps its color")
    }
    let drop = AnyShapeStyle(Color(red: 1, green: 0, blue: 0).shadow(.drop(color: green, radius: 2, x: 0, y: 25)))
    for (name, style) in [("a color", drop), ("a gradient", AnyShapeStyle(gradient.shadow(.drop(color: green, radius: 2, x: 0, y: 25))))] {
        var shadows: [CGSize] = []
        let pixels = window(text(Text("MM")).foregroundStyle(style)) { shadows = offsets(of: $0) }
        check(pixels.red != nil && shadows == [CGSize(width: 0, height: 25)], "\(name) with a shadow is drawn and has it once (\(shadows))")
    }
}

print(failures == 0 ? "PASS: swiftui_gui_text_gradient_style" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
