// Copyright (C) 2026 Lubos Dolezel
//
// ImageRenderer renders a view to a CGImage without a window: the proposed size and scale give the pixel size, a solid fill
// has the fill's colour and the AnyGradient of a colour (Color.gradient) is lighter or equal at the top than at the bottom
// as drawn from the colour at the lower end. Built from the public SwiftUI API; the same file compiles and passes with
// Apple's SwiftUI on a Mac. Run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func pixel(_ image: CGImage, x: Int, y: Int) -> (r: Int, g: Int, b: Int, a: Int)? {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let color = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { return nil }
    func byte(_ value: CGFloat) -> Int { Int((value * 255).rounded()) }
    return (byte(color.redComponent), byte(color.greenComponent), byte(color.blueComponent), byte(color.alphaComponent))
}

@MainActor func run() {
    let solid = ImageRenderer(content: Color(red: 1, green: 0, blue: 0).frame(width: 20, height: 10))
    solid.scale = 2
    if let image = solid.cgImage {
        check(image.width == 40 && image.height == 20, "pixel size follows the view size and the scale (\(image.width)x\(image.height))")
        if let p = pixel(image, x: 20, y: 10) { check(p.r > 200 && p.g < 60 && p.b < 30 && p.a > 250, "a solid fill keeps its colour (\(p))") }
        else { check(false, "pixel read") }
    } else { check(false, "a solid view renders an image") }

    let proposed = ImageRenderer(content: Color.blue)
    proposed.proposedSize = ProposedViewSize(width: 8, height: 6)
    proposed.scale = 1
    if let image = proposed.cgImage { check(image.width == 8 && image.height == 6, "proposed size gives the pixel size (\(image.width)x\(image.height))") }
    else { check(false, "a proposed size renders an image") }

    let gradient = ImageRenderer(content: Rectangle().fill(Color(red: 0.2, green: 0.2, blue: 0.2).gradient).frame(width: 10, height: 40))
    gradient.scale = 1
    if let image = gradient.cgImage, let top = pixel(image, x: 5, y: 1), let bottom = pixel(image, x: 5, y: 38) {
        check(top.r >= bottom.r && top.a > 250 && bottom.a > 250, "a colour gradient is not darker at the top (\(top.r) vs \(bottom.r))")
        check(abs(bottom.r - 51) <= 25, "the lower end keeps the colour (\(bottom.r))")
    } else { check(false, "a gradient renders an image") }
}

MainActor.assumeIsolated { run() }
print(failures == 0 ? "PASS: swiftui_gui_image_renderer" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
