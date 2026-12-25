// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: convolution.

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
    let line = vImage.Size(width: 5, height: 1), area = vImage.Size(width: 5, height: 3)
    let impulse = Buffer<vImage.PlanarF>(pixelValues: [0, 0, 1, 0, 0], size: line), result = Buffer<vImage.PlanarF>(size: line)
    let row = vImage.ConvolutionKernel2D<Float>(values: [1, 2, 3], width: 3, height: 1), row16 = vImage.ConvolutionKernel2D<Int16>(values: [1, 2, 3], width: 3, height: 1)

    impulse.convolve(with: row, bias: 0.5, edgeMode: .extend, destination: result)
    expect(near(result.array, [0.5, 3.5, 2.5, 1.5, 0.5]), "convolve PlanarF")
    impulse.convolve(with: row, edgeMode: .fill(backgroundColor: 1), destination: result)
    expect(near(result.array, [1, 3, 2, 1, 3]), "convolve PlanarF with a background color")
    let bytes = Buffer<vImage.Planar8>(pixelValues: [0, 0, 10, 0, 0], size: line), byteResult = Buffer<vImage.Planar8>(size: line)
    bytes.convolve(with: row16, divisor: 2, bias: 4, edgeMode: .extend, destination: byteResult)
    expect(close(byteResult.array, [2, 17, 12, 7, 2]), "convolve Planar8")
    bytes.convolve(with: row16, divisor: nil, edgeMode: .copyInPlace, destination: byteResult)
    expect(byteResult.array == [0, 5, 3, 2, 0], "convolve Planar8 divided by the sum of the kernel")
    let ones = vImage.ConvolutionKernel2D<Int16>(values: [1, 1, 1], width: 3, height: 1), single = vImage.ConvolutionKernel2D<Int16>(values: [1], width: 1, height: 1)
    let edge = Buffer<vImage.Planar8>(pixelValues: [12, 0, 0, 0, 3], size: line), edgeResult = Buffer<vImage.Planar8>(size: line)
    edge.convolve(with: single, divisor: 2, edgeMode: .extend, destination: edgeResult)
    expect(edgeResult.array == [6, 0, 0, 0, 2], "convolve Planar8 without a bias rounds")
    edge.convolve(with: single, divisor: 2, bias: 0, edgeMode: .extend, destination: edgeResult)
    expect(edgeResult.array == [6, 0, 0, 0, 1], "convolve Planar8 with a bias of 0 does not round")
    edge.convolve(with: ones, divisor: 3, edgeMode: .truncateKernel, destination: edgeResult)
    expect(close(edgeResult.array, [6, 4, 0, 1, 2]), "convolve Planar8 with a truncated kernel")
    edge.convolve(with: ones, divisor: 1, edgeMode: .fill(backgroundColor: 7), destination: edgeResult)
    expect(edgeResult.array == [19, 12, 0, 3, 10], "convolve Planar8 with a background color")

    // Four channels: the impulse is 1, 2, 3 and 4 times as high
    let color = Buffer<vImage.Interleaved8x4>(size: line), colorResult = Buffer<vImage.Interleaved8x4>(size: line)
    let colorF = Buffer<vImage.InterleavedFx4>(size: line), colorResultF = Buffer<vImage.InterleavedFx4>(size: line)
    let channels: [Float] = [0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0], expected = [0, 0, 0, 0, 3, 6, 9, 12, 2, 4, 6, 8, 1, 2, 3, 4, 0, 0, 0, 0]
    Buffer<vImage.InterleavedFx4>(pixelValues: channels, size: line).copy(to: colorF)
    Buffer<vImage.Interleaved8x4>(pixelValues: channels.map { UInt8($0) }, size: line).copy(to: color)
    color.convolve(with: row16, divisor: 1, edgeMode: .extend, destination: colorResult)
    expect(close(colorResult.array, expected), "convolve 8x4")
    color.convolve(with: row, edgeMode: .extend, destination: colorResult)
    expect(close(colorResult.array, expected), "convolve 8x4 with a floating-point kernel")
    func kernel(_ values: [Int16]) -> vImage.ConvolutionKernel2D<Int16> { vImage.ConvolutionKernel2D(values: values, width: 3, height: 1) }
    // Fails on macOS, whose overlay divides the last channel by 1 here (guest probe G-XM84)
    color.convolve(with: (kernel([0, 1, 0]), kernel([1, 0, 0]), kernel([0, 0, 2]), kernel([0, 4, 0])), divisors: (1, 1, 1, 2), biases: (0, 0, 0, 2),
                   edgeMode: .extend, destination: colorResult)
    expect(close(colorResult.array, [0, 0, 0, 1, 0, 0, 6, 1, 1, 0, 0, 9, 0, 2, 0, 1, 0, 0, 0, 1]), "convolve 8x4 with a kernel for each channel")
    let pixel = Buffer<vImage.Interleaved8x4>(pixelValues: [30, 60, 90, 120], size: vImage.Size(width: 1, height: 1)), pixelResult = Buffer<vImage.Interleaved8x4>(size: pixel.size)
    pixel.convolve(with: (ones, kernel([0, 2, 0]), ones, kernel([1, 2, 1])), divisors: nil, edgeMode: .extend, destination: pixelResult)
    expect(pixelResult.array == [30, 60, 90, 120], "convolve 8x4 divided by the sums of the kernels")
    pixel.convolve(with: ones, divisor: 3, edgeMode: .fill(backgroundColor: (0, 60, 0, 30)), destination: pixelResult)
    expect(pixelResult.array == [10, 60, 30, 60], "convolve 8x4 with a background color")
    colorF.convolve(with: row, edgeMode: .fill(backgroundColor: (0, 0, 0, 1)), destination: colorResultF)
    expect(near(colorResultF.array, [0, 0, 0, 1] + expected[4 ..< 19].map { Float($0) } + [3]), "convolve Fx4 with a background color")

    // Planes
    let planes = Buffer<vImage.PlanarFx3>(planarBuffers: [impulse, result, impulse]), planesResult = Buffer<vImage.PlanarFx3>(size: line)
    planes.convolve(with: vImage.ConvolutionKernel2D(values: [2], width: 1, height: 1), bias: 1, edgeMode: .extend, destination: planesResult)
    expect(near(planesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, [1, 1, 3, 1, 1, 3, 7, 5, 3, 7, 1, 1, 3, 1, 1]), "convolve PlanarFx3")
    let bytePlanes = Buffer<vImage.Planar8x3>(planarBuffers: [bytes, byteResult, bytes]), bytePlanesResult = Buffer<vImage.Planar8x3>(size: line)
    bytePlanes.convolve(with: vImage.ConvolutionKernel2D(values: [2], width: 1, height: 1), divisor: 1, edgeMode: .extend, destination: bytePlanesResult)
    expect(close(bytePlanesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, [0, 0, 20, 0, 0, 0, 10, 6, 4, 0, 0, 0, 20, 0, 0]), "convolve Planar8x3")

