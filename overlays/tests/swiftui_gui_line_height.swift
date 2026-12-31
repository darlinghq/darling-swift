// Copyright (C) 2026 Darling contributors
//
// View.lineHeight(_:) sets the distance between the baselines of lines of text. The first baseline is one point size below the top.
// Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
//
// The sizes and the baselines are those of macOS 26.7.3 (arm64), where the text was rendered with an ImageRenderer too.
// The checks of layers and of alignment guides, at the end, have not run there.
import AppKit
import CoreGraphics
import CoreText
import Foundation
import QuartzCore
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared

/// The height of the view in points, and where the rows with ink end: the baselines of a text of capital letters.
@MainActor func measure(_ view: some View) -> (height: Double, baselines: [Double]) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 4
    guard let image = renderer.cgImage else { return (0, []) }
    let width = image.width, height = image.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let context = CGBitmapContextCreate(&bytes, width, height, 8, width * 4, CGColorSpace(name: CGColorSpace.sRGB)!,
        CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
    CGContextDrawImage(context, CGRect(x: 0, y: 0, width: width, height: height), image)
    var baselines: [Double] = [], inked = false
    for row in 0..<height {
        let ink = (0..<width).contains { bytes[(row * width + $0) * 4 + 3] > 128 }
        if inked && !ink { baselines.append(Double(row) / 4) }
        inked = ink
    }
    if inked { baselines.append(Double(height) / 4) }
    return (Double(height) / 4, baselines)
}

