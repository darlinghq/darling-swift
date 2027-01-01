// Copyright (C) 2026 Darling contributors
//
// Color.headroom gives a color a content headroom, which does not change its components.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)
var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
func host<Content: View>(_ content: Content, _ width: CGFloat, _ height: CGFloat) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: content)
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return window
}

/// What the content view of a window draws, as RGBA bytes. The tests do not depend on which row comes first.
struct Pixels {
    var width: Int, height: Int, bytes: [UInt8]

    init(_ window: NSWindow) {
        let view = window.contentView!
        width = Int(view.bounds.width); height = Int(view.bounds.height)
        bytes = [UInt8](repeating: 0, count: width * height * 4)
        view.layoutSubtreeIfNeeded()
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGBitmapContextCreate(buffer.baseAddress, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB()!,
                                                CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
            view.layer!.render(in: context)
        }
    }

    subscript(x: Int, y: Int) -> [Int] { (0..<4).map { Int(bytes[(y * width + x) * 4 + $0]) } }
}

// The values are those of macOS 26.7.3, but for the drawn ones, which are those of a display without extended range.
let bright = Color(.sRGB, red: 1.83, green: 1.47, blue: 0)
let environment = EnvironmentValues()
check(bright.headroom(4).resolve(in: environment) == bright.resolve(in: environment), "the headroom does not change the components")
check(bright.headroom(nil).resolve(in: environment) == bright.resolve(in: environment), "no headroom does not change them either")
check(bright.headroom(4) == bright.headroom(4), "colors with the same headroom are equal")
check(bright.headroom(4) != bright.headroom(2), "colors with different headrooms are not")
check(bright.headroom(4) != bright && bright.headroom(nil) != bright, "a color with a headroom is not the color it was made of")
check(bright.cgColor != nil && bright.headroom(4).cgColor == nil, "it has no constant Core Graphics color")

let pixels = Pixels(host(HStack(spacing: 0) {
    bright.headroom(4)
    Color(.sRGB, red: 0, green: 0.5, blue: 1).headroom(4)
}, 200, 100))
check(pixels[50, 50] == [255, 255, 0, 255], "components above the range of the display are cut off (\(pixels[50, 50]))")
check(pixels[150, 50] == [0, 128, 255, 255] || pixels[150, 50] == [0, 127, 255, 255], "components within the range are drawn as they are (\(pixels[150, 50]))")

print(failures == 0 ? "PASS: swiftui_gui_color_headroom" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
