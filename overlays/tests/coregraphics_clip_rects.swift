// Copyright (C) 2026 Darling Developers
//
// Tests CGContext.clip(to: [CGRect]) in the CoreGraphics Swift overlay.
// Built with -D MAC it runs natively on macOS, whose SDK imports the C API differently; the checks are the same.

import CoreGraphics
import Darwin

let width = 80
let height = 50
let bytesPerRow = width * 4

#if MAC
func makeContext() -> CGContext {
    return CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
}
func dataOf(_ c: CGContext) -> UnsafeMutablePointer<UInt8> {
    return c.data!.assumingMemoryBound(to: UInt8.self)
}
func clipBoundingBox(_ c: CGContext) -> CGRect { return c.boundingBoxOfClipPath }
func setFillWhite(_ c: CGContext) { c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1) }
func fillRect(_ c: CGContext, _ r: CGRect) { c.fill(r) }
func clipRect(_ c: CGContext, _ r: CGRect) { c.clip(to: r) }
#else
func makeContext() -> CGContext {
    return CGBitmapContextCreate(
        nil,
        width,
        height,
        8,
        bytesPerRow,
        CGColorSpaceCreateDeviceRGB(),
        CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
    )!.takeRetainedValue()
}
func dataOf(_ c: CGContext) -> UnsafeMutablePointer<UInt8> {
    return CGBitmapContextGetData(c)!.assumingMemoryBound(to: UInt8.self)
}
func clipBoundingBox(_ c: CGContext) -> CGRect { return CGContextGetClipBoundingBox(c) }
func setFillWhite(_ c: CGContext) { CGContextSetRGBFillColor(c, 1, 1, 1, 1) }
func fillRect(_ c: CGContext, _ r: CGRect) { CGContextFillRect(c, r) }
func clipRect(_ c: CGContext, _ r: CGRect) { CGContextClipToRect(c, r) }
#endif

func redAt(_ ctx: CGContext, _ x: Int, _ y: Int) -> UInt8 {
    // Bitmap row 0 is top (y = height - 1 in CG coordinates).
    let row = height - 1 - y
    return dataOf(ctx)[row * bytesPerRow + x * 4]
}

setbuf(stdout, nil)

func runTests() -> Int {
    var failures = 0
    func check(_ condition: Bool, _ what: String) {
        print(condition ? "PASS" : "FAIL", what)
        if !condition { failures += 1 }
    }

    let sym = "$sSo12CGContextRefa12CoreGraphicsE4clip2toySaySo6CGRectVG_tF"
    check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")

    let canvas = CGRect(x: 0, y: 0, width: width, height: height)
    let r1 = CGRect(x: 10, y: 10, width: 20, height: 20)
    let r2 = CGRect(x: 50, y: 10, width: 10, height: 30)

    // 1. Disjoint two-rect clip union
    do {
        let ctx = makeContext()
        ctx.saveGState()
        ctx.clip(to: [r1, r2])
        let bbox = clipBoundingBox(ctx)
        check(bbox == CGRect(x: 10, y: 10, width: 50, height: 30), "clip bounding box matches union \(bbox)")
        setFillWhite(ctx)
        fillRect(ctx, canvas)
        ctx.restoreGState()

        check(redAt(ctx, 20, 20) == 255, "pixel inside first clip rect is filled")
        check(redAt(ctx, 55, 25) == 255, "pixel inside second clip rect is filled")
        check(redAt(ctx, 40, 20) == 0, "pixel in gap between clip rects stays untouched")
        check(redAt(ctx, 5, 5) == 0, "pixel outside clip rects stays untouched")
    }

    // 2. Intersection with an existing clip region
    do {
        let ctx = makeContext()
        ctx.saveGState()
        clipRect(ctx, CGRect(x: 0, y: 0, width: 55, height: 50))
        ctx.clip(to: [r1, r2])
        let bbox = clipBoundingBox(ctx)
        check(bbox == CGRect(x: 10, y: 10, width: 45, height: 30), "intersected clip bounding box is \(bbox)")
        setFillWhite(ctx)
        fillRect(ctx, canvas)
        ctx.restoreGState()

        check(redAt(ctx, 20, 20) == 255, "pixel inside r1 and prior clip is filled")
        check(redAt(ctx, 52, 25) == 255, "pixel inside clipped r2 is filled")
        check(redAt(ctx, 57, 25) == 0, "pixel in r2 beyond prior clip stays untouched")
        check(redAt(ctx, 40, 20) == 0, "pixel in gap stays untouched")
    }

    // 3. Empty rect array does not crash and leaves the existing clip unchanged
    do {
        let ctx = makeContext()
        let before = clipBoundingBox(ctx)
        ctx.clip(to: [])
        let after = clipBoundingBox(ctx)
        check(after == before, "empty clip(to: []) preserves existing clip bounding box")
    }

    return failures
}

let failures = runTests()
print(failures == 0 ? "PASS all" : "FAIL \(failures)")
exit(failures == 0 ? 0 : 1)
