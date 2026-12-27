// Copyright (C) 2026 Darling contributors
//
// The set operations of Path and Path.offsetBy(dx:dy:). The expected areas are those of macOS 26.7.3.
import CoreGraphics
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func near(_ a: CGRect, _ b: CGRect) -> Bool {
    zip([a.minX, a.minY, a.width, a.height], [b.minX, b.minY, b.width, b.height]).allSatisfy { abs($0 - $1) < 0.05 }
}
/// Which points of a grid with a step of 20 are inside, as one string per row.
func grid(_ path: Path) -> [String] {
    stride(from: 11.0, to: 160, by: 20).map { y in String(stride(from: 11.0, to: 160, by: 20).map { x in path.cgPath.contains(CGPoint(x: x, y: y)) ? "#" : "." }) }
}
let a = Path(CGRect(x: 0, y: 0, width: 100, height: 100)), b = Path(CGRect(x: 50, y: 50, width: 100, height: 100))
let inA = { (x: Int, y: Int) in x < 5 && y < 5 }, inB = { (x: Int, y: Int) in (2..<7).contains(x) && (2..<7).contains(y) }
func expected(_ inside: (Bool, Bool) -> Bool) -> [String] {
    (0..<8).map { y in String((0..<8).map { x in inside(inA(x, y), inB(x, y)) ? "#" : "." }) }
}
let box = CGRect(x: 0, y: 0, width: 150, height: 150), square = CGRect(x: 0, y: 0, width: 100, height: 100)

check(near(a.union(b).boundingRect, box) && grid(a.union(b)) == expected { $0 || $1 }, "union")
check(near(a.subtracting(b).boundingRect, square) && grid(a.subtracting(b)) == expected { $0 && !$1 }, "subtracting")
check(near(a.intersection(b).boundingRect, CGRect(x: 50, y: 50, width: 50, height: 50)) && grid(a.intersection(b)) == expected { $0 && $1 }, "intersection")
check(near(a.symmetricDifference(b).boundingRect, box) && grid(a.symmetricDifference(b)) == expected { $0 != $1 }, "symmetricDifference")

let circle = Path(ellipseIn: square)
check(near(circle.union(b).boundingRect, box), "union of a circle and a rectangle")
check(near(circle.intersection(b).boundingRect, CGRect(x: 50, y: 50, width: 50, height: 50)), "intersection of a circle and a rectangle")

// The fill rule applies to both paths: a square with a smaller one in it has a hole with the even-odd rule only.
var nested = Path(CGRect(x: 0, y: 0, width: 90, height: 90)); nested.addRect(CGRect(x: 30, y: 30, width: 30, height: 30))
func inside(_ path: Path) -> Bool { path.cgPath.contains(CGPoint(x: 40, y: 40)) }
let far = Path(CGRect(x: 500, y: 500, width: 10, height: 10))
check(inside(nested.union(far)) && !inside(nested.union(far, eoFill: true)), "eoFill of union")
check(inside(nested.subtracting(far)) && !inside(nested.subtracting(far, eoFill: true)), "eoFill of subtracting")
check(inside(nested.normalized(eoFill: false)) && !inside(nested.normalized()), "normalized")

var line = Path(); line.move(to: CGPoint(x: -20, y: 50)); line.addLine(to: CGPoint(x: 120, y: 50))
check(near(line.lineIntersection(a).boundingRect, CGRect(x: 0, y: 50, width: 100, height: 0)), "lineIntersection")
check(near(line.lineSubtraction(a).boundingRect, CGRect(x: -20, y: 50, width: 140, height: 0)), "lineSubtraction")

let empty = Path()
check(near(a.union(empty).boundingRect, square) && near(empty.union(a).boundingRect, square), "union with an empty path")
check(near(a.subtracting(empty).boundingRect, square) && empty.subtracting(a).isEmpty, "subtracting with an empty path")
check(a.intersection(empty).isEmpty && empty.intersection(a).isEmpty && a.intersection(far).isEmpty, "an intersection with nothing in common")
check(a.subtracting(a).isEmpty && a.symmetricDifference(a).isEmpty, "nothing is left of a path without itself")
let nan = Path(CGRect(x: 0, y: CGFloat.nan, width: 10, height: 10))
check(near(a.union(nan).boundingRect, square) && near(nan.union(a).boundingRect, square) && nan.subtracting(a).isEmpty && nan.normalized().isEmpty,
      "a path with a coordinate that is not a number counts as empty")

check(a.offsetBy(dx: 3, dy: -4) == Path(square.offsetBy(dx: 3, dy: -4)), "offset of a rectangle")
check(circle.offsetBy(dx: 3, dy: -4) == Path(ellipseIn: square.offsetBy(dx: 3, dy: -4)), "offset of an ellipse")
check(near(line.offsetBy(dx: 3, dy: -4).boundingRect, CGRect(x: -17, y: 46, width: 140, height: 0)), "offset of a line")
check(empty.offsetBy(dx: 3, dy: -4).isEmpty, "offset of an empty path")

print(failures == 0 ? "PASS: swiftui_gui_path_operations" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
