// Copyright (C) 2026 Darling contributors
//
// An image of a bundle is shown with the pixels of the display: its "@2x" bitmap or a vector image drawn for it at a scale of 2, and
// at once after the scale changes. A bitmap that exists only for a scale of 1 keeps its own pixels. The size in points is the same.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import QuartzCore
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func bitmap(_ pixels: Int, blue: Bool) -> NSImageRep {
    var bytes = [[UInt8]](repeating: blue ? [0, 0, 255, 255] : [255, 0, 0, 255], count: pixels * pixels).flatMap { $0 }
    let image = bytes.withUnsafeMutableBytes {
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        return CGBitmapContextCreate($0.baseAddress, pixels, pixels, 8, pixels * 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue().makeImage()!
    }
    let representation = NSBitmapImageRep(cgImage: image)
    representation.size = NSSize(width: 20, height: 20)
    return representation
}

// "pair" is red at a scale of 1 and blue at 2, "single" is red and only for 1, "vector" is drawn for any scale.
final class Images: Bundle, @unchecked Sendable {
    override func image(forResource name: NSImage.Name) -> NSImage? {
        let size = NSSize(width: 20, height: 20)
        if name == "vector" {
            return NSImage(size: size, flipped: false) { rect in
                NSBezierPath(ovalIn: rect).fill()
                return true
            }
        }
        let image = NSImage(size: size)
        image.addRepresentation(bitmap(20, blue: false))
        if name == "pair" { image.addRepresentation(bitmap(40, blue: true)) }
        return image
    }
}

final class Model: ObservableObject {
    @Published var scale: CGFloat?
}

struct Content: View {
    @ObservedObject var model: Model
    @Environment(\.displayScale) var windowScale
    let bundle: Bundle

    var body: some View {
        HStack(spacing: 0) {
            Image("pair", bundle: bundle)
            Image("single", bundle: bundle)
            Image("vector", bundle: bundle)
        }
        .environment(\.displayScale, model.scale ?? windowScale)
    }
}

struct Shown: Equatable, CustomStringConvertible {
    var width: CGFloat, pixels: Int, blue: Bool
    var description: String { "\(width) points, \(pixels) pixels\(blue ? ", blue" : "")" }
}

// What the layers of the images show, from left to right.
func shown(in view: NSView) -> [Shown] {
    var found: [(CGFloat, Shown)] = []
    func visit(_ layer: CALayer) {
        if let contents = layer.contents, CFGetTypeID(contents as CFTypeRef) == CGImageGetTypeID() {
            let image = contents as! CGImage
            var pixel = [UInt8](repeating: 0, count: 4)
            pixel.withUnsafeMutableBytes {
                let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
                CGBitmapContextCreate($0.baseAddress, 1, 1, 8, 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue()
                    .draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            }
            found.append((layer.convert(layer.bounds, to: view.layer).minX, Shown(width: layer.bounds.width, pixels: image.width, blue: pixel[2] > 127)))
        }
        layer.sublayers?.forEach(visit)
    }
    visit(view.layer!)
    return found.sorted { $0.0 < $1.0 }.map(\.1)
}

let one = [Shown(width: 20, pixels: 20, blue: false), Shown(width: 20, pixels: 20, blue: false), Shown(width: 20, pixels: 20, blue: false)]
let two = [Shown(width: 20, pixels: 40, blue: true), Shown(width: 20, pixels: 20, blue: false), Shown(width: 20, pixels: 40, blue: false)]

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)

let folder = FileManager.default.temporaryDirectory.appendingPathComponent("images-\(getpid()).bundle")
try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let model = Model()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 60, height: 20), styleMask: [.borderless], backing: .buffered, defer: false)
let view = NSHostingView(rootView: Content(model: model, bundle: Images(path: folder.path)!))
window.contentView = view
window.makeKeyAndOrderFront(nil)

func show(_ scale: CGFloat?) -> [Shown] {
    model.scale = scale
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.4))
    return shown(in: view)
}

let atFirst = show(nil), windowScale = window.backingScaleFactor
print("the scale of the window is \(windowScale)")
if windowScale == 1 || windowScale == 2 {
    check(atFirst == (windowScale == 1 ? one : two), "the images have the pixels of the window's display (\(atFirst))")
}
for scale in [1, 2, 1] as [CGFloat] {
    let images = show(scale)
    check(images == (scale == 1 ? one : two), "at a scale of \(scale): \(images)")
}

try? FileManager.default.removeItem(at: folder)
print(failures == 0 ? "PASS: swiftui_gui_named_image_scale" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
