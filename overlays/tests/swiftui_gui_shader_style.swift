// Copyright (C) 2026 Darling contributors
//
// Shader as the style of a shape and of text. No shader can be compiled yet, so what is checked is that such a view draws
// nothing, keeps its size and leaves the views around it alone. The library named here does not exist.
// Run by run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

/// The size of the image a view renders to, and the largest alpha of its pixels.
@MainActor func render<V: View>(_ view: V) -> (width: Int, height: Int, alpha: UInt8)? {
    guard let image = ImageRenderer(content: view).cgImage else { return nil }
    let width = CGImageGetWidth(image), height = CGImageGetHeight(image)
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    let context = CGBitmapContextCreate(&pixels, width, height, 8, width * 4, CGColorSpaceCreateDeviceRGB(),
                                        CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
    CGContextDrawImage(context, CGRect(x: 0, y: 0, width: width, height: height), image)
    return (width, height, stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] }.max()!)
}

let library = ShaderLibrary(url: URL(fileURLWithPath: "/nonexistent/shaders.metallib"))
var shapeSize = CGSize.zero, times: [Date] = []

/// A shape whose shader gets the time and the size, as an animated background does.
struct Animated: View {
    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation) { timeline in
                Rectangle().fill(library.waves(.float(timeline.date.timeIntervalSince1970), .floatArray([1, 2]))).onAppear {
                    shapeSize = proxy.size
                }.onChange(of: timeline.date) { times.append(timeline.date) }
            }
        }
    }
}

@MainActor func run() {
    let shader = library.waves(.float(1.0))
    let plain = render(Rectangle().fill(.red).frame(width: 20, height: 10))
    let shape = render(Rectangle().fill(shader).frame(width: 20, height: 10))
    check(plain?.alpha == 255, "a shape draws its color")
    check(shape?.alpha == 0, "a shape draws nothing with such a shader (\(String(describing: shape)))")
    check(shape != nil && shape?.width == plain?.width && shape?.height == plain?.height, "the shape keeps its size")
    let black = render(Text("text").foregroundStyle(.black)), text = render(Text("text").foregroundStyle(shader))
    check(black.map { $0.alpha > 0 } == true, "text draws its color")
    check(text?.alpha == 0, "text draws nothing with such a shader (\(String(describing: text)))")
    check(text != nil && text?.width == black?.width && text?.height == black?.height, "the text keeps its size")
    check(render(Rectangle().stroke(shader, lineWidth: 2).frame(width: 20, height: 10))?.alpha == 0, "so does a stroke")
    check(render(Color.red.frame(width: 20, height: 10).background(shader))?.alpha == 255, "the content before such a background is drawn")
    check(render(Rectangle().fill(AnyShapeStyle(shader)).frame(width: 20, height: 10))?.alpha == 0, "the same in AnyShapeStyle")

    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = NSHostingView(rootView: Animated().frame(width: 120, height: 80))
    window.orderFront(nil)
    let end = Date(timeIntervalSinceNow: 5)
    while Date() < end, times.count < 3 { RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02)) }
    check(shapeSize == CGSize(width: 120, height: 80), "the shape in the window has its size \(shapeSize)")
    check(times.count >= 3, "the shape in the window is updated by its timeline (\(times.count))")
}
_ = NSApplication.shared
MainActor.assumeIsolated { run() }
print(failures == 0 ? "PASS: swiftui_gui_shader_style" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
