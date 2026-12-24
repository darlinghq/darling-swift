// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: multidimensional lookup tables. The first one is Apple's documented example with fewer entries.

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
    let one = vImage.Size(width: 1, height: 1), steps = (0 ..< 5).map { Float($0) / 4 }
    func gray(_ red: Float, _ green: Float, _ blue: Float) -> Float { red * 0.2126 + green * 0.7152 + blue * 0.0722 }
    let grayData = steps.flatMap { red in steps.flatMap { green in steps.map { UInt16(gray(red, green, $0) * 65535) } } }
    let grayTable = vImage.MultidimensionalLookupTable(entryCountPerSourceChannel: [5, 5, 5], destinationChannelCount: 1, data: grayData)
    expect(grayTable.sourceChannelCount == 3 && grayTable.destinationChannelCount == 1 && grayTable.entryCountPerSourceChannel == [5, 5, 5], "properties")

    let result = Buffer<vImage.PlanarF>(size: one)
    let sources = Buffer<vImage.InterleavedFx3>(pixelValues: [0.3, 0.6, 0.9], size: one).planarBuffers()
    // The C function interpolates for .none and .half too, as on macOS.
    for interpolation in [vImage.MultidimensionalLookupTable.InterpolationMethod.none, .full, .half] {
        grayTable.apply(sources: sources, destinations: [result], interpolation: interpolation)
        expect(near(result.array, [gray(0.3, 0.6, 0.9)]), "interpolation \(interpolation)")
    }

    // 4, 3 and 2 entries for the first, second and last channel. The counts are in reverse order.
    let stepsData = (0 ..< 24).map { UInt16($0 / 6 * 21845) }
    let stepsTable = vImage.MultidimensionalLookupTable(entryCountPerSourceChannel: [2, 3, 4], destinationChannelCount: 1, data: stepsData)
    stepsTable.apply(sources: sources, destinations: [result], interpolation: .full)
    expect(near(result.array, [0.3]), "different entry counts")

    // Two results: the first and the last source channel
    let ends: [UInt16] = [0, 65535], endsData = ends.flatMap { red in ends.flatMap { _ in ends.flatMap { [red, $0] } } }
    let endsTable = vImage.MultidimensionalLookupTable(entryCountPerSourceChannel: [2, 2, 2], destinationChannelCount: 2, data: endsData)
    let planes = Buffer<vImage.PlanarFx3>(planarBuffers: sources), planesResult = Buffer<vImage.PlanarFx2>(size: one)
    endsTable.apply(source: planes, destination: planesResult, interpolation: .full)
    expect(near(planesResult.withUnsafePixelBuffers { $0.flatMap(\.array) }, [0.3, 0.9]), "two destination planes")
}

if #available(macOS 14.0, *) {
    // Larger sources, as on macOS (guest probe G-XM84)
    let table = vImage.MultidimensionalLookupTable(entryCountPerSourceChannel: [2, 2, 2], destinationChannelCount: 1, data: (0 ..< 8).map { UInt16($0) * 8000 })
    let small = vImage.PixelBuffer<vImage.PlanarF>(size: vImage.Size(width: 1, height: 1))
    let sources = (0 ..< 3).map { _ in vImage.PixelBuffer<vImage.PlanarF>(pixelValues: [1, 0], size: vImage.Size(width: 2, height: 1)) }
    table.apply(sources: sources, destinations: [small], interpolation: .full)
    expect(abs(small.array[0] - 56000 / 65535) < 0.0001, "a destination smaller than the sources")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
