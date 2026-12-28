// Copyright (C) 2026 Darling contributors
//
// Text, hierarchical styles and separators can be drawn while the environment has a background material. Needs a window
// server (X11 or Wayland); run by run_swiftui_gui.sh.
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

/// The color in the middle of the view, drawn over white.
func middle(_ view: some View) -> [UInt8] {
    MainActor.assumeIsolated {
        let renderer = ImageRenderer(content: ZStack { Color.white; view }.frame(width: 20, height: 20))
        guard let image = renderer.cgImage else { return [] }
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGBitmapContextCreate(&pixel, 1, 1, 8, 4, CGColorSpace(name: CGColorSpace.sRGB)!,
            CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
        CGContextDrawImage(context, CGRect(x: -image.width / 2, y: -image.height / 2, width: image.width, height: image.height), image)
        return pixel
    }
}

let styles: [(String, AnyShapeStyle)] = [
    ("primary", AnyShapeStyle(.primary)), ("secondary", AnyShapeStyle(.secondary)), ("tertiary", AnyShapeStyle(.tertiary)),
    ("quaternary", AnyShapeStyle(.quaternary)), ("separator", AnyShapeStyle(.separator)),
]
for (name, style) in styles {
    let plain = middle(Rectangle().fill(style)), onMaterial = middle(Rectangle().fill(style).environment(\.backgroundMaterial, .regular))
    check(!onMaterial.isEmpty && onMaterial[0] < 250, "\(name) is drawn on a material \(onMaterial)")
    check(onMaterial == plain, "\(name) has its plain color \(plain)")
}

let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
window.contentView = NSHostingView(rootView: VStack {
    Text("plain")
    Text("secondary").foregroundStyle(.secondary)
    Divider()
    Label("label", systemImage: "star")
    Circle().stroke(.tertiary)
}.padding().background(Material.regular).environment(\.backgroundMaterial, .regular))
window.makeKeyAndOrderFront(nil)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
check(window.isVisible, "a window with content on a material is shown")

print(failures == 0 ? "PASS: swiftui_gui_material_content" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
