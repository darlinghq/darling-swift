// Copyright (C) 2026 Lubos Dolezel
//
// A view with a layer effect whose shader can't be run is drawn without it. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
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

var windows: [NSWindow] = []
/// The red component, the green one and the alpha of the middle of the drawn view.
func middle<Content: View>(_ content: Content) -> (CGFloat, CGFloat, CGFloat) {
    let hosting = NSHostingView(rootView: content.frame(width: 100, height: 100))
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 100, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    windows.append(window)
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
    hosting.layoutSubtreeIfNeeded()
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 100, pixelsHigh: 100, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: "NSDeviceRGBColorSpace", bytesPerRow: 400, bitsPerPixel: 32)!
    hosting.layer!.render(in: NSGraphicsContext(bitmapImageRep: image)!.cgContext)
    // The middle pixel is the middle of the view whichever way up the image is.
    let data = image.bitmapData()!
    let offset = 50 * 400 + 50 * 4
    return (CGFloat(data[offset]) / 255, CGFloat(data[offset + 1]) / 255, CGFloat(data[offset + 3]) / 255)
}
func isRed(_ c: (CGFloat, CGFloat, CGFloat)) -> Bool { c.0 > 0.8 && c.1 < 0.4 && c.2 > 0.9 }

let square = Color.red.frame(width: 60, height: 60)
let shader = ShaderLibrary(url: URL(fileURLWithPath: "/nonexistent/shaders.metallib")).ripple(.float(1.0))

let plain = middle(square)
print("plain", plain)
check(isRed(plain), "the view is drawn")
let filtered = middle(square.layerEffect(shader, maxSampleOffset: .zero))
print("filtered", filtered)
check(isRed(filtered), "a layer effect that can't be run leaves the view drawn")

print(failures == 0 ? "PASS: swiftui_gui_layer_effect" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
