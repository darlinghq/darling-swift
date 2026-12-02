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

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
