// CGPathFillRule and the CGPath boolean operations through the CoreGraphics overlay, under Darling.
import CoreGraphics

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func rectPath(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.addRect(CGRect(x: x, y: y, width: width, height: height))
    return path
}

func bounds(_ path: CGPath) -> [CGFloat] {
    let box = path.boundingBoxOfPath
    return [box.minX, box.minY, box.width, box.height]
}

// The raw type and values, observed on a real Mac.
check(CGPathFillRule.winding.rawValue == 0 && CGPathFillRule.evenOdd.rawValue == 1, "raw values are 0 and 1")
check(CGPathFillRule.RawValue.self == Int.self, "the raw type is Int")
check(CGPathFillRule(rawValue: 1) == .evenOdd && CGPathFillRule(rawValue: 0) == .winding && CGPathFillRule(rawValue: 2) == nil,
      "RawRepresentable round trip")

// Two squares that overlap in a 2 x 2 square.
let a = rectPath(0, 0, 4, 4)
let b = rectPath(2, 2, 4, 4)
check(bounds(a.union(b)) == [0, 0, 6, 6], "union covers both squares")
check(bounds(a.union(b, using: .evenOdd)) == [0, 0, 6, 6], "union with the even-odd rule covers both squares")
check(bounds(a.intersection(b)) == [2, 2, 2, 2], "intersection is the overlap")
check(bounds(a.subtracting(b)) == [0, 0, 4, 4], "subtracting keeps the first square's extent")
check(bounds(a.subtracting(a)) == [0, 0, 0, 0] || a.subtracting(a).isEmpty, "subtracting a path from itself leaves nothing")
check(a.intersection(rectPath(10, 10, 1, 1)).isEmpty, "disjoint paths do not intersect")

// The fill rule applies to the paths that are combined. A ring of two nested squares drawn the same way is filled between them
// by the winding rule and has a hole under the even-odd rule; the result keeps that (the same answers as macOS 26.7.3).
let ring = CGMutablePath()
ring.addRect(CGRect(x: 0, y: 0, width: 10, height: 10))
ring.addRect(CGRect(x: 2, y: 2, width: 6, height: 6))
let far = rectPath(20, 20, 2, 2)
let centre = rectPath(4.5, 4.5, 1, 1)
let edge = rectPath(0.5, 0.5, 1, 1)
func filled(_ path: CGPath, near probe: CGPath) -> Bool { !path.intersection(probe).isEmpty }
let ringUnionWinding = ring.union(far, using: .winding)
let ringUnionEvenOdd = ring.union(far, using: .evenOdd)
check(filled(ringUnionWinding, near: centre) && filled(ringUnionWinding, near: edge), "union by the winding rule fills the middle of a ring")
check(!filled(ringUnionEvenOdd, near: centre) && filled(ringUnionEvenOdd, near: edge), "union by the even-odd rule leaves its hole")
check(!filled(ring.intersection(rectPath(-1, -1, 12, 12), using: .evenOdd), near: centre), "intersection by the even-odd rule leaves the hole")
check(!filled(ring.subtracting(far, using: .evenOdd), near: centre) && filled(ring.subtracting(far, using: .winding), near: centre), "subtracting honours the fill rule")

// Curves and disjoint paths. Darling flattens curves into line segments and macOS keeps them, so only the extent is compared:
// macOS gives 15 x 10 for the union of two overlapping circles and 5 x 8.65 for their overlap.
let circle1 = CGMutablePath(); circle1.addEllipse(in: CGRect(x: 0, y: 0, width: 10, height: 10))
let circle2 = CGMutablePath(); circle2.addEllipse(in: CGRect(x: 5, y: 0, width: 10, height: 10))
let circles = circle1.union(circle2).boundingBoxOfPath
check(abs(circles.minX) < 0.05 && abs(circles.width - 15) < 0.05 && abs(circles.height - 10) < 0.05, "union of two circles (\(circles))")
let lens = circle1.intersection(circle2).boundingBoxOfPath
check(abs(lens.minX - 5) < 0.05 && abs(lens.width - 5) < 0.05 && abs(lens.height - 8.65) < 0.1, "intersection of two circles (\(lens))")
check(bounds(a.union(rectPath(10, 10, 1, 1))) == [0, 0, 11, 11], "union of disjoint squares spans both")

// flattened(threshold:) replaces curves by lines that stay within the threshold and keeps everything else.
func elements(_ path: CGPath) -> (kinds: String, points: [CGPoint]) {
    var kinds = "", points: [CGPoint] = []
    path.applyWithBlock { element in
        let (kind, count) = [("M", 1), ("L", 1), ("Q", 2), ("C", 3), ("Z", 0)][Int(element.pointee.type.rawValue)]
        kinds += kind
        if count > 0 { points.append(element.pointee.points[count - 1]) }
    }
    return (kinds, points)
}
let arch = CGMutablePath()
arch.move(to: .zero)
arch.addQuadCurve(to: CGPoint(x: 100, y: 0), control: CGPoint(x: 50, y: 100)) // y = 2x - x * x / 50
arch.closeSubpath()
for threshold: CGFloat in [0.01, 0.1, 1, 10] {
    let (kinds, points) = elements(arch.flattened(threshold: threshold))
    let middles = zip(points, points.dropFirst()).map { CGPoint(x: ($0.x + $1.x) / 2, y: ($0.y + $1.y) / 2) }
    func off(_ p: CGPoint) -> CGFloat { abs(2 * p.x - p.x * p.x / 50 - p.y) }
    check(kinds == "M" + String(repeating: "L", count: points.count - 1) + "Z" && points.last == CGPoint(x: 100, y: 0),
          "flattened(threshold: \(threshold)) has lines only and stays closed")
    check(points.allSatisfy { off($0) < 1e-3 } && middles.allSatisfy { off($0) <= threshold }, "and is within the threshold of the curve")
}
check(elements(arch.flattened(threshold: 1000)).kinds == "MLZ", "a threshold larger than the curve leaves its chord")
check(elements(arch.flattened(threshold: 0.01)).points.count > elements(arch.flattened(threshold: 1)).points.count, "a smaller threshold gives more lines")
check(elements(arch.flattened(threshold: -1)).points == elements(arch.flattened(threshold: 1)).points
      && elements(arch.flattened(threshold: 0)).points.count > 1000 && elements(arch.flattened(threshold: .infinity)).kinds == "MLZ",
      "negative, zero and infinite thresholds")
let lines = CGMutablePath()
lines.addLines(between: [CGPoint(x: 1, y: 2), CGPoint(x: 3, y: 4), CGPoint(x: 5, y: 4)])
check(elements(lines.flattened(threshold: 1)) == elements(lines), "an open path of lines stays as it is")
check(elements(a.flattened(threshold: 1)) == elements(a), "and so does a rectangle")
check(CGMutablePath().flattened(threshold: 1).isEmpty, "an empty path stays empty")

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
