// Copyright (C) 2026 Darling contributors
//
// glassEffect puts a translucent shape behind a view: what is behind it shows through, and nothing is painted outside the shape.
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

let red = [255, 0, 0, 255], blue = [0, 0, 255, 255]
/// Red, with a 100 x 60 view in its middle that is clear but for a blue square of 20 x 20 in the center.
func glass<Effect: View>(_ effect: (AnyView) -> Effect) -> Pixels {
    let content = AnyView(Color(.sRGB, red: 0, green: 0, blue: 1).frame(width: 20, height: 20).frame(width: 100, height: 60))
    return Pixels(host(ZStack {
        Color(.sRGB, red: 1, green: 0, blue: 0)
        effect(content)
    }, 200, 100))
}
func translucent(_ pixel: [Int]) -> Bool { pixel[0] > pixel[1] + 10 && pixel[1] > 50 && pixel[1] == pixel[2] }

check(Glass.regular == .regular, "regular glass equals itself")

let plain = glass { $0 }
check(plain[60, 50] == red && plain[100, 50] == blue, "without glass the background is red and the content blue (\(plain[60, 50]), \(plain[100, 50]))")

let rounded = glass { $0.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 10)) }
check(translucent(rounded[60, 50]), "the background shows through the glass (\(rounded[60, 50]))")
check(rounded[100, 50] == blue, "the content is in front of the glass (\(rounded[100, 50]))")
check(rounded[45, 50] == red && rounded[100, 15] == red, "the glass ends at the bounds of the view (\(rounded[45, 50]), \(rounded[100, 15]))")
check(rounded[51, 21] == red && translucent(rounded[62, 23]), "the glass has the rounded corners of the shape (\(rounded[51, 21]), \(rounded[62, 23]))")

let standard = glass { $0.glassEffect() }
check(standard[62, 23] == red && translucent(standard[100, 23]) && translucent(standard[54, 50]), "without a shape the glass is a capsule (\(standard[62, 23]), \(standard[100, 23]), \(standard[54, 50]))")

print(failures == 0 ? "PASS: swiftui_gui_glass_effect" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
