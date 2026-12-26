// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: compositing, blending and flood fill.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    func close(_ a: [UInt8], _ b: [Int]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - $1) <= 1 } }
    let one = vImage.Size(width: 1, height: 1), grid = vImage.Size(width: 4, height: 3)
    func bytes(_ values: [UInt8]) -> Buffer<vImage.Interleaved8x4> { Buffer<vImage.Interleaved8x4>(pixelValues: values, size: one) }
    func floats(_ values: [Float]) -> Buffer<vImage.InterleavedFx4> { Buffer<vImage.InterleavedFx4>(pixelValues: values, size: one) }

    // ARGB
    let result = Buffer<vImage.Interleaved8x4>(size: one), resultF = Buffer<vImage.InterleavedFx4>(size: one)
    let composites: [(String, vImage.CompositeMode<UInt8>, [UInt8], [UInt8], [Int])] = [
        ("premultiplied", .premultiplied, [128, 64, 0, 128], [255, 100, 200, 50], [255, 114, 100, 153]),
        ("nonpremultiplied", .nonpremultiplied, [128, 200, 100, 0], [255, 100, 200, 50], [255, 150, 150, 25]),
        ("nonpremultipliedToPremultiplied", .nonpremultipliedToPremultiplied, [128, 200, 100, 0], [100, 50, 100, 20], [178, 125, 100, 10]),
        ("constant alpha", .premultipliedWithConstantAlpha(128), [255, 100, 200, 50], [100, 50, 100, 20], [178, 75, 150, 35]),
    ]
    for (name, mode, top, bottom, expected) in composites {
        bytes(bottom).alphaComposite(mode, topLayer: bytes(top), destination: result)
        expect(close(result.array, expected), "alphaComposite 8x4 \(name)")
    }
    let compositesF: [(String, vImage.CompositeMode<Float>, [Float], [Float], [Float])] = [
        ("premultiplied", .premultiplied, [0.5, 0.25, 0, 0.5], [1, 0.4, 0.8, 0.2], [1, 0.45, 0.4, 0.6]),
        ("nonpremultiplied", .nonpremultiplied, [0.5, 0.8, 0.4, 0], [1, 0.4, 0.8, 0.2], [1, 0.6, 0.6, 0.1]),
        ("nonpremultipliedToPremultiplied", .nonpremultipliedToPremultiplied, [0.5, 0.8, 0.4, 0], [0.4, 0.2, 0.4, 0], [0.7, 0.5, 0.4, 0]),
        ("constant alpha", .premultipliedWithConstantAlpha(0.5), [1, 0.4, 0.8, 0.2], [0.4, 0.2, 0.4, 0], [0.7, 0.3, 0.6, 0.1]),
    ]
    for (name, mode, top, bottom, expected) in compositesF {
        floats(bottom).alphaComposite(mode, topLayer: floats(top), destination: resultF)
        expect(near(resultF.array, expected), "alphaComposite Fx4 \(name)")
    }

    // RGBA
    let blends: [(vImage.BlendMode, [Int])] = [(.multiply, [64, 0, 100, 255]), (.screen, [192, 200, 255, 255]), (.darken, [128, 0, 100, 255]), (.lighten, [128, 200, 255, 255])]
    for (mode, expected) in blends {
        bytes([128, 200, 100, 255]).premultipliedAlphaBlend(mode, topLayer: bytes([128, 0, 255, 255]), destination: result)
        expect(close(result.array, expected), "premultipliedAlphaBlend \(mode)")
    }

    let untouched = Buffer<vImage.Planar8>(pixelValues: [1, 2, 3], size: vImage.Size(width: 3, height: 1))
    untouched.floodFill(from: CGPoint(x: 9, y: 0), newColor: 99, connectivity: .edges)
    expect(untouched.array == [1, 2, 3], "floodFill from a seed outside the image")

    // Flood fill from the last pixel. The two pixels at the start touch the others at a corner.
    let image: [UInt8] = [1, 1, 0, 0, 0, 0, 1, 0, 1, 0, 1, 1], seed = CGPoint(x: 3, y: 2)
    let edges: [UInt8] = [1, 1, 0, 0, 0, 0, 9, 0, 1, 0, 9, 9], corners: [UInt8] = [9, 9, 0, 0, 0, 0, 9, 0, 1, 0, 9, 9]
    for (connectivity, expected) in [(vImage.FloodFillConnectivity.edges, edges), (.edgesAndCorners, corners)] {
        let planar = Buffer<vImage.Planar8>(pixelValues: image, size: grid)
        planar.floodFill(from: seed, newColor: 9, connectivity: connectivity)
        expect(planar.array == expected, "floodFill Planar8 \(connectivity)")
        let wide = Buffer<vImage.Planar16U>(pixelValues: image.map { UInt16($0) }, size: grid)
        wide.floodFill(from: seed, newColor: 999, connectivity: connectivity)
        expect(wide.array == expected.map { $0 == 9 ? 999 : UInt16($0) }, "floodFill Planar16U \(connectivity)")
        let color = Buffer<vImage.Interleaved8x4>(pixelValues: image.flatMap { [$0, 5, 6, 7] }, size: grid)
        color.floodFill(from: seed, newColor: (9, 1, 2, 3), connectivity: connectivity)
        expect(color.array == expected.flatMap { $0 == 9 ? [9, 1, 2, 3] : [$0, 5, 6, 7] }, "floodFill 8x4 \(connectivity)")
        let wideColor = Buffer<vImage.Interleaved16Ux4>(pixelValues: image.flatMap { [UInt16($0), 5, 6, 7] }, size: grid)
        wideColor.floodFill(from: seed, newColor: (999, 1, 2, 3), connectivity: connectivity)
        expect(wideColor.array == expected.flatMap { $0 == 9 ? [999, 1, 2, 3] : [UInt16($0), 5, 6, 7] }, "floodFill 16Ux4 \(connectivity)")
    }
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
