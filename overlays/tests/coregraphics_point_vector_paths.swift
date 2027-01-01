// Copyright (C) 2026 Lubos Dolezel
// CGPoint: Hashable, the CGVector members (zero, initializers, Equatable, Hashable, Codable,
// debugDescription), CGContext.strokeLineSegments(between:) and the CGPath dashing and stroking copies.
import CoreGraphics
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func near(_ a: CGFloat, _ b: CGFloat) -> Bool { return abs(a - b) < 0.01 }

// CGPoint: Hashable agrees with ==.
let p = CGPoint(x: 1, y: 2)
check(p.hashValue == CGPoint(x: 1, y: 2).hashValue, "equal points hash equally")
check(CGPoint(x: 0, y: 0).hashValue == CGPoint(x: -0.0, y: -0.0).hashValue, "-0 and +0 points hash equally")
check(Set([p, CGPoint(x: 1, y: 2), .zero]).count == 2, "Set dedupes equal points")

// CGVector members.
let v = CGVector(dx: 3, dy: 4)
check(CGVector.zero == CGVector(dx: 0.0, dy: 0.0), "CGVector.zero")
check(CGVector(dx: 3 as Int, dy: 4 as Int) == v && CGVector(dx: 3.0 as Double, dy: 4.0 as Double) == v, "Int and Double initializers")
check(v != CGVector(dx: 4, dy: 3), "== compares dx and dy")
check(Set([v, CGVector(dx: 3, dy: 4), .zero]).count == 2, "Set dedupes equal vectors")
check(v.debugDescription == "(3.0, 4.0)", "debugDescription \(v.debugDescription)")
let json = try! JSONEncoder().encode(v)
check(String(data: json, encoding: .utf8) == "[3,4]", "a vector encodes as [dx, dy]: \(String(data: json, encoding: .utf8) ?? "nil")")
check((try? JSONDecoder().decode(CGVector.self, from: Data("[5,6]".utf8))) == CGVector(dx: 5, dy: 6), "a vector decodes from [dx, dy]")
check((try? JSONDecoder().decode(CGVector.self, from: Data("[5]".utf8))) == nil, "decoding a short array throws")

// strokeLineSegments(between:) strokes each pair of points: (0,1)-(8,1) and (0,6)-(8,6), 2 pixels wide.
let space = CGColorSpaceCreateDeviceRGB()
let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
let ctx = CGBitmapContextCreate(nil, 8, 8, 8, 32, space, info)!.takeRetainedValue()
CGContextSetRGBStrokeColor(ctx, 1, 0, 0, 1)
CGContextSetLineWidth(ctx, 2)
ctx.strokeLineSegments(between: [CGPoint(x: 0, y: 1), CGPoint(x: 8, y: 1), CGPoint(x: 0, y: 6), CGPoint(x: 8, y: 6)])
let px = CGBitmapContextGetData(ctx)!.assumingMemoryBound(to: UInt8.self)
// Bitmap rows run top-down, user space bottom-up: y = 1 is row 6, y = 6 is row 1, y = 3.5 is row 4.
func red(row: Int, col: Int) -> UInt8 { return px[row * 32 + col * 4] }
check(red(row: 6, col: 4) == 255, "first segment drawn (\(red(row: 6, col: 4)))")
check(red(row: 1, col: 4) == 255, "second segment drawn (\(red(row: 1, col: 4)))")
check(red(row: 4, col: 4) == 0, "nothing between the segments (\(red(row: 4, col: 4)))")

// copy(strokingWithWidth:...) outlines a 10-point line 4 points wide with butt caps.
let line = CGMutablePath()
line.move(to: CGPoint(x: 0, y: 0))
line.addLine(to: CGPoint(x: 10, y: 0))
let outline = line.copy(strokingWithWidth: 4, lineCap: .butt, lineJoin: .miter, miterLimit: 10)
let ob = outline.boundingBox
check(near(ob.minX, 0) && near(ob.maxX, 10) && near(ob.minY, -2) && near(ob.maxY, 2), "stroked outline bounds \(ob)")
check(CGPathContainsPoint(outline, nil, CGPoint(x: 5, y: 1), false), "outline contains a point inside the stroke")
check(!CGPathContainsPoint(outline, nil, CGPoint(x: 5, y: 3), false), "outline excludes a point outside the stroke")
let moved = line.copy(strokingWithWidth: 4, lineCap: .butt, lineJoin: .miter, miterLimit: 10,
                      transform: CGAffineTransform(translationX: 0, y: 10))
check(near(moved.boundingBox.minY, 8) && near(moved.boundingBox.maxY, 12), "the transform applies to the outline \(moved.boundingBox)")

// copy(dashingWithPhase:lengths:) keeps the "on" stretches: with [3, 2] and phase 0 the last dash is 5..8,
// so the dashed path ends at x = 8; with phase 3 the pattern starts in a gap and the first dash begins at 2.
let dashed = line.copy(dashingWithPhase: 0, lengths: [3, 2])
let db = dashed.boundingBox
check(!dashed.isEmpty && near(db.minX, 0) && near(db.maxX, 8), "dashed path bounds \(db)")
let shifted = line.copy(dashingWithPhase: 3, lengths: [3, 2])
check(near(shifted.boundingBox.minX, 2) && near(shifted.boundingBox.maxX, 10), "phase shifts the dashes \(shifted.boundingBox)")

if failures == 0 {
    print("ALL PASSED")
} else {
    print("\(failures) FAILED")
    exit(1)
}
