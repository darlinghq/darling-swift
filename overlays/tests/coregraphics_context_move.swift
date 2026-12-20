// CGContext.move(to:) from the CoreGraphics overlay, under Darling. GoPro Player binds its symbol
// ($sSo12CGContextRefa12CoreGraphicsE4move2toySo7CGPointV_tF); without it dyld aborts at the first call.
import CoreGraphics

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let space = CGColorSpaceCreateDeviceRGB()
let premultipliedLast = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
let context = CGBitmapContextCreate(nil, 64, 64, 8, 256, space, premultipliedLast)!.takeRetainedValue()

check(CGContextIsPathEmpty(context), "a new context has no path")
context.move(to: CGPoint(x: 10, y: 20))
check(CGContextGetPathCurrentPoint(context) == CGPoint(x: 10, y: 20), "move(to:) sets the current point")

// move(to:) begins the subpath that addLine(to:) extends.
context.addLine(to: CGPoint(x: 30, y: 40))
check(CGContextGetPathCurrentPoint(context) == CGPoint(x: 30, y: 40), "addLine(to:) moves the current point")
check(CGContextGetPathBoundingBox(context) == CGRect(x: 10, y: 20, width: 20, height: 20),
      "the path runs from the move(to:) point to the line end")

// A second move(to:) moves the current point to the new subpath start; the box covers both segments.
context.move(to: CGPoint(x: 50, y: 5))
check(CGContextGetPathCurrentPoint(context) == CGPoint(x: 50, y: 5), "a second move(to:) starts a new subpath")
context.addLine(to: CGPoint(x: 55, y: 6))
check(CGContextGetPathBoundingBox(context) == CGRect(x: 10, y: 5, width: 45, height: 35),
      "both subpaths are in the bounding box")

// The path is drawn: a filled triangle puts ink at a point inside it and none outside.
CGContextBeginPath(context)
CGContextSetRGBFillColor(context, 1, 0, 0, 1)
context.move(to: CGPoint(x: 0, y: 0))
context.addLine(to: CGPoint(x: 64, y: 0))
context.addLine(to: CGPoint(x: 0, y: 64))
CGContextClosePath(context)
CGContextFillPath(context)
let pixels = CGBitmapContextGetData(context)!.assumingMemoryBound(to: UInt8.self)
func alpha(_ x: Int, _ y: Int) -> UInt8 { pixels[y * 256 + x * 4 + 3] }
// Memory row 0 is the top of the bitmap, so user-space y = 8 is row 55.
check(alpha(8, 55) == 255, "a point inside the triangle is filled")
check(alpha(56, 7) == 0, "a point outside the triangle is not")

if failures == 0 {
    print("ALL PASSED")
} else {
    exit(1)
}
