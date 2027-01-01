// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: convolution with separable kernels.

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
    let area = vImage.Size(width: 5, height: 3), horizontal: [Float] = [0.25, 0.5, 0.25], vertical: [Float] = [0.5, 1, 0.5]
    let dot: [Float] = [0, 0, 0, 0, 0, 0, 0, 160, 0, 0, 0, 0, 0, 0, 0], expected: [Float] = [0, 20, 40, 20, 0, 0, 40, 80, 40, 0, 0, 20, 40, 20, 0]

    let floats = Buffer<vImage.PlanarF>(pixelValues: dot, size: area), floatResult = Buffer<vImage.PlanarF>(size: area)
    floats.separableConvolve(horizontalKernel: horizontal, verticalKernel: vertical, bias: 0.5, edgeMode: .extend, destination: floatResult)
    expect(near(floatResult.array, expected.map { $0 + 0.5 }), "PlanarF")
    let bytes = Buffer<vImage.Planar8>(pixelValues: dot.map { UInt8($0) }, size: area), byteResult = Buffer<vImage.Planar8>(size: area)
    bytes.separableConvolve(horizontalKernel: horizontal, verticalKernel: vertical, edgeMode: .extend, destination: byteResult)
    expect(close(byteResult.array, expected.map { Int($0) }), "Planar8")
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: dot.flatMap { [UInt8($0), 0, UInt8($0 / 2), 9] }, size: area), colorResult = Buffer<vImage.Interleaved8x4>(size: area)
    color.separableConvolve(horizontalKernel: horizontal, verticalKernel: vertical.map { $0 / 2 }, edgeMode: .extend, destination: colorResult)
    expect(close(colorResult.array, expected.flatMap { [Int($0 / 2), 0, Int($0 / 4), 9] }), "8x4")
    // One direction at a time
    for (across, down, expected) in [(horizontal, [1], [0, 0, 0, 0, 0, 0, 40, 80, 40, 0, 0, 0, 0, 0, 0]), ([1], horizontal, [0, 0, 40, 0, 0, 0, 0, 80, 0, 0, 0, 0, 40, 0, 0])] as [([Float], [Float], [Float])] {
        let line = Buffer<vImage.PlanarF>(size: area), byteLine = Buffer<vImage.Planar8>(size: area), colorLine = Buffer<vImage.Interleaved8x4>(size: area)
        floats.separableConvolve(horizontalKernel: across, verticalKernel: down, edgeMode: .extend, destination: line)
        expect(near(line.array, expected), "PlanarF, kernels of \(across.count) and \(down.count) values")
        bytes.separableConvolve(horizontalKernel: across, verticalKernel: down, bias: 5, edgeMode: .extend, destination: byteLine)
        expect(close(byteLine.array, expected.map { Int($0) + 5 }), "Planar8, kernels of \(across.count) and \(down.count) values")
        color.separableConvolve(horizontalKernel: across, verticalKernel: down, edgeMode: .extend, destination: colorLine)
        expect(close(colorLine.array, expected.flatMap { [Int($0), 0, Int($0 / 2), 9] }), "8x4, kernels of \(across.count) and \(down.count) values")
    }
    let filled = Buffer<vImage.PlanarF>(size: area)
    floats.separableConvolve(horizontalKernel: horizontal, verticalKernel: [1], edgeMode: .fill(backgroundColor: 100), destination: filled)
    expect(near(filled.array, [25, 0, 0, 0, 25, 25, 40, 80, 40, 25, 25, 0, 0, 0, 25]), "PlanarF with a background color")
    let planes = Buffer<vImage.PlanarFx2>(planarBuffers: [floats, floatResult]), planesResult = Buffer<vImage.PlanarFx2>(size: area)
    planes.separableConvolve(horizontalKernel: [1], verticalKernel: [2], edgeMode: .extend, destination: planesResult)
    expect(near(planesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, (dot + expected.map { $0 + 0.5 }).map { $0 * 2 }), "PlanarFx2")
    let bytePlanes = Buffer<vImage.Planar8x2>(planarBuffers: [bytes, byteResult]), bytePlanesResult = Buffer<vImage.Planar8x2>(size: area)
    bytePlanes.separableConvolve(horizontalKernel: [1], verticalKernel: [0.5], edgeMode: .extend, destination: bytePlanesResult)
    expect(close(bytePlanesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, (dot + expected).map { Int($0 / 2) }), "Planar8x2")

#if !arch(x86_64)
    let half = Buffer<vImage.Planar16F>(pixelValues: dot.map { Float16($0) }, size: area), halfResult = Buffer<vImage.Planar16F>(size: area)
    for useFloat16Accumulator in [false, true] {
        half.separableConvolve(horizontalKernel: horizontal, verticalKernel: vertical, bias: 0.5, edgeMode: .extend,
                               useFloat16Accumulator: useFloat16Accumulator, destination: halfResult)
        expect(near(halfResult.array.map { Float($0) }, expected.map { $0 + 0.5 }), "Planar16F")
    }
#endif
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
