// Copyright (C) 2026 Darling contributors
//
// GraphicsContext in a Canvas: transforms compose in the documented order, clip shapes intersect and stay where they were
// added, a copy of a context has a state of its own, and gradient shadings reach their end colors. Reads pixels back. Needs
// a window server (X11 or Wayland); run by run_swiftui_gui.sh.
//
// Everything below the first MARK passes on macOS 26.7.3 (arm64) too, with an ImageRenderer in place of render().
import AppKit
import CoreGraphics
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared

func find(_ name: String, in view: NSView) -> NSView? {
    String(describing: type(of: view)).contains(name) ? view : view.subviews.lazy.compactMap { find(name, in: $0) }.first
}

/// Draws into a canvas of the size and returns its pixels, premultiplied RGBA with the top row first.
func render(_ width: Int, _ height: Int, _ body: @escaping (inout GraphicsContext, CGSize) -> Void) -> [UInt8] {
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    let hosting = NSHostingView(rootView: Canvas(renderer: body).frame(width: CGFloat(width), height: CGFloat(height)))
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.orderFront(nil)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
    hosting.layoutSubtreeIfNeeded()
    defer { window.close() }
    guard let surface = find("SurfaceView", in: hosting) else { return pixels }
    let context = CGBitmapContextCreate(&pixels, width, height, 8, width * 4, CGColorSpace(name: CGColorSpace.sRGB)!,
        CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.setCurrent(NSGraphicsContext(cgContext: context, flipped: true))
    surface.draw(surface.bounds)
    NSGraphicsContext.restoreGraphicsState()
    return pixels
}

// MARK: - Helpers

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
    CGRect(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
}

let red = Color(.sRGB, red: 1, green: 0, blue: 0, opacity: 1)
let green = Color(.sRGB, red: 0, green: 1, blue: 0, opacity: 1)
let blue = Color(.sRGB, red: 0, green: 0, blue: 1, opacity: 1)

/// Checks the pixels at the points, with a tolerance for rounding.
func check(_ label: String, _ width: Int, _ height: Int, _ expected: [(Int, Int, [Int])], tolerance: Int = 8,
           _ body: @escaping (inout GraphicsContext, CGSize) -> Void) {
    let pixels = render(width, height, body)
    let found = expected.map { x, y, _ in (0..<4).map { Int(pixels[(y * width + x) * 4 + $0]) } }
    let matches = zip(found, expected).allSatisfy { zip($0, $1.2).allSatisfy { abs($0 - $1) <= tolerance } }
    check(matches, matches ? label : "\(label): expected \(expected), found \(found)")
}

let clear = [0, 0, 0, 0], opaqueRed = [255, 0, 0, 255], opaqueGreen = [0, 255, 0, 255], opaqueBlue = [0, 0, 255, 255]

// MARK: - Transforms

check(MemoryLayout<GraphicsContext>.size == MemoryLayout<UnsafeRawPointer>.size, "a context is one reference")

func near(_ a: CGAffineTransform, _ b: [Double]) -> Bool {
    zip([a.a, a.b, a.c, a.d, a.tx, a.ty].map { Double($0) }, b).allSatisfy { abs($0 - $1) < 1e-9 }
}

_ = render(100, 60) { context, _ in
    check(near(context.transform, [1, 0, 0, 1, 0, 0]), "a canvas starts with the identity transform")
    context.translateBy(x: 10, y: 20)
    check(near(context.transform, [1, 0, 0, 1, 10, 20]), "translateBy")
    context.scaleBy(x: 2, y: 3)
    check(near(context.transform, [2, 0, 0, 3, 10, 20]), "scaleBy applies before the existing transform")
    context.rotate(by: .degrees(90))
    check(near(context.transform, [0, 3, -2, 0, 10, 20]), "rotate applies before the existing transform")
    context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 5, ty: 7))
    check(near(context.transform, [0, 3, -2, 0, -4, 35]), "concatenate applies before the existing transform")

    var copy = context
    copy.scaleBy(x: 2, y: 2)
    copy.opacity = 0.5
    check(near(copy.transform, [0, 6, -4, 0, -4, 35]) && copy.opacity == 0.5, "a copy changes")
    check(near(context.transform, [0, 3, -2, 0, -4, 35]) && context.opacity == 1, "the copied context doesn't")
}

