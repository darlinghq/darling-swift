// Copyright (C) 2026 Darling contributors
//
// Path.trimmedPath(from:to:) and Shape.trim(from:to:): the part of a path by its length, as elements and as pixels. The expected
// elements are those of macOS 26.7.3. Needs a window server (X11 or Wayland); run by run_swiftui_gui.sh.
import AppKit
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
NSApplication.shared.setActivationPolicy(.regular)

func elements(_ path: Path) -> String {
    func text(_ p: CGPoint) -> String { "\(Int(p.x.rounded())),\(Int(p.y.rounded()))" }
    var result: [String] = []
    path.forEach {
        switch $0 {
        case let .move(to: p): result.append("m " + text(p))
        case let .line(to: p): result.append("l " + text(p))
        case let .quadCurve(to: p, control: c): result.append("q \(text(c)) \(text(p))")
        case let .curve(to: p, control1: a, control2: b): result.append("c \(text(a)) \(text(b)) \(text(p))")
        case .closeSubpath: result.append("h")
        }
    }
    return result.joined(separator: " ")
}
let square = Path(CGRect(x: 0, y: 0, width: 100, height: 100))
check(elements(square.trimmedPath(from: 0.125, to: 0.375)) == "m 50,0 l 100,0 l 100,50", "part of a rectangle")
check(elements(square.trimmedPath(from: 0.5, to: 1)) == "m 100,100 l 0,100 l 0,0", "a part up to the end is not closed")
check(square.trimmedPath(from: 0, to: 1) == square && square.trimmedPath(from: -1, to: 2) == square, "the whole path")
check(square.trimmedPath(from: 0.5, to: 0.5).isEmpty && square.trimmedPath(from: 0.75, to: 0.25).isEmpty, "an empty part")

var quad = Path(); quad.move(to: .zero); quad.addQuadCurve(to: CGPoint(x: 100, y: 0), control: CGPoint(x: 50, y: 100))
check(elements(quad.trimmedPath(from: 0, to: 0.5)) == "m 0,0 c 17,33 33,50 50,50", "half of a quadratic curve is a cubic one")

/// The pixels of a view of 40 by 40 points over white: "#" where it is drawn, in cells of 10 by 10, looking at the middle of each.
func cells(_ view: some View) -> [String] {
    MainActor.assumeIsolated {
        let renderer = ImageRenderer(content: ZStack { Color.white; view }.frame(width: 40, height: 40))
        guard let image = renderer.cgImage, image.width == 40, image.height == 40 else { return [] }
        var pixels = [UInt8](repeating: 0, count: 40 * 40 * 4)
        let context = CGBitmapContextCreate(&pixels, 40, 40, 8, 160, CGColorSpace(name: CGColorSpace.sRGB)!,
            CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
        CGContextDrawImage(context, CGRect(x: 0, y: 0, width: 40, height: 40), image)
        return stride(from: 5, to: 40, by: 10).map { y in String(stride(from: 5, to: 40, by: 10).map { x in pixels[(y * 40 + x) * 4] < 128 ? "#" : "." }) }
    }
}
struct Line: Shape {
    func path(in rect: CGRect) -> Path { Path { $0.move(to: CGPoint(x: 0, y: 5)); $0.addLine(to: CGPoint(x: rect.maxX, y: 5)) } }
}
let half = cells(Line().trim(from: 0, to: 0.5).stroke(.black, lineWidth: 10))
check(half == ["##..", "....", "....", "...."], "the first half of a line \(half)")
let end = cells(Line().trim(from: 0.75, to: 1).stroke(.black, lineWidth: 10))
check(end == ["...#", "....", "....", "...."], "the last quarter of a line \(end)")
let frame = cells(Rectangle().trim(from: 0, to: 0.5).stroke(.black, lineWidth: 20))
check(frame == ["####", "...#", "...#", "...#"], "half of a frame \(frame)")
// Which quarter it is depends on the point where Core Graphics starts an ellipse, so only its size is checked here.
let ring = cells(Circle().inset(by: 5).trim(from: 0, to: 0.25).stroke(.black, lineWidth: 10))
let whole = cells(Circle().inset(by: 5).stroke(.black, lineWidth: 10))
func count(_ cells: [String]) -> Int { cells.joined().filter { $0 == "#" }.count }
check(count(whole) >= 8 && count(ring) * 4 == count(whole), "a quarter of a ring \(ring) of \(whole)")

print(failures == 0 ? "PASS: swiftui_gui_trimmed_path" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
