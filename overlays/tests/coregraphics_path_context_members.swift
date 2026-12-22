// Copyright (C) 2026 Lubos Dolezel
//
// The CGContext, CGPath, CGMutablePath and CGColor members of the CoreGraphics overlay that are thin wrappers over C
// functions: the arguments must reach the C function in the documented order and meaning. Built with -D MAC it runs
// natively on macOS, whose SDK imports the C API differently; the checks are the same.
import CoreGraphics
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func near(_ a: CGPoint, _ b: CGPoint) -> Bool { return abs(a.x - b.x) < 0.01 && abs(a.y - b.y) < 0.01 }
func near(_ a: CGRect, _ b: CGRect) -> Bool {
    return near(a.origin, b.origin) && abs(a.width - b.width) < 0.01 && abs(a.height - b.height) < 0.01
}

let side = 32
#if MAC
func makeContext() -> CGContext {
    return CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                     space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func currentPoint(_ c: CGContext) -> CGPoint { return c.currentPointOfPath }
func pathOf(_ c: CGContext) -> CGPath { return c.path! }
func pointOf(_ p: CGPath) -> CGPoint { return p.currentPoint }
func samePath(_ a: CGPath, _ b: CGPath) -> Bool { return a == b }
func isPathEmpty(_ c: CGContext) -> Bool { return c.isPathEmpty }
func dataOf(_ c: CGContext) -> UnsafeMutableRawPointer { return c.data! }
func fillAll(_ c: CGContext) { c.fill(CGRect(x: 0, y: 0, width: side, height: side)) }
func strokePath(_ c: CGContext) { c.strokePath() }
func setLineWidth(_ c: CGContext, _ w: CGFloat) { c.setLineWidth(w) }
func moveTo(_ c: CGContext, _ p: CGPoint) { c.move(to: p) }
func addLine(_ c: CGContext, _ p: CGPoint) { c.addLine(to: p) }
func addRect(_ c: CGContext, _ r: CGRect) { c.addRect(r) }
func components(_ color: CGColor) -> [CGFloat] { return color.components ?? [] }
#else
func makeContext() -> CGContext {
    return CGBitmapContextCreate(nil, side, side, 8, side * 4, CGColorSpaceCreateDeviceRGB(),
                                CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
}
func currentPoint(_ c: CGContext) -> CGPoint { return CGContextGetPathCurrentPoint(c) }
func pathOf(_ c: CGContext) -> CGPath { return CGContextCopyPath(c)! }
func pointOf(_ p: CGPath) -> CGPoint { return CGPathGetCurrentPoint(p) }
func samePath(_ a: CGPath, _ b: CGPath) -> Bool { return CGPathEqualToPath(a, b) }
func isPathEmpty(_ c: CGContext) -> Bool { return CGContextIsPathEmpty(c) }
func dataOf(_ c: CGContext) -> UnsafeMutableRawPointer { return CGBitmapContextGetData(c)! }
func fillAll(_ c: CGContext) { CGContextFillRect(c, CGRect(x: 0, y: 0, width: side, height: side)) }
func strokePath(_ c: CGContext) { CGContextStrokePath(c) }
func setLineWidth(_ c: CGContext, _ w: CGFloat) { CGContextSetLineWidth(c, w) }
func moveTo(_ c: CGContext, _ p: CGPoint) { CGContextMoveToPoint(c, p.x, p.y) }
func addLine(_ c: CGContext, _ p: CGPoint) { CGContextAddLineToPoint(c, p.x, p.y) }
func addRect(_ c: CGContext, _ r: CGRect) { CGContextAddRect(c, r) }
func components(_ color: CGColor) -> [CGFloat] {
    guard let p = CGColorGetComponents(color) else { return [] }
    return (0..<Int(CGColorGetNumberOfComponents(color))).map { p[$0] }
}
#endif

func subpathCount(_ p: CGPath) -> Int {
    var n = 0
    p.applyWithBlock { if $0.pointee.type == .moveToPoint { n += 1 } }
    return n
}

// Alpha of the pixel whose centre is (x + 0.5, y + 0.5) in user space (origin bottom left, rows stored top first).
func alpha(_ c: CGContext, _ x: Int, _ y: Int) -> UInt8 {
    return dataOf(c).load(fromByteOffset: (side - 1 - y) * side * 4 + x * 4 + 3, as: UInt8.self)
}

// A ring: two squares drawn in the same direction. Winding fills the hole, even-odd leaves it out.
func addRing(_ c: CGContext) {
    addRect(c, CGRect(x: 4, y: 4, width: 24, height: 24))
    addRect(c, CGRect(x: 12, y: 12, width: 8, height: 8))
}
let ringPath: CGPath = {
    let p = CGMutablePath()
    p.addRect(CGRect(x: 4, y: 4, width: 24, height: 24))
    p.addRect(CGRect(x: 12, y: 12, width: 8, height: 8))
    return p
}()

// CGContext.textPosition
do {
    let c = makeContext()
    c.textPosition = CGPoint(x: 3, y: 4)
    check(c.textPosition == CGPoint(x: 3, y: 4), "textPosition reads back what was set")
}

// CGContext.fillPath(using:)
do {
    let c = makeContext()
    addRing(c)
    c.fillPath(using: .evenOdd)
    check(alpha(c, 6, 6) == 255 && alpha(c, 16, 16) == 0, "fillPath(using: .evenOdd) leaves the hole")
    let w = makeContext()
    addRing(w)
    w.fillPath()
    check(alpha(w, 6, 6) == 255 && alpha(w, 16, 16) == 255, "fillPath() fills with the winding rule")
}

// CGContext.clip(using:)
do {
    let c = makeContext()
    addRing(c)
    c.clip(using: .evenOdd)
    fillAll(c)
    check(alpha(c, 6, 6) == 255 && alpha(c, 16, 16) == 0 && alpha(c, 1, 1) == 0, "clip(using: .evenOdd) leaves the hole out")
    let w = makeContext()
    addRing(w)
    w.clip()
    fillAll(w)
    check(alpha(w, 6, 6) == 255 && alpha(w, 16, 16) == 255 && alpha(w, 1, 1) == 0, "clip() uses the winding rule")
}

// CGContext.setLineDash(phase:lengths:): dashes of 4 on, 4 off along a horizontal line.
do {
    let c = makeContext()
    setLineWidth(c, 4)
    c.setLineDash(phase: 0, lengths: [4, 4])
    moveTo(c, CGPoint(x: 0, y: 16))
    addLine(c, CGPoint(x: CGFloat(side), y: 16))
    strokePath(c)
    check(alpha(c, 1, 16) == 255 && alpha(c, 5, 16) == 0 && alpha(c, 9, 16) == 255 && alpha(c, 13, 16) == 0,
          "setLineDash(phase: 0, lengths: [4, 4]) dashes the stroke")
    let p = makeContext()
    setLineWidth(p, 4)
    p.setLineDash(phase: 4, lengths: [4, 4])
    moveTo(p, CGPoint(x: 0, y: 16))
    addLine(p, CGPoint(x: CGFloat(side), y: 16))
    strokePath(p)
    check(alpha(p, 1, 16) == 0 && alpha(p, 5, 16) == 255, "the phase shifts the dash pattern")
}

// CGContext.addCurve(to:control1:control2:) and addLines(between:)
do {
    let c = makeContext()
    moveTo(c, CGPoint(x: 0, y: 0))
    c.addCurve(to: CGPoint(x: 30, y: 0), control1: CGPoint(x: 0, y: 30), control2: CGPoint(x: 30, y: 30))
    check(currentPoint(c) == CGPoint(x: 30, y: 0), "addCurve(to:control1:control2:) ends at the end point")
    let expected = CGMutablePath()
    expected.move(to: CGPoint(x: 0, y: 0))
    expected.addCurve(to: CGPoint(x: 30, y: 0), control1: CGPoint(x: 0, y: 30), control2: CGPoint(x: 30, y: 30))
    check(samePath(pathOf(c), expected), "addCurve(to:control1:control2:) adds the same curve as CGMutablePath")

    let l = makeContext()
    l.addLines(between: [CGPoint(x: 1, y: 2), CGPoint(x: 5, y: 2), CGPoint(x: 5, y: 9)])
    check(currentPoint(l) == CGPoint(x: 5, y: 9), "addLines(between:) ends at the last point")
    check(pathOf(l).boundingBoxOfPath == CGRect(x: 1, y: 2, width: 4, height: 7), "addLines(between:) covers every point")
    let e = makeContext()
    e.addLines(between: [])
    check(isPathEmpty(e), "addLines(between: []) adds nothing")
}

// CGMutablePath arcs
do {
    let p = CGMutablePath()
    p.addRelativeArc(center: .zero, radius: 10, startAngle: 0, delta: .pi / 2)
    check(near(pointOf(p), CGPoint(x: 0, y: 10)), "addRelativeArc ends at startAngle + delta")
    check(near(p.boundingBoxOfPath, CGRect(x: 0, y: 0, width: 10, height: 10)), "addRelativeArc covers a quarter circle")
    let t = CGMutablePath()
    t.addRelativeArc(center: .zero, radius: 10, startAngle: 0, delta: .pi / 2,
                     transform: CGAffineTransform(translationX: 100, y: 0))
    check(near(pointOf(t), CGPoint(x: 100, y: 10)), "addRelativeArc applies the transform")

    let ccw = CGMutablePath()
    ccw.addArc(center: .zero, radius: 10, startAngle: 0, endAngle: .pi / 2, clockwise: false)
    check(near(pointOf(ccw), CGPoint(x: 0, y: 10)), "addArc(center:) ends at endAngle")
    check(near(ccw.boundingBoxOfPath, CGRect(x: 0, y: 0, width: 10, height: 10)), "addArc(clockwise: false) is the short way")
    let cw = CGMutablePath()
    cw.addArc(center: .zero, radius: 10, startAngle: 0, endAngle: .pi / 2, clockwise: true)
    check(near(cw.boundingBoxOfPath, CGRect(x: -10, y: -10, width: 20, height: 20)), "addArc(clockwise: true) is the long way")
    let ct = CGMutablePath()
    ct.addArc(center: .zero, radius: 10, startAngle: 0, endAngle: .pi / 2, clockwise: false,
              transform: CGAffineTransform(scaleX: 2, y: 1))
    check(near(ct.boundingBoxOfPath, CGRect(x: 0, y: 0, width: 20, height: 10)), "addArc(center:) applies the transform")

    let tg = CGMutablePath()
    tg.move(to: .zero)
    tg.addArc(tangent1End: CGPoint(x: 10, y: 0), tangent2End: CGPoint(x: 10, y: 10), radius: 5)
    check(near(pointOf(tg), CGPoint(x: 10, y: 5)), "addArc(tangent1End:tangent2End:radius:) ends on the second tangent")
    let tt = CGMutablePath()
    // The current point is already in path space; only the tangent points are transformed.
    tt.move(to: CGPoint(x: 0, y: 50))
    tt.addArc(tangent1End: CGPoint(x: 10, y: 0), tangent2End: CGPoint(x: 10, y: 10), radius: 5,
              transform: CGAffineTransform(translationX: 0, y: 50))
    check(near(pointOf(tt), CGPoint(x: 10, y: 55)), "addArc(tangent1End:) applies the transform")
}

// CGPath.contains(_:using:transform:)
do {
    let square = CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil)
    check(square.contains(CGPoint(x: 5, y: 5)) && !square.contains(CGPoint(x: 15, y: 5)), "contains(_:) tests the fill")
    check(ringPath.contains(CGPoint(x: 16, y: 16)), "contains(_:) uses the winding rule by default")
    check(!ringPath.contains(CGPoint(x: 16, y: 16), using: .evenOdd), "contains(_:using: .evenOdd) leaves the hole out")
    check(ringPath.contains(CGPoint(x: 6, y: 6), using: .evenOdd), "contains(_:using: .evenOdd) keeps the ring")
    check(square.contains(CGPoint(x: 5, y: 5), using: .evenOdd, transform: .identity), "contains(_:using:transform:) with .identity")
}

// CGPath.copy(dashingWithPhase:lengths:transform:): a line of length 10 dashed 2 on, 2 off.
do {
    let line = CGMutablePath()
    line.move(to: CGPoint(x: 0, y: 1))
    line.addLine(to: CGPoint(x: 10, y: 1))
    let dashed = line.copy(dashingWithPhase: 0, lengths: [2, 2])
    check(subpathCount(dashed) == 3, "copy(dashingWithPhase:) gives the three dashes of [2, 2]")
    check(near(dashed.boundingBoxOfPath, CGRect(x: 0, y: 1, width: 10, height: 0)), "the dashes span the whole line")
    let shifted = line.copy(dashingWithPhase: 2, lengths: [2, 2])
    check(subpathCount(shifted) == 2, "a phase of one dash skips the first dash")
    check(near(shifted.boundingBoxOfPath, CGRect(x: 2, y: 1, width: 6, height: 0)), "the phase moves the pattern along the line")
    let moved = line.copy(dashingWithPhase: 0, lengths: [2, 2], transform: CGAffineTransform(translationX: 100, y: 0))
    check(subpathCount(moved) == 3 && near(moved.boundingBoxOfPath, CGRect(x: 100, y: 1, width: 10, height: 0)),
          "the transform is applied to the dashes")
}

// CGPath boolean operations
do {
    let a = CGPath(rect: CGRect(x: 0, y: 0, width: 4, height: 4), transform: nil)
    let b = CGPath(rect: CGRect(x: 2, y: 2, width: 4, height: 4), transform: nil)
    let far = CGPath(rect: CGRect(x: 10, y: 10, width: 1, height: 1), transform: nil)
    check(a.intersects(b) && !a.intersects(far), "intersects(_:)")
    let x = a.symmetricDifference(b)
    check(x.boundingBoxOfPath == CGRect(x: 0, y: 0, width: 6, height: 6), "symmetricDifference covers both squares")
    check(x.contains(CGPoint(x: 1, y: 1)) && x.contains(CGPoint(x: 5, y: 5)) && !x.contains(CGPoint(x: 3, y: 3)),
          "symmetricDifference leaves the overlap out")
    let line = CGMutablePath()
    line.move(to: CGPoint(x: 0, y: 1))
    line.addLine(to: CGPoint(x: 10, y: 1))
    let box = CGPath(rect: CGRect(x: 2, y: 0, width: 4, height: 4), transform: nil)
    let inside = line.lineIntersection(box)
    check(near(inside.boundingBoxOfPath, CGRect(x: 2, y: 1, width: 4, height: 0)), "lineIntersection keeps the part inside")
    let outside = line.lineSubtracting(box)
    check(near(outside.boundingBoxOfPath, CGRect(x: 0, y: 1, width: 10, height: 0)), "lineSubtracting keeps both outer parts")
    let n = ringPath.normalized(using: .evenOdd)
    check(!n.contains(CGPoint(x: 16, y: 16)) && n.contains(CGPoint(x: 6, y: 6)),
          "normalized(using: .evenOdd) keeps the hole under the winding rule")
    let two = CGMutablePath()
    two.addRect(CGRect(x: 0, y: 0, width: 2, height: 2))
    two.addRect(CGRect(x: 5, y: 5, width: 2, height: 2))
    check(two.componentsSeparated().count == 2, "componentsSeparated() splits disjoint squares")
    check(ringPath.componentsSeparated(using: .evenOdd).count == 1, "a ring is one component")
}

// CGColor from a color literal
do {
    let color: CGColor = #colorLiteral(red: 1, green: 0.5, blue: 0.25, alpha: 0.75)
    let parts = components(color)
    check(parts.count == 4 && abs(parts[0] - 1) < 0.001 && abs(parts[1] - 0.5) < 0.001 && abs(parts[2] - 0.25) < 0.001
          && abs(parts[3] - 0.75) < 0.001, "#colorLiteral makes an RGBA CGColor")
}

print(failures == 0 ? "PASS: coregraphics_path_context_members" : "FAIL: coregraphics_path_context_members (\(failures))")
exit(failures == 0 ? 0 : 1)
