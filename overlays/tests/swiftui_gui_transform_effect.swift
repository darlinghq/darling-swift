// Copyright (C) 2026 Darling contributors
//
// transformEffect(_:) draws a view through an affine transform and leaves its neighbours where they are. The pixels and
// frames are those that macOS 26.7.3 gives for the same views. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh.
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
/// The colours of a row of pixels of a hosted view on white, as runs: "r40 b20 w100". Mixed colours are "?".
func runs(_ view: NSView, _ y: Int) -> String {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: .init(width), pixelsHigh: .init(height), bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: "NSDeviceRGBColorSpace", bytesPerRow: .init(width * 4), bitsPerPixel: 32)!
    let pixels = image.bitmapData()!
    for i in 0..<width * height * 4 { pixels[i] = 255 }
    // The first row of the image is the top of the view.
    let context = NSGraphicsContext(bitmapImageRep: image)!.cgContext
    context.concatenate(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(height)))
    view.layer?.render(in: context)
    var runs: [(colour: String, length: Int)] = []
    for x in 0..<width {
        let p = pixels + (y * width + x) * 4
        let colour = switch (p[0], p[1], p[2]) {
        case (255, 0, 0): "r"
        case (0, 255, 0): "g"
        case (0, 0, 255): "b"
        case (255, 255, 255): "w"
        default: "?"
        }
        if runs.last?.colour == colour { runs[runs.count - 1].length += 1 } else { runs.append((colour, 1)) }
    }
    return runs.map { "\($0.colour)\($0.length)" }.joined(separator: " ")
}
var windows: [NSWindow] = []
var frame = CGRect.zero
/// Hosts a blue view with the transform between a red and a green one, and checks rows of pixels and the frame that the
/// content of the blue view sees.
func expect(_ transform: CGAffineTransform, in direction: LayoutDirection = .leftToRight, _ wanted: [Int: String], frame wantedFrame: CGRect, _ label: String) {
    let hosting = NSHostingView(rootView: HStack(alignment: .top, spacing: 0) {
        Color(red: 1, green: 0, blue: 0).frame(width: 40, height: 20)
        GeometryReader { geometry in
            let _ = frame = geometry.frame(in: .global)
            Color(red: 0, green: 0, blue: 1)
        }.frame(width: 40, height: 20).transformEffect(transform)
        Color(red: 0, green: 1, blue: 0).frame(width: 40, height: 20)
    }.environment(\.layoutDirection, direction).frame(width: CGFloat(width), height: CGFloat(height), alignment: .topLeading))
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    for old in windows { old.contentView = nil; old.orderOut(nil) }
    window.makeKeyAndOrderFront(nil)
    windows.append(window)
    let end = Date(timeIntervalSinceNow: 3)
    var found: [Int: String] = [:]
    repeat {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        found = Dictionary(uniqueKeysWithValues: wanted.keys.map { ($0, runs(hosting, $0)) })
    } while found != wanted && Date() < end
    check(found == wanted, "\(label) \(found.sorted { $0.key < $1.key })")
    check(frame == wantedFrame, "\(label): the frame of the content \(frame)")
}

let neighbours = "r40 w40 g40 w40"
expect(CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 10, ty: 25), [10: neighbours, 24: "w160", 25: "w50 b40 w70", 44: "w50 b40 w70", 45: "w160"],
    frame: CGRect(x: 50, y: 25, width: 40, height: 20), "a translation")
expect(CGAffineTransform(a: 0.5, b: 0, c: 0, d: 2, tx: 0, ty: 0), [10: "r40 b20 w20 g40 w40", 39: "w40 b20 w100", 40: "w160"],
    frame: CGRect(x: 40, y: 0, width: 20, height: 40), "a scale from the top left corner")
expect(CGAffineTransform(a: 1, b: 0, c: 1, d: 1, tx: 0, ty: 20), [10: neighbours, 22: "w42 ?1 b39 ?1 w77", 37: "w57 ?1 b39 ?1 w62"],
    frame: CGRect(x: 40, y: 20, width: 60, height: 20), "a skew")
expect(CGAffineTransform(a: 0.75, b: 0, c: 0, d: 1, tx: 10, ty: 25), in: .rightToLeft, [10: "g40 w40 r40 w40", 30: "w40 b30 w90"],
    frame: CGRect(x: 40, y: 25, width: 30, height: 20), "a right-to-left layout mirrors the transform")
expect(CGAffineTransform(a: 0, b: 0, c: 0, d: 0, tx: 0, ty: 0), [10: "r40 b40 g40 w40", 30: "w160"],
    frame: CGRect(x: 40, y: 0, width: 40, height: 20), "a transform without an inverse is ignored")

print(failures == 0 ? "PASS: swiftui_gui_transform_effect" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
