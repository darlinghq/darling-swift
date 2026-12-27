// Copyright (C) 2026 Darling contributors
//
// presentationBackground fills the whole sheet behind its content, follows its style, and leaves the sheet opaque.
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

let yellow = Color(.sRGB, red: 1, green: 1, blue: 0), blue = Color(.sRGB, red: 0, green: 0, blue: 1)
var present: Binding<Bool>?, style: Binding<Color?>?

struct Root: View {
    @State var shown = false
    @State var background: Color? = nil
    var body: some View {
        present = $shown
        style = $background
        return Text("parent").frame(width: 300, height: 200).sheet(isPresented: $shown) {
            // The content is three views, and the modifier is on a view in the middle one.
            Color.clear.frame(width: 160, height: 20)
            Group {
                if let background {
                    blue.frame(width: 20, height: 20).presentationBackground(background)
                } else {
                    blue.frame(width: 20, height: 20)
                }
            }
            .frame(width: 160, height: 40)
            Color.clear.frame(width: 160, height: 20)
        }
    }
}

let window = host(Root(), 300, 200)
present?.wrappedValue = true
spin(1.5)
guard let sheet = window.attachedSheet else { print("FAIL: no sheet"); exit(1) }

/// A corner, the point beside the content, and the content.
func sample() -> [[Int]] {
    spin(0.5)
    let pixels = Pixels(sheet)
    let middle = pixels.height / 2
    return [pixels[1, 1], pixels[pixels.width - 2, pixels.height - 2], pixels[40, middle], pixels[80, middle]]
}
let content = [0, 0, 255, 255]

let plain = sample(), size = sheet.frame.size
check(plain[0] == plain[2] && plain[0] != [255, 255, 0, 255] && plain[3] == content, "without the modifier the sheet has its own background (\(plain))")

style?.wrappedValue = yellow
let filled = sample()
check(filled[0...2].allSatisfy { $0 == [255, 255, 0, 255] }, "the style fills the sheet to its corners (\(filled))")
check(filled[3] == content, "the content is in front of the style (\(filled[3]))")
check(sheet.frame.size == size, "the style does not change the size of the sheet (\(size), \(sheet.frame.size))")

style?.wrappedValue = Color(.sRGB, red: 1, green: 0, blue: 0)
let changed = sample()
check(changed[0...2].allSatisfy { $0 == [255, 0, 0, 255] }, "a new style replaces the old one (\(changed))")

check(sheet.isOpaque && sheet.backgroundColor.alphaComponent == 1, "the window behind a translucent style is opaque")

style?.wrappedValue = Color?.none
check(sample() == plain, "without the modifier the sheet has its own background again")

print(failures == 0 ? "PASS: swiftui_gui_presentation_background" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
