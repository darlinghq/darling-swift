// Copyright (C) 2026 Darling contributors
//
// An image of a bundle is looked up and drawn once, also when the views that show it are updated again, and once more for another
// appearance and for another bundle that has an image of the same name.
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

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

// Has one image, "square", in one colour for the light and one for the dark appearance, and counts how often it is asked for it.
final class Images: Bundle, @unchecked Sendable {
    var light: NSColor = .clear, dark: NSColor = .clear
    var lookups = 0

    override func image(forResource name: NSImage.Name) -> NSImage? {
        guard name == "square" else { return nil }
        lookups += 1
        return NSImage(size: NSSize(width: 20, height: 20), flipped: false) { rect in
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let colour: NSColor = isDark ? self.dark : self.light
            colour.setFill()
            NSBezierPath(rect: rect).fill()
            return true
        }
    }
}

func images(_ folder: String, light: NSColor, dark: NSColor) -> Images {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(folder)-\(getpid()).bundle")
    try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    let bundle = Images(path: url.path)!
    bundle.light = light
    bundle.dark = dark
    return bundle
}

final class Model: ObservableObject {
    @Published var width: CGFloat = 20
}

struct Content: View {
    @ObservedObject var model: Model
    let bundles: [Bundle]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0 ..< bundles.count, id: \.self) {
                Image("square", bundle: bundles[$0]).resizable().frame(width: model.width, height: 20)
            }
        }
    }
}

// Red, green and blue in the middle of each image, as bits.
func colours(_ view: NSView) -> [Int] {
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    pixels.withUnsafeMutableBytes {
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = CGBitmapContextCreate($0.baseAddress, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB()!, info)!.takeRetainedValue()
        view.layer!.render(in: context)
    }
    return [1, 3].map { quarter in
        let pixel = (height / 2 * width + width * quarter / 4) * 4
        return (pixels[pixel] > 127 ? 4 : 0) + (pixels[pixel + 1] > 127 ? 2 : 0) + (pixels[pixel + 2] > 127 ? 1 : 0)
    }
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.regular)
NSApp.appearance = NSAppearance(named: .aqua)

let one = images("one", light: .red, dark: .green)
let two = images("two", light: .blue, dark: .yellow)
let model = Model()
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 60, height: 20), styleMask: [.borderless], backing: .buffered, defer: false)
let view = NSHostingView(rootView: Content(model: model, bundles: [one, two]))
window.contentView = view
window.makeKeyAndOrderFront(nil)
spin(0.5)
check(colours(view) == [4, 1], "each bundle's own image is shown (\(colours(view)))")

// The views that show the images run again.
func update() {
    model.width = model.width == 20 ? 24 : 20
    spin(0.05)
}

for _ in 0 ..< 10 { update() }
check(one.lookups == 1 && two.lookups == 1, "each is looked up once in 10 updates (\(one.lookups), \(two.lookups))")

NSApp.appearance = NSAppearance(named: .darkAqua)
update()
check(colours(view) == [2, 6], "an update in the dark appearance shows the dark images (\(colours(view)))")
NSApp.appearance = NSAppearance(named: .aqua)
update()
check(colours(view) == [4, 1], "and one in the light appearance the light ones (\(colours(view)))")
check(one.lookups == 2 && two.lookups == 2, "each is looked up once for each appearance (\(one.lookups), \(two.lookups))")

for bundle in [one, two] {
    try? FileManager.default.removeItem(at: bundle.bundleURL)
}
print(failures == 0 ? "PASS: swiftui_gui_named_image_once" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
