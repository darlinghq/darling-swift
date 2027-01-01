// Copyright (C) 2026 Lubos Dolezel
//
// Image(_: ImageResource) and Color(_: ColorResource): a resource names an asset in a bundle, so the image or color it makes
// is the one Image(_:bundle:) or Color(_:bundle:) makes for that name and bundle, and it lays out in a window as that image.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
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

// A bundle directory with one 7 x 5 TIFF image in it.
let dir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("resource-test-\(getpid()).bundle")
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
let drawn = NSImage(size: NSSize(width: 7, height: 5), flipped: false) { rect in
    NSColor.red.setFill()
    rect.fill()
    return true
}
let tiff: Data? = drawn.tiffRepresentation()
check(tiff != nil && (try? tiff!.write(to: dir.appendingPathComponent("dot.tiff"))) != nil, "the test image is written")
let bundle = Bundle(path: dir.path)!

let imageResource = ImageResource(name: "dot", bundle: bundle)
check(Image(imageResource) == Image("dot", bundle: bundle), "an image resource makes the image of its name in its bundle")
check(Image(imageResource) != Image("other", bundle: bundle), "the name tells image resources apart")
let colorResource = ColorResource(name: "Accent", bundle: bundle)
check(Color(colorResource) == Color("Accent", bundle: bundle), "a color resource makes the color of its name in its bundle")
check(Color(colorResource) != Color("Other", bundle: bundle), "the name tells color resources apart")

let app = NSApplication.shared
let hosting = NSHostingView(rootView: Image(imageResource))
let byName = NSHostingView(rootView: Image("dot", bundle: bundle))
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 100, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = hosting
window.makeKeyAndOrderFront(nil)
spin(1.0)
check(hosting.fittingSize == byName.fittingSize, "the image of the resource lays out as the image of its name (\(hosting.fittingSize))")
window.close()
try? FileManager.default.removeItem(at: dir)

print(failures == 0 ? "PASS: swiftui_gui_image_color_resource" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