MainActor.assumeIsolated {
    typealias LineHeight = AttributedString.LineHeight
    @MainActor func expect(_ view: some View, _ height: Double, _ baselines: [Double], _ label: String) {
        let measured = measure(view)
        check(abs(measured.height - height) < 0.01 && measured.baselines.count == baselines.count
              && zip(measured.baselines, baselines).allSatisfy { abs($0 - $1) <= 0.5 }, "\(label) (\(measured))")
    }
    let text = Text(verbatim: "H\nH\nH")
    for (name, font) in [("Helvetica", Font.custom("Helvetica", fixedSize: 20)), ("the system font", .system(size: 20))] {
        let plain = measure(text.font(font))
        for (label, lineHeight) in [("nil", nil), ("variable", LineHeight.variable)] {
            let measured = measure(text.font(font).lineHeight(lineHeight))
            check(measured == plain, "\(name), \(label) changes nothing (\(measured))")
        }
        expect(text.font(font).lineHeight(.normal), 72, [20, 44, 68], "\(name), normal")
        expect(text.font(font).lineHeight(.tight), 60, [20, 40, 60], "\(name), tight")
        expect(text.font(font).lineHeight(.loose), 90, [20, 50, 80], "\(name), loose")
        expect(text.font(font).lineHeight(.multiple(factor: 2)), 120, [20, 60, 100], "\(name), multiple 2")
        expect(text.font(font).lineHeight(.leading(increase: 10)), 90, [20, 50, 80], "\(name), leading 10")
        expect(text.font(font).lineHeight(.exact(points: 40)), 120, [20, 60, 100], "\(name), exactly 40")
        expect(text.font(font).lineHeight(.exact(points: 40)).lineSpacing(5), 130, [20, 65, 110], "\(name), exactly 40 and a line spacing")
        expect(Text(verbatim: "H").font(font).lineHeight(.exact(points: 40)), 40, [20], "\(name), one line of exactly 40")
    }
    let helvetica = Font.custom("Helvetica", fixedSize: 20), small = Font.custom("Helvetica", fixedSize: 10)
    expect(text.font(.custom("Helvetica", fixedSize: 17.5)).lineHeight(.multiple(factor: 1.5)), 78.75, [17.5, 43.75, 70], "17.5 points")
    expect(Text(verbatim: "H\nH").font(helvetica).lineHeight(.multiple(factor: 2)).font(small), 80, [20, 60], "the font of the text counts, not that of the environment")
    // without a line height the metrics are those of the font standing in for Helvetica
    let natural = measure(Text(verbatim: "H").font(helvetica)), naturalLines = measure(Text(verbatim: "H\nH").font(helvetica))
    expect(Text(verbatim: "H").font(small) + Text(verbatim: "H").font(helvetica), natural.height, natural.baselines, "two fonts without a line height")
    expect((Text(verbatim: "H").font(small) + Text(verbatim: "H").font(helvetica)).lineHeight(.multiple(factor: 2)), 40, [20], "the largest font of a line counts")
    @MainActor func h(_ string: String, _ font: Font, raised offset: CGFloat = 0) -> Text { Text(verbatim: string).font(font).baselineOffset(offset) }
    expect((h("H\n", small) + h("H", helvetica)).lineHeight(.leading(increase: 10)), 50, [10, 40], "a larger font in the second paragraph")
    expect((h("H\n", small) + h("H", helvetica)).lineHeight(.exact(points: 40)), 80, [10, 60], "a larger font in the second paragraph, exactly 40")
    expect((h("H\n", helvetica) + h("H", small)).lineHeight(.exact(points: 40)), 80, [20, 50], "a smaller font in the second paragraph, exactly 40")
    expect(h("H", helvetica, raised: 5).lineHeight(.exact(points: 40)), 40, [20], "raised, exactly 40")
    expect(h("H", helvetica, raised: -5).lineHeight(.exact(points: 40)), 40, [25], "lowered, exactly 40")
    expect((h("H", helvetica) + h("H", helvetica, raised: 5)).lineHeight(.exact(points: 40)), 40, [25], "partly raised, exactly 40")
    expect((h("H", helvetica) + h("H", helvetica, raised: 5)).lineHeight(.normal), 30, [25], "partly raised, normal")
    expect((h("H", helvetica) + h("H", helvetica, raised: -5)).lineHeight(.normal), 30, [25], "partly lowered, normal")
    expect(h("H", helvetica, raised: -5).lineHeight(.tight), 25, [25], "lowered, tight")
    expect((h("H\n", helvetica) + h("H", helvetica, raised: 5)).lineHeight(.tight), 45, [20, 40], "the second paragraph raised, tight")
    expect((h("H\n", helvetica, raised: 5) + h("H", helvetica)).lineHeight(.tight), 45, [20, 45], "the first paragraph raised, tight")
    expect((h("H\n", helvetica, raised: 5) + h("H", helvetica)).lineHeight(.exact(points: 40)), 80, [20, 60], "the first paragraph raised, exactly 40")
    expect(Text(verbatim: "p").font(helvetica).lineHeight(.tight).padding(10), 40, [34.25], "a descender below a tight line shows")
    expect(Text(verbatim: "H\nH").font(helvetica).lineHeight(.exact(points: 30)).lineHeight(.exact(points: 50)), 60, [20, 50], "the inner line height counts")
    expect(Text(verbatim: "H\nH").font(helvetica).lineHeight(nil).lineHeight(.exact(points: 50)), naturalLines.height, naturalLines.baselines, "an inner nil restores the font's")
    check(EnvironmentValues().lineHeight == nil, "the default is nil")

    // In a window, a text has a layer of its own, which has to have room for the parts of the font below a low line.
    for (label, lineHeight) in [("tight", LineHeight.tight), ("exactly 10", .exact(points: 10)), ("loose", .loose)] {
        let hosting = NSHostingView(rootView: Text(verbatim: "p").font(helvetica).lineHeight(lineHeight).padding(30))
        let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 80, height: 100), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hosting
        window.orderFront(nil)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        func bottoms(_ layer: CALayer, _ y: CGFloat) -> [CGFloat] {
            (layer.sublayers ?? []).flatMap { [y + $0.frame.maxY] + bottoms($0, y + $0.frame.minY) }
        }
        // The descender of 20 points Helvetica is 4.6 points tall.
        let bottom = bottoms(hosting.layer!, 0).max() ?? 0, top = (hosting.bounds.height - hosting.fittingSize.height) / 2 + 30
        check(bottom >= top + 20 + 4.6, "\(label), the layer of the text has room for a descender (\(bottom), text at \(top))")
        window.close()
    }

    let baselines = measure(HStack(alignment: .firstTextBaseline, spacing: 0) {
        Text(verbatim: "H").font(helvetica).lineHeight(.exact(points: 40))
        Color.black.frame(width: 2, height: 2).alignmentGuide(.firstTextBaseline) { $0[.bottom] }
    })
    check(baselines.baselines == [20], "the first text baseline is where the text is drawn (\(baselines))")
    @MainActor func marked(_ text: some View, _ alignment: VerticalAlignment) -> some View {
        HStack(alignment: alignment, spacing: 0) { text; Color.black.frame(width: 2, height: 2).alignmentGuide(alignment) { $0[.bottom] } }
    }
    expect(marked((h("H\n", small) + h("H", helvetica)).lineHeight(.exact(points: 40)), .firstTextBaseline), 80, [10, 60], "the first text baseline, with a larger font below")
    expect(marked((h("H\n", helvetica) + h("H", small)).lineHeight(.exact(points: 40)), .lastTextBaseline), 80, [20, 50], "the last text baseline, with a larger font above")
}

print(failures == 0 ? "PASS: swiftui_gui_line_height" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
