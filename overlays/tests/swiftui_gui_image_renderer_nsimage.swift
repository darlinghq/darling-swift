// Copyright (C) 2026 Darling contributors
//
// ImageRenderer.nsImage has the size of the view in points and as many pixels as the scale asks for, and is nil for a view without a size.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
//
// The sizes in points are those of macOS 26.7.3.
import AppKit
import CoreGraphics
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared

/// The premultiplied RGBA pixels of the image, drawn into a bitmap of the size, with the top row first.
func pixels(_ image: NSImage, _ width: Int, _ height: Int) -> [[UInt8]] {
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let context = CGBitmapContextCreate(&bytes, width, height, 8, width * 4, CGColorSpace(name: CGColorSpace.sRGB)!,
        CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.setCurrent(NSGraphicsContext(cgContext: context, flipped: false))
    image.draw(in: NSRect(x: 0, y: 0, width: width, height: height), from: .zero, operation: .copy, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    return stride(from: 0, to: bytes.count, by: 4).map { Array(bytes[$0..<$0 + 4]) }
}

let red = Color(.sRGB, red: 1, green: 0, blue: 0), blue = Color(.sRGB, red: 0, green: 0, blue: 1)

MainActor.assumeIsolated {
    // Red over blue, 10 x 20 points.
    let renderer = ImageRenderer(content: VStack(spacing: 0) {
        red.frame(width: 10, height: 10)
        blue.frame(width: 10, height: 10)
    })
    for (scale, width, height) in [(1.0, 10, 20), (2.0, 20, 40), (0.5, 5, 10)] {
        renderer.scale = CGFloat(scale)
        guard let image = renderer.nsImage else {
            check(false, "an image at scale \(scale)")
            continue
        }
        check(image.size == NSSize(width: 10, height: 20), "the size is in points at scale \(scale) (\(image.size))")
        let drawn = pixels(image, width, height)
        check(drawn[0] == [255, 0, 0, 255] && drawn[drawn.count - 1] == [0, 0, 255, 255],
              "the top is red and the bottom blue at scale \(scale) (\(drawn[0]), \(drawn[drawn.count - 1]))")
    }

    // Columns of half a point only stay apart in a bitmap with two pixels per point.
    let columns = ImageRenderer(content: HStack(spacing: 0) {
        red.frame(width: 0.5, height: 1)
        blue.frame(width: 0.5, height: 1)
        red.frame(width: 0.5, height: 1)
        blue.frame(width: 0.5, height: 1)
    })
    columns.scale = 2
    if let image = columns.nsImage {
        let row = Array(pixels(image, 4, 2)[0..<4])
        check(image.size == NSSize(width: 2, height: 1) && row == [[255, 0, 0, 255], [0, 0, 255, 255], [255, 0, 0, 255], [0, 0, 255, 255]],
              "half points have their own pixels at scale 2 (\(image.size), \(row))")
    } else {
        check(false, "an image of half points")
    }

    let fractional = ImageRenderer(content: red.frame(width: 10.5, height: 20)).nsImage
    check(fractional?.size == NSSize(width: 10.5, height: 20), "a fractional size stays (\(String(describing: fractional?.size)))")
    check(ImageRenderer(content: red.frame(width: 0, height: 0)).nsImage == nil, "a view without a size has no image")
}

print(failures == 0 ? "PASS: swiftui_gui_image_renderer_nsimage" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
