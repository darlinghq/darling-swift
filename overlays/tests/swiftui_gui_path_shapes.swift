// Path editing, Path.forEach, Path.strokedPath and the paths of inset shapes of SwiftUI. Pure geometry: the program needs no
// window, but run_swiftui_gui.sh runs every swiftui_gui_*.swift, and the same file compiles and passes with Apple's SwiftUI
// on a Mac (the expected values below are what macOS 26.7.3 answers).
import CoreGraphics
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func near(_ a: CGFloat, _ b: CGFloat, _ tolerance: CGFloat = 0.01) -> Bool { abs(a - b) <= tolerance }
func nearRect(_ a: CGRect, _ b: CGRect, _ tolerance: CGFloat = 0.01) -> Bool {
    near(a.minX, b.minX, tolerance) && near(a.minY, b.minY, tolerance) && near(a.width, b.width, tolerance) && near(a.height, b.height, tolerance)
}

// Editing.
var path = Path()
check(path.isEmpty && path.currentPoint == nil, "an empty path has no current point")
path.move(to: CGPoint(x: 10, y: 20))
check(path.currentPoint == CGPoint(x: 10, y: 20), "move(to:) sets the current point")
path.addLine(to: CGPoint(x: 50, y: 20))
path.addQuadCurve(to: CGPoint(x: 50, y: 60), control: CGPoint(x: 70, y: 40))
path.addCurve(to: CGPoint(x: 10, y: 60), control1: CGPoint(x: 40, y: 80), control2: CGPoint(x: 20, y: 80))
path.closeSubpath()
check(!path.isEmpty, "an edited path is not empty")

var kinds: [String] = []
path.forEach { element in
    switch element {
    case .move(let p): kinds.append("move \(Int(p.x)),\(Int(p.y))")
    case .line(let p): kinds.append("line \(Int(p.x)),\(Int(p.y))")
    case .quadCurve(let to, let control): kinds.append("quad \(Int(to.x)),\(Int(to.y)) c \(Int(control.x)),\(Int(control.y))")
    case .curve(let to, let c1, let c2): kinds.append("curve \(Int(to.x)),\(Int(to.y)) c \(Int(c1.x)),\(Int(c1.y)) \(Int(c2.x)),\(Int(c2.y))")
    case .closeSubpath: kinds.append("close")
    }
}
check(kinds == ["move 10,20", "line 50,20", "quad 50,60 c 70,40", "curve 10,60 c 40,80 20,80", "close"], "forEach reports the elements in order (\(kinds))")

var rects = Path()
rects.addRect(CGRect(x: 0, y: 0, width: 10, height: 10))
rects.addRect(CGRect(x: 20, y: 5, width: 10, height: 10), transform: CGAffineTransform(translationX: 100, y: 0))
check(nearRect(rects.boundingRect, CGRect(x: 0, y: 0, width: 130, height: 15)), "addRect with a transform (\(rects.boundingRect))")
var ell = Path()
ell.addEllipse(in: CGRect(x: 5, y: 5, width: 30, height: 20))
check(nearRect(ell.boundingRect, CGRect(x: 5, y: 5, width: 30, height: 20)), "addEllipse")
var rr = Path()
rr.addRoundedRect(in: CGRect(x: 0, y: 0, width: 40, height: 20), cornerSize: CGSize(width: 5, height: 5))
check(nearRect(rr.boundingRect, CGRect(x: 0, y: 0, width: 40, height: 20)), "addRoundedRect")
var lines = Path()
lines.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 30, y: 0), CGPoint(x: 30, y: 40)])
check(nearRect(lines.boundingRect, CGRect(x: 0, y: 0, width: 30, height: 40)) && lines.currentPoint == CGPoint(x: 30, y: 40), "addLines")
var two = Path()
two.addRect(CGRect(x: 0, y: 0, width: 5, height: 5))
two.addPath(rects)
check(nearRect(two.boundingRect, CGRect(x: 0, y: 0, width: 130, height: 15)), "addPath")
var arc = Path()
arc.addArc(center: CGPoint(x: 50, y: 50), radius: 10, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
check(near(arc.boundingRect.maxX, 60) && near(arc.boundingRect.minX, 50) && arc.currentPoint != nil, "addArc (\(arc.boundingRect))")

// Stroking.
var segment = Path()
segment.move(to: CGPoint(x: 0, y: 0))
segment.addLine(to: CGPoint(x: 10, y: 0))
check(nearRect(segment.strokedPath(StrokeStyle(lineWidth: 4)).boundingRect, CGRect(x: 0, y: -2, width: 10, height: 4)), "strokedPath with butt caps")
check(nearRect(segment.strokedPath(StrokeStyle(lineWidth: 4, lineCap: .round)).boundingRect, CGRect(x: -2, y: -2, width: 14, height: 4)), "strokedPath with round caps")
check(nearRect(segment.strokedPath(StrokeStyle(lineWidth: 4, lineCap: .square)).boundingRect, CGRect(x: -2, y: -2, width: 14, height: 4)), "strokedPath with square caps")
let dashed = segment.strokedPath(StrokeStyle(lineWidth: 2, dash: [2, 2]))
check(nearRect(dashed.boundingRect, CGRect(x: 0, y: -1, width: 10, height: 2)), "a dashed stroke covers the segment (three dashes) (\(dashed.boundingRect))")
check(Path().strokedPath(StrokeStyle(lineWidth: 3)).isEmpty, "stroking an empty path gives an empty path")

// Inset shapes: what strokeBorder uses. The inset path is the shape in the rect shrunk by the amount.
let box = CGRect(x: 0, y: 0, width: 100, height: 50)
let want = CGRect(x: 5, y: 5, width: 90, height: 40)
check(nearRect(RoundedRectangle(cornerRadius: 10).inset(by: 5).path(in: box).boundingRect, want), "inset RoundedRectangle")
check(nearRect(UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: 10, bottomLeading: 8, bottomTrailing: 6, topTrailing: 4)).inset(by: 5).path(in: box).boundingRect, want), "inset UnevenRoundedRectangle")
check(nearRect(Capsule().inset(by: 5).path(in: box).boundingRect, want), "inset Capsule")
check(nearRect(Ellipse().inset(by: 5).path(in: box).boundingRect, want), "inset Ellipse")
check(nearRect(Circle().inset(by: 5).path(in: box).boundingRect, CGRect(x: 30, y: 5, width: 40, height: 40)), "inset Circle in a wide rect (\(Circle().inset(by: 5).path(in: box).boundingRect))")
check(nearRect(RoundedRectangle(cornerRadius: 10).inset(by: 0).path(in: box).boundingRect, box), "a zero inset keeps the rect")
check(nearRect(RoundedRectangle(cornerRadius: 10).path(in: box).boundingRect, box), "the plain RoundedRectangle")
check(Capsule().inset(by: 30).path(in: box).boundingRect.height <= 0.01 || Capsule().inset(by: 30).path(in: box).isEmpty, "an inset larger than the rect leaves nothing (\(Capsule().inset(by: 30).path(in: box).boundingRect))")

