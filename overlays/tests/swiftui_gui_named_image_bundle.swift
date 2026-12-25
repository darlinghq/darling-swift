// Copyright (C) 2026 Lubos Dolezel
//
// Image(_:bundle:) finds a named image in a bundle's resources. The image lays out at its size in points, a name the bundle
// does not have gives an empty image, and Image(_: ImageResource) gives the same image. Needs a window server (X11 or
// Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import DeveloperToolsSupport
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

// A bundle directory with one 7 x 5 point TIFF image in its resources.
let dir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("named-image-test-\(getpid()).bundle")
let resources = dir.appendingPathComponent("Contents/Resources")
try? FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
let drawn = NSImage(size: NSSize(width: 7, height: 5), flipped: false) { rect in
    NSColor.red.setFill()
    rect.fill()
    return true
}
let tiff: Data? = drawn.tiffRepresentation()
check(tiff != nil && (try? tiff!.write(to: resources.appendingPathComponent("dot.tiff"))) != nil, "the test image is written")
let bundle = Bundle(path: dir.path)!
check(bundle.image(forResource: "dot") != nil, "AppKit finds the image in the bundle")

let app = NSApplication.shared
func fittingSize<V: View>(_ view: V) -> CGSize {
    let hosting = NSHostingView(rootView: view)
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 100, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.5)
    let size = hosting.fittingSize
    window.close()
    return size
}

let named = fittingSize(Image("dot", bundle: bundle))
check(named == CGSize(width: 7, height: 5), "a named image of the bundle lays out at its size (\(named))")
let resource = fittingSize(Image(ImageResource(name: "dot", bundle: bundle)))
check(resource == named, "an image resource lays out as the image of its name (\(resource))")
let missing = fittingSize(Image("missing", bundle: bundle))
check(missing == .zero, "a name the bundle does not have gives an empty image (\(missing))")
let resizable = fittingSize(Image("dot", bundle: bundle).resizable().frame(width: 14, height: 10))
check(resizable == CGSize(width: 14, height: 10), "the named image can be resized (\(resizable))")

try? FileManager.default.removeItem(at: dir)
print(failures == 0 ? "PASS: swiftui_gui_named_image_bundle" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