// The unit square lands at x 6...8 (rotated and scaled by 2), y 20...23.
check("a transformed fill", 20, 40, [(7, 21, opaqueRed), (9, 21, clear), (7, 24, clear), (11, 21, clear)]) { context, _ in
    context.translateBy(x: 10, y: 20)
    context.scaleBy(x: 2, y: 3)
    context.rotate(by: .degrees(90))
    context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 1))
    context.fill(Path(rect(0, 0, 1, 1)), with: .color(red))
}

// MARK: - Clipping

check("a copy has clip shapes of its own", 40, 40,
      [(5, 5, opaqueGreen), (15, 15, opaqueBlue), (25, 25, opaqueBlue), (35, 35, clear)]) { context, _ in
    var masked = context
    masked.clip(to: Path(rect(0, 0, 20, 20)))
    masked.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
    context.fill(Path(rect(10, 10, 20, 20)), with: .color(blue))
}
check("clip shapes intersect", 40, 40, [(5, 5, clear), (15, 15, opaqueGreen), (25, 25, clear)]) { context, _ in
    context.clip(to: Path(rect(0, 0, 20, 20)))
    context.clip(to: Path(rect(10, 10, 20, 20)))
    context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
}
check("a clip shape stays when the transform changes", 40, 40, [(5, 5, clear), (15, 15, opaqueGreen), (25, 25, clear)]) { context, _ in
    context.translateBy(x: 10, y: 10)
    context.clip(to: Path(rect(0, 0, 10, 10)))
    context.transform = CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
    context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
}
check("an inverse clip shape", 40, 40, [(5, 5, opaqueGreen), (15, 15, clear), (25, 25, opaqueGreen), (39, 39, opaqueGreen)]) { context, _ in
    context.clip(to: Path(rect(10, 10, 10, 10)), options: .inverse)
    context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
}

/// Two squares that overlap in 10...20.
let overlapping: Path = {
    var path = Path()
    path.addRect(rect(0, 0, 20, 20))
    path.addRect(rect(10, 10, 20, 20))
    return path
}()
for (name, isEvenOdd, isInverse, colors) in [
    ("winding", false, false, [opaqueGreen, opaqueGreen, opaqueGreen, clear]),
    ("even-odd", true, false, [opaqueGreen, clear, opaqueGreen, clear]),
    ("inverse winding", false, true, [clear, clear, clear, opaqueGreen]),
    ("inverse even-odd", true, true, [clear, opaqueGreen, clear, opaqueGreen]),
] {
    check("a clip shape that overlaps itself, \(name)", 40, 40, zip([5, 15, 25, 35], colors).map { ($0, $0, $1) }) { context, _ in
        context.clip(to: overlapping, style: FillStyle(eoFill: isEvenOdd), options: isInverse ? .inverse : GraphicsContext.ClipOptions())
        context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
    }
}
check("an empty clip shape", 40, 40, [(5, 5, clear), (20, 20, clear)]) { context, _ in
    context.clip(to: Path())
    context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
}
check("an empty inverse clip shape", 40, 40, [(5, 5, opaqueGreen), (20, 20, opaqueGreen)]) { context, _ in
    context.clip(to: Path(), options: .inverse)
    context.fill(Path(rect(0, 0, 40, 40)), with: .color(green))
}

// MARK: - Gradients

let gradient = Gradient(colors: [red, blue])
func row(_ colors: [(Int, [Int])]) -> [(Int, Int, [Int])] { colors.map { ($0, 5, $1) } }
let third = [166, 0, 89, 255], twoThirds = [81, 0, 175, 255]

// From x = 20 to x = 50, linear and radial around (0, 5).
for (name, options, colors) in [
    ("", GraphicsContext.GradientOptions(), [(0, opaqueRed), (18, opaqueRed), (30, third), (51, opaqueBlue), (99, opaqueBlue)]),
    (", repeat", .repeat, [(0, third), (10, twoThirds), (18, [10, 0, 245, 255]), (21, [246, 0, 9, 255]), (60, third), (70, twoThirds), (90, third)]),
    (", mirror", .mirror, [(0, [89, 0, 166, 255]), (10, [174, 0, 81, 255]), (30, third), (60, [89, 0, 166, 255]), (70, [174, 0, 81, 255]), (90, third)]),
    (", repeat and mirror", [.repeat, .mirror], [(0, [89, 0, 166, 255]), (10, [174, 0, 81, 255]), (30, third), (60, [89, 0, 166, 255]), (90, third)]),
    (", linear color", .linearColor, [(0, opaqueRed), (30, [210, 0, 159, 255]), (99, opaqueBlue)]),
] as [(String, GraphicsContext.GradientOptions, [(Int, [Int])])] {
    check("a linear gradient" + name, 100, 10, row(colors)) { context, _ in
        context.fill(Path(rect(0, 0, 100, 10)), with: .linearGradient(
            gradient, startPoint: CGPoint(x: 20, y: 0), endPoint: CGPoint(x: 50, y: 0), options: options))
    }
    check("a radial gradient" + name, 100, 10, row(colors)) { context, _ in
        context.fill(Path(rect(0, 0, 100, 10)), with: .radialGradient(
            gradient, center: CGPoint(x: 0, y: 5), startRadius: 20, endRadius: 50, options: options))
    }
}