// A rounded corner is rounder than a square one: the corner point of a rounded rectangle is not on the path.
func hit(_ path: Path, _ x: CGFloat, _ y: CGFloat) -> Bool { !path.cgPath.intersection(CGPath(rect: CGRect(x: x - 0.25, y: y - 0.25, width: 0.5, height: 0.5), transform: nil)).isEmpty }
check(!hit(RoundedRectangle(cornerRadius: 20).path(in: box), 1, 1), "the corner of a rounded rectangle is cut")
check(hit(RoundedRectangle(cornerRadius: 20).inset(by: 2).path(in: box), 50, 25), "the middle of an inset rounded rectangle is inside")

// A radius for each corner: the number of sample points of a 100 x 50 rect (every second unit, each a 0.5 square) that the shape
// covers, with the counts that macOS 26.7.3 gives. The sets include radii that do not fit on the side two corners share (40 + 30
// on a side of 50) and one corner that takes the rest of the side (60 and 0). The covering is asked of the CGPath, because
// Path.contains answers false for these paths in this SwiftUI (it does not look at a CGPath-backed path yet).
func covered(_ path: Path) -> Int {
    let cg = path.cgPath
    var n = 0
    for x in stride(from: 1.0, to: 100, by: 2.0) {
        for y in stride(from: 1.0, to: 50, by: 2.0)
        where !cg.intersection(CGPath(rect: CGRect(x: x - 0.25, y: y - 0.25, width: 0.5, height: 0.5), transform: nil)).isEmpty { n += 1 }
    }
    return n
}
let radiiSets: [(String, RectangleCornerRadii, Int, Int)] = [
    ("radii that fit", RectangleCornerRadii(topLeading: 10, bottomLeading: 8, bottomTrailing: 6, topTrailing: 4), 1243, 1094),
    ("radii that share a side", RectangleCornerRadii(topLeading: 40, bottomLeading: 30, bottomTrailing: 0, topTrailing: 0), 1186, 1030),
    ("one radius takes the rest", RectangleCornerRadii(topLeading: 60, bottomLeading: 0, bottomTrailing: 60, topTrailing: 0), 990, 854),
    ("all radii large", RectangleCornerRadii(topLeading: 80, bottomLeading: 80, bottomTrailing: 80, topTrailing: 80), 1122, 956),
]
for (name, radii, plain, insetBy3) in radiiSets {
    let shape = UnevenRoundedRectangle(cornerRadii: radii)
    let area = covered(shape.path(in: box))
    check(abs(area - plain) <= 10, "UnevenRoundedRectangle, \(name): \(area) points covered (macOS: \(plain))")
    let pathArea = covered(Path(roundedRect: box, cornerRadii: radii))
    check(abs(pathArea - plain) <= 10, "Path(roundedRect:cornerRadii:), \(name): \(pathArea) points covered (macOS: \(plain))")
    let insetArea = covered(shape.inset(by: 3).path(in: box))
    check(abs(insetArea - insetBy3) <= 20, "inset UnevenRoundedRectangle, \(name): \(insetArea) points covered (macOS: \(insetBy3))")
}
var added = Path()
added.addRoundedRect(in: CGRect(x: 10, y: 5, width: 60, height: 30), cornerRadii: radiiSets[1].1, transform: CGAffineTransform(translationX: 5, y: 2))
check(nearRect(added.boundingRect, CGRect(x: 15, y: 7, width: 60, height: 30)), "addRoundedRect(in:cornerRadii:transform:) (\(added.boundingRect))")
check(abs(covered(added) - 458) <= 6, "the added rounded rectangle covers what macOS covers (\(covered(added)) points, macOS 458)")

print(failures == 0 ? "PASS: swiftui_gui_path_shapes" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
