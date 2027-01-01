// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: clipping, thresholds, interpolation and matrices. Values are Apple's documented examples where there is one.

import Accelerate
import simd

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let six = vImage.Size(width: 6, height: 1), one = vImage.Size(width: 1, height: 1), pixel = vImage.Size(width: 2, height: 2)

    let steps = Buffer<vImage.PlanarF>(pixelValues: [0, 0.2, 0.4, 0.6, 0.8, 1], size: six), result = Buffer<vImage.PlanarF>(size: six)
    steps.clip(to: 0.25 ... 0.75, destination: result)
    expect(result.array == [0.25, 0.25, 0.4, 0.6, 0.75, 0.75], "clip")
    steps.colorThreshold(0.5, destination: result)
    expect(result.array == [0, 0, 0, 1, 1, 1], "colorThreshold")
    let ten = Buffer<vImage.PlanarF>(pixelValues: [10, 10, 10, 10, 10, 10], size: six)
    steps.linearInterpolate(bufferB: ten, interpolationConstant: 0.25, destination: result)
    expect(near(result.array, [2.5, 2.65, 2.8, 2.95, 3.1, 3.25]), "linearInterpolate")
    let rows = Buffer<vImage.InterleavedFx2>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: pixel)
    rows.clip(to: 2 ... 7, destination: rows)
    rows.colorThreshold(4.5, destination: rows)
    expect(rows.array == [0, 0, 0, 0, 1, 1, 1, 1], "clip and colorThreshold with two channels and rows")

    // One factor
    let bytes = Buffer<vImage.Planar8>(pixelValues: [10, 20, 30, 40, 50, 60, 70, 80], size: vImage.Size(width: 4, height: 2))
    bytes.multiply(by: 2, divisor: 1, preBias: 0, postBias: 5, destination: bytes)
    expect(bytes.array.enumerated().allSatisfy { abs(Int($1) - (($0 + 1) * 20 + 5)) <= 1 }, "multiply Planar8")
    bytes.multiply(by: 1, divisor: 5, preBias: -5, postBias: 0, destination: bytes)
    expect(bytes.array.enumerated().allSatisfy { abs(Int($1) - ($0 + 1) * 4) <= 1 }, "multiply Planar8 with a divisor")
    steps.multiply(by: 2, preBias: 1, postBias: 0.5, destination: result)
    expect(near(result.array, [2.5, 2.9, 3.3, 3.7, 4.1, 4.5]), "multiply PlanarF")

    // Four channels to one, and to four. The matrix is not symmetric: a transposed one gives other values.
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: vImage.Size(width: 2, height: 1)), gray = Buffer<vImage.Planar8>(size: color.size)
    func close(_ a: [UInt8], _ b: [Int]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - $1) <= 1 } }
    color.multiply(by: (8, 4, 2, 1), divisor: 1, preBias: (0, 0, 1, 0), postBias: 3, destination: gray)
    expect(close(gray.array, [31, 91]), "multiply 8x4 to Planar8")
    color.multiply(by: (80, 40, 20, 10), divisor: 10, preBias: (0, 0, 0, 0), postBias: 0, destination: gray)
    expect(close(gray.array, [26, 86]), "multiply 8x4 to Planar8 with a divisor")
    let matrix = [2, 0, 0, 1, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 2], moved = Buffer<vImage.Interleaved8x4>(size: color.size)
    color.multiply(by: matrix, divisor: 1, preBias: (0, 0, 0, 0), postBias: (10, 0, 0, 0), destination: moved)
    expect(close(moved.array, [12, 4, 6, 9, 20, 12, 14, 21]), "multiply 8x4 by a matrix")
    color.multiply(by: matrix.map { $0 * 80 }, divisor: 8, preBias: (0, 0, 0, 0), postBias: (0, 0, 0, 0), destination: moved)
    expect(close(moved.array, [20, 40, 60, 90, 100, 120, 140, 210]), "multiply 8x4 by a matrix with a divisor")
    let colorF = Buffer<vImage.InterleavedFx4>(pixelValues: [1, 2, 3, 4], size: one), grayF = Buffer<vImage.PlanarF>(size: one), movedF = Buffer<vImage.InterleavedFx4>(size: one)
    colorF.multiply(by: (8, 4, 2, 1), preBias: (0, 0, 1, 0), postBias: 3, destination: grayF)
    expect(near(grayF.array, [31]), "multiply Fx4 to PlanarF")
    colorF.multiply(by: matrix.map { Float($0) }, preBias: (0, 0, 0, 0), postBias: (10, 0, 0, 0), destination: movedF)
    expect(near(movedF.array, [12, 4, 6, 9]), "multiply Fx4 by a matrix")
    let simdMatrix = simd_float4x4(columns: (SIMD4<Float>(2, 0, 0, 0), SIMD4<Float>(0, 2, 0, 0), SIMD4<Float>(0, 0, 2, 0), SIMD4<Float>(1, 0, 0, 2)))
    colorF.multiply(by: simdMatrix, preBias: (0, 0, 0, 0), postBias: (10, 0, 0, 0), destination: movedF)
    expect(near(movedF.array, [12, 4, 6, 9]), "multiply Fx4 by a simd matrix")

    // Planes: three to four; macOS's values (guest probe G-XM84)
    let powers = Buffer<vImage.PlanarFx3>(planarBuffers: [1, 100, 10000].map { Buffer<vImage.PlanarF>(pixelValues: [$0], size: one) })
    let powersResult = Buffer<vImage.PlanarFx4>(size: one), small = Buffer<vImage.Planar8x4>(size: one)
    powers.multiply(by: (1 ... 12).map { Float($0) }, preBias: [1, 0, 0], postBias: [0.25, 0.5, 0.75, 0.875], destination: powersResult)
    expect(powersResult.withUnsafePixelBuffers { $0.flatMap(\.array) } == [90502.25, 100604.5, 110706.75, 120808.875], "multiply PlanarFx3 by 1 ... 12")
    Buffer<vImage.Planar8x3>(planarBuffers: [1, 2, 4].map { Buffer<vImage.Planar8>(pixelValues: [$0], size: one) })
        .multiply(by: Array(1 ... 12), divisor: 2, preBias: [1, 0, 0], postBias: [2, 4, 6, 8], destination: small)
    expect(small.withUnsafePixelBuffers { $0.flatMap(\.array) } == [25, 30, 35, 40], "multiply Planar8x3 by 1 ... 12")

    // With 1 of the first source plane in the last destination plane. These three fail on macOS, for a reason not found.
    let wide = [2, 0, 0, 1, 0, 2, 0, 0, 0, 0, 2, 0]
    let planes = Buffer<vImage.Planar8x3>(interleavedBuffer: Buffer<vImage.Interleaved8x3>(pixelValues: [1, 2, 3], size: one)), four = Buffer<vImage.Planar8x4>(size: one)
    planes.multiply(by: wide, divisor: 1, preBias: [0, 0, 0], postBias: [10, 0, 0, 5], destination: four)
    expect(close(four.withUnsafePixelBuffers { $0.flatMap(\.array) }, [12, 4, 6, 6]), "multiply Planar8x3 to Planar8x4")
    planes.multiply(by: wide.map { $0 * 80 }, divisor: 8, preBias: [0, 0, 0], postBias: [0, 0, 0, 0], destination: four)
    expect(close(four.withUnsafePixelBuffers { $0.flatMap(\.array) }, [20, 40, 60, 10]), "multiply Planar8x3 to Planar8x4 with a divisor")
    let planesF = Buffer<vImage.PlanarFx3>(interleavedBuffer: Buffer<vImage.InterleavedFx3>(pixelValues: [1, 2, 3], size: one)), fourF = Buffer<vImage.PlanarFx4>(size: one)
    planesF.multiply(by: wide.map { Float($0) }, preBias: [1, 0, 0], postBias: [10, 0, 0, 5], destination: fourF)
    expect(near(fourF.withUnsafePixelBuffers { $0.flatMap(\.array) }, [14, 4, 6, 7]), "multiply PlanarFx3 to PlanarFx4")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