func stripe(_ label: String, _ start: Double, _ end: Double, _ colors: [(Int, [Int])], _ gradient: Gradient = gradient) {
    check("a linear gradient " + label, 100, 10, row(colors)) { context, _ in
        context.fill(Path(rect(0, 0, 100, 10)), with: .linearGradient(
            gradient, startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: end, y: 0)))
    }
}
stripe("that runs backward", 50, 20, [(18, opaqueBlue), (30, [89, 0, 165, 255]), (51, opaqueRed)])
stripe("with inner stops", 0, 100, [(10, opaqueRed), (30, [226, 0, 27, 255]), (90, opaqueBlue)],
       Gradient(stops: [.init(color: red, location: 0.25), .init(color: blue, location: 0.75)]))
stripe("with one stop", 20, 50, [(0, opaqueRed), (50, opaqueRed), (99, opaqueRed)], Gradient(colors: [red]))
stripe("without stops", 20, 50, [(0, clear), (50, clear), (99, clear)], Gradient(colors: []))
// Not documented, as on macOS 26.7.3.
stripe("without a length", 50, 50, [(0, opaqueBlue), (50, opaqueBlue), (99, opaqueBlue)])
check("a radial gradient with equal radii", 100, 10, row([(0, opaqueBlue), (28, opaqueBlue), (32, opaqueRed), (99, opaqueRed)])) { context, _ in
    context.fill(Path(rect(0, 0, 100, 10)), with: .radialGradient(
        gradient, center: CGPoint(x: 0, y: 5), startRadius: 30, endRadius: 30))
}
check("a radial gradient that runs inward", 100, 10, row([(10, opaqueBlue), (30, [89, 0, 165, 255]), (60, opaqueRed)])) { context, _ in
    context.fill(Path(rect(0, 0, 100, 10)), with: .radialGradient(
        gradient, center: CGPoint(x: 0, y: 5), startRadius: 50, endRadius: 20))
}
check("a gradient follows the transform", 100, 10, row([(18, opaqueRed), (30, third), (51, opaqueBlue)])) { context, _ in
    context.scaleBy(x: 2, y: 1)
    context.fill(Path(rect(0, 0, 50, 10)), with: .linearGradient(
        gradient, startPoint: CGPoint(x: 10, y: 0), endPoint: CGPoint(x: 25, y: 0)))
}
check("a gradient with the context's opacity", 100, 10, row([(10, [128, 0, 0, 128]), (30, [83, 0, 44, 128]), (60, [0, 0, 128, 128])])) { context, _ in
    context.opacity = 0.5
    context.fill(Path(rect(0, 0, 100, 10)), with: .linearGradient(
        gradient, startPoint: CGPoint(x: 20, y: 0), endPoint: CGPoint(x: 50, y: 0)))
}
check("a gradient fills only the path", 100, 10, [(5, 5, clear), (15, 5, opaqueRed), (30, 5, third), (30, 1, clear), (60, 5, clear)]) { context, _ in
    context.fill(Path(rect(10, 3, 45, 5)), with: .linearGradient(
        gradient, startPoint: CGPoint(x: 20, y: 0), endPoint: CGPoint(x: 50, y: 0)))
}
check("a gradient outlines a path", 100, 20, [(30, 1, clear), (30, 5, third), (30, 10, clear), (30, 15, third), (90, 10, opaqueBlue)]) { context, _ in
    context.stroke(Path(rect(10, 5, 80, 10)), with: .linearGradient(
        gradient, startPoint: CGPoint(x: 20, y: 0), endPoint: CGPoint(x: 50, y: 0)), lineWidth: 4)
}

print(failures == 0 ? "PASS: swiftui_gui_graphics_context" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