#if !arch(x86_64)
    let half = Buffer<vImage.Planar16F>(pixelValues: [0, 0, 1, 0, 0] as [Float16], size: line), halfResult = Buffer<vImage.Planar16F>(size: line)
    for useFloat16Accumulator in [false, true] {
        half.convolve(with: row, bias: 0.5, edgeMode: .extend, useFloat16Accumulator: useFloat16Accumulator, destination: halfResult)
        expect(near(halfResult.array.map { Float($0) }, [0.5, 3.5, 2.5, 1.5, 0.5]), "convolve Planar16F")
    }
    half.convolve(with: row, edgeMode: .fill(backgroundColor: Float16(1).bitPattern), destination: halfResult)
    expect(near(halfResult.array.map { Float($0) }, [1, 3, 2, 1, 3]), "convolve Planar16F with a background color")
    let halfColor = Buffer<vImage.Interleaved16Fx4>(pixelValues: channels.map { Float16($0) }, size: line), halfColorResult = Buffer<vImage.Interleaved16Fx4>(size: line)
    halfColor.convolve(with: row, edgeMode: .extend, destination: halfColorResult)
    expect(near(halfColorResult.array.map { Float($0) }, expected.map { Float($0) }), "convolve 16Fx4")
#endif

    // Box and tent filters of 3 x 3 pixels; 2 stands for 3
    let dot = Buffer<vImage.Planar8>(pixelValues: [0, 0, 0, 0, 0, 0, 0, 180, 0, 0, 0, 0, 0, 0, 0], size: area), dotResult = Buffer<vImage.Planar8>(size: area)
    for side in [2, 3] {
        dot.boxConvolve(kernelSize: vImage.Size(width: side, height: side), edgeMode: .extend, destination: dotResult)
        expect(close(dotResult.array, [0, 20, 20, 20, 0, 0, 20, 20, 20, 0, 0, 20, 20, 20, 0]), "boxConvolve Planar8")
        dot.tentConvolve(kernelSize: vImage.Size(width: side, height: side), edgeMode: .extend, destination: dotResult)
        expect(close(dotResult.array, [0, 11, 22, 11, 0, 0, 22, 45, 22, 0, 0, 11, 22, 11, 0]), "tentConvolve Planar8")
    }
    let dotPlanes = Buffer<vImage.Planar8x2>(planarBuffers: [dot, dot]), dotPlanesResult = Buffer<vImage.Planar8x2>(size: area)
    dotPlanes.boxConvolve(kernelSize: vImage.Size(width: 3, height: 1), edgeMode: .extend, destination: dotPlanesResult)
    let boxed = [0, 0, 0, 0, 0, 0, 60, 60, 60, 0, 0, 0, 0, 0, 0], tented = [0, 0, 0, 0, 0, 0, 45, 90, 45, 0, 0, 0, 0, 0, 0]
    expect(close(dotPlanesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, boxed + boxed), "boxConvolve Planar8x2")
    dotPlanes.tentConvolve(kernelSize: vImage.Size(width: 3, height: 1), edgeMode: .extend, destination: dotPlanesResult)
    expect(close(dotPlanesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, tented + tented), "tentConvolve Planar8x2")
    dot.boxConvolve(kernelSize: vImage.Size(width: 3, height: 1), edgeMode: .fill(backgroundColor: 90), destination: dotResult)
    expect(close(dotResult.array, [30, 0, 0, 0, 30, 30, 60, 60, 60, 30, 30, 0, 0, 0, 30]), "boxConvolve Planar8 with a background color")
    let dots = Buffer<vImage.Interleaved8x4>(pixelValues: dot.array.flatMap { [$0, 0, $0 / 2, 9] }, size: area), three = vImage.Size(width: 3, height: 3)
    func pixels(_ values: [Int], _ halves: [Int]) -> [Int] { zip(values, halves).flatMap { [$0, 0, $1, 9] } }
    expect(close(dots.boxConvolved(kernelSize: three, edgeMode: .extend).array,
                 pixels([0, 20, 20, 20, 0, 0, 20, 20, 20, 0, 0, 20, 20, 20, 0], [0, 10, 10, 10, 0, 0, 10, 10, 10, 0, 0, 10, 10, 10, 0])), "boxConvolved 8x4")
    expect(close(dots.tentConvolved(kernelSize: three, edgeMode: .extend).array,
                 pixels([0, 11, 22, 11, 0, 0, 22, 45, 22, 0, 0, 11, 22, 11, 0], [0, 6, 11, 6, 0, 0, 11, 22, 11, 0, 0, 6, 11, 6, 0])), "tentConvolved 8x4")
}

if #available(macOS 13.0, *) {
    typealias Kernel = vImage.ConvolutionKernel
    expect(Kernel.gaussian1Dx3 == [1, 2, 1].map { $0 / 4 }, "gaussian1Dx3")
    expect(Kernel.gaussian1Dx5 == [1, 4, 6, 4, 1].map { $0 / 16 }, "gaussian1Dx5")
    expect(Kernel.gaussian1Dx7 == [1, 6, 15, 20, 15, 6, 1].map { $0 / 64 }, "gaussian1Dx7")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
