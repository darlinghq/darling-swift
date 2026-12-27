// Copyright (C) 2026 Darling contributors
//
// visualEffect(_:) moves and fades a view without moving its neighbours, and follows the size and position that its geometry
// proxy reports. The pixels and frames are those that macOS 26.7.3 gives for the same views. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh.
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

let width = 160, height = 60
/// The image of a hosted view on white, one string for each row: r, g and b are the colours of the dots, w is white, and b
/// at half opacity is h.
func rows(_ view: NSView) -> [String] {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: .init(width), pixelsHigh: .init(height), bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: "NSDeviceRGBColorSpace", bytesPerRow: .init(width * 4), bitsPerPixel: 32)!
    let pixels = image.bitmapData()!
    for i in 0..<width * height * 4 { pixels[i] = 255 }
    // The first row of the image is the top of the view.
    let context = NSGraphicsContext(bitmapImageRep: image)!.cgContext
    context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(height)))
    view.layer?.render(in: context)
    return (0..<height).map { y in
        String((0..<width).map { x -> Character in
            let p = pixels + (y * width + x) * 4
            switch (p[0], p[1], p[2]) {
            case (255, 0, 0): return "r"
            case (0, 255, 0): return "g"
            case (0, 0, 255): return "b"
            case (255, 255, 255): return "w"
            case (126...129, 126...129, 255): return "h"
            default: return "?"
            }
        })
    }
}
/// The bounding box of a colour, and whether the colour fills it.
func area(_ colour: Character, _ rows: [String]) -> String {
    let ys = rows.indices.filter { rows[$0].contains(colour) }
    guard let top = ys.first, let bottom = ys.last else { return "none" }
    let xs = ys.flatMap { y in rows[y].enumerated().filter { $0.element == colour }.map(\.offset) }
    let left = xs.min()!, right = xs.max()!
    let full = xs.count == (right - left + 1) * (bottom - top + 1)
    return "\(left),\(top) \(right - left + 1)x\(bottom - top + 1)" + (full ? "" : " with holes")
}
func settle(_ condition: () -> Bool) {
    let end = Date(timeIntervalSinceNow: 3)
    repeat { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) } while !condition() && Date() < end
}
var windows: [NSWindow] = []
func host(_ content: some View) -> NSView {
    let hosting = NSHostingView(rootView: content.frame(width: CGFloat(width), height: CGFloat(height), alignment: .topLeading))
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    windows.append(window)
    return hosting
}
/// Checks where the red, green and blue dots are drawn, and where a blue dot is at half opacity.
func expect(_ hosting: NSView, red: String = "0,0 40x20", green: String = "80,0 40x20", blue: String = "none", half: String = "none", _ label: String) {
    let wanted = [red, green, blue, half]
    var found: [String] = []
    settle {
        let image = rows(hosting)
        found = ["r", "g", "b", "h"].map { area($0, image) }
        return found == wanted
    }
    check(found == wanted, "\(label) \(found)")
}

let red = Color(red: 1, green: 0, blue: 0), green = Color(red: 0, green: 1, blue: 0), blue = Color(red: 0, green: 0, blue: 1)
func dot(_ color: Color) -> some View { color.frame(width: 40, height: 20) }
/// A view between two others in a row.
func row(_ content: some View) -> some View { HStack(alignment: .top, spacing: 0) { dot(red); content; dot(green) } }

expect(host(row(dot(blue))), blue: "40,0 40x20", "without an effect")
expect(host(row(dot(blue).visualEffect { content, _ in content })), blue: "40,0 40x20", "the empty effect changes nothing")
expect(host(row(dot(blue).visualEffect { content, _ in content.offset(x: 10, y: 25) })), blue: "50,25 40x20", "an offset moves only the view")
expect(host(row(dot(blue).visualEffect { content, _ in content.offset(y: 25) })), blue: "40,25 40x20", "an offset is 0 by default")
expect(host(row(dot(blue).visualEffect { content, geometry in content.offset(x: geometry.size.width, y: geometry.size.height) })),
    blue: "80,20 40x20", "an offset by the size of the view")
expect(host(row(dot(blue).visualEffect { content, _ in content.offset(x: 10, y: 25) }).environment(\.layoutDirection, .rightToLeft)),
    red: "80,0 40x20", green: "0,0 40x20", blue: "30,25 40x20", "an offset in a right-to-left layout")
expect(host(row(dot(blue).visualEffect { content, _ in content.opacity(0.5) })), half: "40,0 40x20", "half opacity")
expect(host(row(dot(blue).visualEffect { content, _ in content.opacity(0) })), "zero opacity")
expect(host(row(dot(blue).visualEffect { content, _ in content.opacity(0.625).opacity(0.8) })), half: "40,0 40x20", "opacities multiply")
expect(host(row(dot(blue).visualEffect { content, _ in content.offset(y: 20).opacity(0.5).offset(x: 5) })), half: "45,20 40x20", "effects add up")
expect(host(HStack(alignment: .top, spacing: 0) {
    Group { dot(red); dot(green) }.visualEffect { content, geometry in content.offset(y: geometry.frame(in: .global).minX / 2) }
}), green: "40,20 40x20", "each view of a group has its own effect")

// The proxy has the frame without the view's own effect; the content of the view and inner effects see the moved one.
nonisolated(unsafe) var frames: [String: CGRect] = [:]
let nested = host(row(GeometryReader { geometry in
    let _ = frames["content"] = geometry.frame(in: .global)
    blue
}.frame(width: 40, height: 20).visualEffect { content, geometry in
    frames["inner"] = geometry.frame(in: .global)
    return content.offset(y: 20)
}.visualEffect { content, geometry in
    frames["outer"] = geometry.frame(in: .global)
    return content.offset(y: 10)
}))
expect(nested, blue: "40,30 40x20", "nested effects")
for (name, y) in [("outer", 0.0), ("inner", 10), ("content", 30)] {
    check(frames[name] == CGRect(x: 40, y: y, width: 40, height: 20), "the \(name) frame \(String(describing: frames[name]))")
}

// The effect follows the view when it moves and resizes, and the values that its closure captures.
struct Shape: Equatable { var gap = 20.0, width = 40.0, alpha = 0.0125 }
var change: ((Shape) -> Void)?
struct Moving: View {
    @State var shape = Shape()
    var body: some View {
        change = { shape = $0 }
        let alpha = shape.alpha
        return HStack(alignment: .top, spacing: 0) {
            red.frame(width: shape.gap, height: 20)
            blue.frame(width: shape.width, height: 20).visualEffect { content, geometry in
                content.offset(y: geometry.frame(in: .global).minX / 2).opacity(geometry.size.width * alpha)
            }
            dot(green)
        }
    }
}
let moving = host(Moving())
expect(moving, red: "0,0 20x20", green: "60,0 40x20", half: "20,10 40x20", "the first geometry")
change?(Shape(gap: 60))
expect(moving, red: "0,0 60x20", green: "100,0 40x20", half: "60,30 40x20", "a new position")
change?(Shape(gap: 60, width: 80))
expect(moving, red: "0,0 60x20", green: "140,0 20x20", blue: "60,30 80x20", "a new size")
change?(Shape(gap: 60, width: 80, alpha: 0.00625))
expect(moving, red: "0,0 60x20", green: "140,0 20x20", half: "60,30 80x20", "a new captured value")

print(failures == 0 ? "PASS: swiftui_gui_visual_effect" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
