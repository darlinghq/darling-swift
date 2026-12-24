// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: perspective transforms. Exact values are only expected where no resampling is needed.

import Accelerate
import CoreGraphics

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 14.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let size = vImage.Size(width: 3, height: 2)

    let gray = Buffer<vImage.Planar8>(pixelValues: (1 ... 6).map { UInt8($0) }, size: size), grayResult = Buffer<vImage.Planar8>(size: size)
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: (0 ..< 24).map { UInt8($0) }, size: size), colorResult = Buffer<vImage.Interleaved8x4>(size: size)
    let words = Buffer<vImage.Interleaved16Ux4>(pixelValues: (0 ..< 24).map { UInt16($0) }, size: size), wordsResult = Buffer<vImage.Interleaved16Ux4>(size: size)

    let corners = (CGPoint(x: 0, y: 0), CGPoint(x: 100, y: 0), CGPoint(x: 100, y: 100), CGPoint(x: 0, y: 100))
    let moved = (CGPoint(x: 10, y: 20), CGPoint(x: 110, y: 20), CGPoint(x: 110, y: 120), CGPoint(x: 10, y: 120))
    let shift = vImage_PerpsectiveTransform(source: corners, destination: moved)!
    expect(near([shift.a, shift.b, shift.c, shift.d].map { $0 / shift.v }, [1, 0, 0, 1]) && near([shift.tx / shift.v, shift.ty / shift.v], [10, 20]),
           "a move as a perspective transform")
    let identity = vImage_PerpsectiveTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0, vx: 0, vy: 0, v: 1)
    let far = vImage_PerpsectiveTransform(a: 1, b: 0, c: 0, d: 1, tx: 100, ty: 0, vx: 0, vy: 0, v: 1)
    gray.transform(identity, interpolation: .nearest, backgroundColor: 9, destination: grayResult)
    expect(grayResult.array == gray.array, "perspective identity Planar8")
    color.transform(identity, interpolation: .linear, backgroundColor: (1, 2, 3, 4), destination: colorResult)
    expect(colorResult.array == color.array, "perspective identity 8x4")
    color.transform(far, interpolation: .nearest, backgroundColor: (1, 2, 3, 4), destination: colorResult)
    expect(colorResult.array == (0 ..< 24).map { UInt8($0 % 4 + 1) }, "perspective background 8x4")
    words.transform(far, interpolation: .nearest, backgroundColor: (1, 2, 3, 4), destination: wordsResult)
    expect(wordsResult.array == (0 ..< 24).map { UInt16($0 % 4 + 1) }, "perspective background 16Ux4")
    let plane = Buffer<vImage.Planar16U>(pixelValues: (0 ..< 6).map { UInt16($0) }, size: size), planeResult = Buffer<vImage.Planar16U>(size: size)
    plane.transform(far, interpolation: .nearest, backgroundColor: 999, destination: planeResult)
    expect(planeResult.array == [UInt16](repeating: 999, count: 6), "perspective background Planar16U")
    #if !arch(x86_64) // which has no Float16
    let half = Buffer<vImage.Planar16F>(pixelValues: [Float16](repeating: 2, count: 6), size: size), halfResult = Buffer<vImage.Planar16F>(size: size)
    half.transform(far, interpolation: .nearest, backgroundColor: 0x3C00, destination: halfResult)
    expect(halfResult.array == [Float16](repeating: 1, count: 6), "perspective background Planar16F")
    let halfColor = Buffer<vImage.Interleaved16Fx4>(pixelValues: [Float16](repeating: 2, count: 24), size: size), halfColorResult = Buffer<vImage.Interleaved16Fx4>(size: size)
    halfColor.transform(far, interpolation: .nearest, backgroundColor: (0x3C00, 0, 0, 0xBC00), destination: halfColorResult)
    expect(halfColorResult.array == (0 ..< 24).map { [1, 0, 0, -1][$0 % 4] }, "perspective background 16Fx4")
    #endif
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
