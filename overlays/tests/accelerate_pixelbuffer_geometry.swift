// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: reflection, scaling and affine transforms. Exact values are only expected where no resampling is needed.

import Accelerate
import CoreGraphics

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let size = vImage.Size(width: 3, height: 2)

    /// Every format with values 0, 1, 2 ... in all channels.
    func filled<F: StaticPixelFormat>(_: F.Type, _ make: (Int) -> F.ComponentType) -> Buffer<F> {
        Buffer(pixelValues: (0 ..< 6 * F.channelCount).map(make), size: size)
    }
    func pixelOrder<F: StaticPixelFormat>(_ order: [Int], _: F.Type, _ make: (Int) -> F.ComponentType) -> [F.ComponentType] {
        order.flatMap { pixel in (0 ..< F.channelCount).map { make(pixel * F.channelCount + $0) } }
    }
    let mirrored = [2, 1, 0, 5, 4, 3], flipped = [3, 4, 5, 0, 1, 2]
    func reflections<F: StaticPixelFormat>(_ format: F.Type, _ make: (Int) -> F.ComponentType, _ reflect: (Buffer<F>, vImage.ReflectionAxis, Buffer<F>) -> Void)
    where F.ComponentType: Equatable {
        let source = filled(format, make), result = Buffer<F>(size: size)
        reflect(source, .horizontal, result)
        expect(result.array == pixelOrder(mirrored, format, make), "reflect \(format) horizontally")
        reflect(source, .vertical, result)
        expect(result.array == pixelOrder(flipped, format, make), "reflect \(format) vertically")
    }
    reflections(vImage.Planar8.self, { UInt8($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.PlanarF.self, { Float($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.Interleaved8x4.self, { UInt8($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.Interleaved16Ux4.self, { UInt16($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.InterleavedFx4.self, { Float($0) }) { $0.reflect(over: $1, destination: $2) }

    // A buffer of one colour keeps it at every size, in every channel.
    let large = vImage.Size(width: 7, height: 5)
    func scales<F: StaticPixelFormat>(_ format: F.Type, _ make: (Int) -> F.ComponentType, _ scale: (Buffer<F>, Buffer<F>) -> Void)
    where F.ComponentType: Equatable {
        let source = Buffer<F>(pixelValues: (0 ..< 6 * F.channelCount).map { make(50 + $0 % F.channelCount) }, size: size), result = Buffer<F>(size: large)
        scale(source, result)
        expect(result.array == (0 ..< 35 * F.channelCount).map { make(50 + $0 % F.channelCount) }, "scale \(format)")
    }
    scales(vImage.Planar8.self, { UInt8($0) }) { $0.scale(destination: $1) }
    scales(vImage.Planar16U.self, { UInt16($0) }) { $0.scale(destination: $1) }
    scales(vImage.Interleaved8x2.self, { UInt8($0) }) { $0.scale(destination: $1) }
    let pairs = Buffer<vImage.Interleaved8x2>(pixelValues: [0, 1, 0, 0], size: vImage.Size(width: 2, height: 1)), pairsLarge = Buffer<vImage.Interleaved8x2>(size: large)
    pairs.scale(destination: pairsLarge)
    expect(pairsLarge.array.enumerated().allSatisfy { $0 % 2 == 1 || $1 == 0 }, "scale Interleaved8x2 keeps the channels apart")
    scales(vImage.Interleaved8x4.self, { UInt8($0) }) { $0.scale(destination: $1) }
    scales(vImage.Interleaved16Ux2.self, { UInt16($0) }) { $0.scale(destination: $1) }
    scales(vImage.Interleaved16Ux4.self, { UInt16($0) }) { $0.scale(destination: $1) }
    let ones = Buffer<vImage.InterleavedFx4>(pixelValues: [Float](repeating: 0.5, count: 24), size: size), onesLarge = Buffer<vImage.InterleavedFx4>(size: large)
    ones.scale(destination: onesLarge)
    expect(near(onesLarge.array, [Float](repeating: 0.5, count: 140)), "scale InterleavedFx4")
    let plane = filled(vImage.PlanarF.self) { _ in Float(0.5) }, planeLarge = Buffer<vImage.PlanarF>(size: large), planeResult = Buffer<vImage.PlanarF>(size: size)
    plane.scale(destination: planeLarge)
    expect(near(planeLarge.array, [Float](repeating: 0.5, count: 35)), "scale PlanarF")

    // The identity keeps the pixels; a move out of the picture leaves the background, or without one the edge.
    let away = CGAffineTransform(translationX: 100, y: 0)
    let gray = filled(vImage.Planar8.self) { UInt8($0 + 1) }, grayResult = Buffer<vImage.Planar8>(size: size)
    gray.transform(.identity, destination: grayResult)
    expect(grayResult.array == gray.array, "identity Planar8")
    gray.transform(away, backgroundColor: 77, destination: grayResult)
    expect(grayResult.array == [UInt8](repeating: 77, count: 6), "background Planar8")
    gray.transform(away, backgroundColor: nil, destination: grayResult)
    expect(grayResult.array == [1, 1, 1, 4, 4, 4], "extended edge Planar8")
    plane.transform(away, backgroundColor: 7, destination: planeResult)
    expect(planeResult.array == [Float](repeating: 7, count: 6), "background PlanarF")
    let color = filled(vImage.Interleaved8x4.self) { UInt8($0) }, colorResult = Buffer<vImage.Interleaved8x4>(size: size)
    color.transform(.identity, destination: colorResult)
    expect(colorResult.array == color.array, "identity 8x4")
    color.transform(away, backgroundColor: (1, 2, 3, 4), destination: colorResult)
    expect(colorResult.array == (0 ..< 24).map { UInt8($0 % 4 + 1) }, "background 8x4")
    let words = filled(vImage.Interleaved16Ux4.self) { UInt16($0) }, wordsResult = Buffer<vImage.Interleaved16Ux4>(size: size)
    words.transform(away, backgroundColor: (1, 2, 3, 4), destination: wordsResult)
    expect(wordsResult.array == (0 ..< 24).map { UInt16($0 % 4 + 1) }, "background 16Ux4")
    let floats = filled(vImage.InterleavedFx4.self) { Float($0) }, floatsResult = Buffer<vImage.InterleavedFx4>(size: size)
    floats.transform(away, backgroundColor: (1, 2, 3, 4), destination: floatsResult)
    expect(floatsResult.array == (0 ..< 24).map { Float($0 % 4 + 1) }, "background Fx4")

    #if !arch(x86_64) // which has no Float16
    reflections(vImage.Planar16F.self, { Float16($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.Interleaved16Fx2.self, { Float16($0) }) { $0.reflect(over: $1, destination: $2) }
    reflections(vImage.Interleaved16Fx4.self, { Float16($0) }) { $0.reflect(over: $1, destination: $2) }
    let half = filled(vImage.Interleaved16Fx4.self) { Float16($0) }, halfResult = Buffer<vImage.Interleaved16Fx4>(size: size)
    half.transform(away, backgroundColor: (0x3C00, 0, 0, 0xBC00), destination: halfResult)
    expect(halfResult.array == (0 ..< 24).map { [1, 0, 0, -1][$0 % 4] }, "background 16Fx4")
    let halfOnes = Buffer<vImage.Planar16F>(pixelValues: [Float16](repeating: 1, count: 6), size: size), halfLarge = Buffer<vImage.Planar16F>(size: large)
    halfOnes.scale(useFloat16Accumulator: true, destination: halfLarge)
    expect(halfLarge.array.allSatisfy { abs($0 - 1) < 0.01 }, "scale Planar16F")
    let halfResult1 = Buffer<vImage.Planar16F>(size: size), halfPairs = filled(vImage.Interleaved16Fx2.self) { Float16($0 % 2 + 1) }
    halfOnes.transform(away, backgroundColor: 0xBC00, destination: halfResult1)
    expect(halfResult1.array == [Float16](repeating: -1, count: 6), "background Planar16F")
    let halfPairsLarge = Buffer<vImage.Interleaved16Fx2>(size: large), halfPairsResult = Buffer<vImage.Interleaved16Fx2>(size: size)
    halfPairs.scale(destination: halfPairsLarge)
    expect(halfPairsLarge.array.enumerated().allSatisfy { abs($1 - Float16($0 % 2 + 1)) < 0.02 }, "scale 16Fx2")
    halfPairs.transform(away, backgroundColor: (0x3C00, 0xBC00), destination: halfPairsResult)
    expect(halfPairsResult.array == (0 ..< 12).map { [1, -1][$0 % 2] }, "background 16Fx2")
    let halfFours = filled(vImage.Interleaved16Fx4.self) { Float16($0 % 4 + 1) }, halfFoursLarge = Buffer<vImage.Interleaved16Fx4>(size: large)
    halfFours.scale(useFloat16Accumulator: false, destination: halfFoursLarge)
    expect(halfFoursLarge.array.enumerated().allSatisfy { abs($1 - Float16($0 % 4 + 1)) < 0.03 }, "scale 16Fx4")
    #endif
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
