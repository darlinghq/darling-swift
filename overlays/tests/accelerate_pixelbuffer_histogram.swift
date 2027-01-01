// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: histograms.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    func close(_ a: [UInt8], _ b: [Int]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - $1) <= 1 } }
    let two = vImage.Size(width: 2, height: 1), three = vImage.Size(width: 3, height: 1), four = vImage.Size(width: 4, height: 1)
    func bins(_ count: Int, _ filled: [Int: vImagePixelCount]) -> [vImagePixelCount] { (0 ..< count).map { filled[$0] ?? 0 } }
    func like(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 0.02 } }
    func planar(_ values: [UInt8]) -> Buffer<vImage.Planar8> { Buffer<vImage.Planar8>(pixelValues: values, size: vImage.Size(width: values.count, height: 1)) }
    func planarF(_ values: [Float]) -> Buffer<vImage.PlanarF> { Buffer<vImage.PlanarF>(pixelValues: values, size: vImage.Size(width: values.count, height: 1)) }

    // Calculation
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: [0, 1, 2, 3, 0, 1, 5, 255], size: two).histogram()
    expect(color.0 == bins(256, [0: 2]) && color.1 == bins(256, [1: 2]) && color.2 == bins(256, [2: 1, 5: 1]) && color.3 == bins(256, [3: 1, 255: 1]), "histogram 8x4")
    let planes3 = Buffer<vImage.Planar8x3>(planarBuffers: [planar([0, 0]), planar([1, 2]), planar([255, 9])]).histogram()
    expect(planes3.0 == bins(256, [0: 2]) && planes3.1 == bins(256, [1: 1, 2: 1]) && planes3.2 == bins(256, [9: 1, 255: 1]), "histogram Planar8x3")
    let planes4 = Buffer<vImage.Planar8x4>(planarBuffers: [planar([0, 0]), planar([1, 2]), planar([255, 9]), planar([7, 7])]).histogram()
    expect(planes4.0 == planes3.0 && planes4.1 == planes3.1 && planes4.2 == planes3.2 && planes4.3 == bins(256, [7: 2]), "histogram Planar8x4")
    let colorF = Buffer<vImage.InterleavedFx4>(pixelValues: [0, 0.3, 0.6, 0.9, 0.1, 0.9, 0.6, 0.3], size: two).histogram(binCount: 4)
    expect(colorF.binCount == 4 && colorF.1 == [2, 0, 0, 0] && colorF.2 == [0, 1, 0, 1] && colorF.3 == [0, 0, 2, 0] && colorF.4 == [0, 1, 0, 1], "histogram Fx4")
    let values: [[Float]] = [[0, 0.1], [0.3, 0.9], [0.6, 0.6], [0.9, 0.8]]
    let planesF3 = Buffer<vImage.PlanarFx3>(planarBuffers: values[..<3].map { planarF($0) }).histogram(binCount: 4)
    expect(planesF3.binCount == 4 && planesF3.1 == colorF.1 && planesF3.2 == colorF.2 && planesF3.3 == colorF.3, "histogram PlanarFx3")
    let planesF4 = Buffer<vImage.PlanarFx4>(planarBuffers: values.map { planarF($0) }).histogram(binCount: 4)
    expect(planesF4.binCount == 4 && planesF4.1 == colorF.1 && planesF4.2 == colorF.2 && planesF4.3 == colorF.3 && planesF4.4 == [0, 0, 0, 2], "histogram PlanarFx4")

    // Specification: an image of one color gets the one of the reference
    let reference: [UInt8] = [200, 150, 100, 50], referenceF: [Float] = [0.8, 0.6, 0.4, 0.2]
    let source: [UInt8] = [10, 20, 30, 40], sourceF: [Float] = [0.1, 0.2, 0.3, 0.4], one = vImage.Size(width: 1, height: 1)
    let image = Buffer<vImage.Interleaved8x4>(pixelValues: source, size: one), imageF = Buffer<vImage.InterleavedFx4>(pixelValues: sourceF, size: one)
    image.specifyHistogram(Buffer<vImage.Interleaved8x4>(pixelValues: reference, size: one).histogram(), destination: image)
    expect(image.array == reference, "specifyHistogram 8x4")
    imageF.specifyHistogram(Buffer<vImage.InterleavedFx4>(pixelValues: referenceF, size: one).histogram(binCount: 256), destination: imageF)
    expect(like(imageF.array, referenceF), "specifyHistogram Fx4")
    let p3 = Buffer<vImage.Planar8x3>(planarBuffers: source[..<3].map { planar([$0]) }), p4 = Buffer<vImage.Planar8x4>(planarBuffers: source.map { planar([$0]) })
    p3.specifyHistogram(Buffer<vImage.Planar8x3>(planarBuffers: reference[..<3].map { planar([$0]) }).histogram(), destination: p3)
    p4.specifyHistogram(Buffer<vImage.Planar8x4>(planarBuffers: reference.map { planar([$0]) }).histogram(), destination: p4)
    expect(p3.withUnsafePixelBuffers { $0.flatMap(\.array) } == Array(reference[..<3]) && p4.withUnsafePixelBuffers { $0.flatMap(\.array) } == reference, "specifyHistogram Planar8")
    let f3 = Buffer<vImage.PlanarFx3>(planarBuffers: sourceF[..<3].map { planarF([$0]) }), f4 = Buffer<vImage.PlanarFx4>(planarBuffers: sourceF.map { planarF([$0]) })
    f3.specifyHistogram(Buffer<vImage.PlanarFx3>(planarBuffers: referenceF[..<3].map { planarF([$0]) }).histogram(binCount: 256), destination: f3)
    f4.specifyHistogram(Buffer<vImage.PlanarFx4>(planarBuffers: referenceF.map { planarF([$0]) }).histogram(binCount: 256), destination: f4)
    expect(like(f3.withUnsafePixelBuffers { $0.flatMap(\.array) }, Array(referenceF[..<3])) && like(f4.withUnsafePixelBuffers { $0.flatMap(\.array) }, referenceF), "specifyHistogram PlanarF")

    // Contrast stretching: the lowest value becomes 0, the highest one the largest
    let gray = planar([50, 100, 150]), grayF = planarF([0.25, 0.5, 0.75]), byteResult = Buffer<vImage.Planar8>(size: three), floatResult = Buffer<vImage.PlanarF>(size: three)
    gray.contrastStretch(destination: byteResult)
    expect(close(byteResult.array, [0, 127, 255]), "contrastStretch Planar8")
    grayF.contrastStretch(binCount: 256, destination: floatResult)
    expect(like(floatResult.array, [0, 0.5, 1]), "contrastStretch PlanarF")
    let pair = Buffer<vImage.Interleaved8x4>(pixelValues: [10, 50, 0, 200, 20, 60, 255, 100], size: two)
    pair.contrastStretch(destination: pair)
    expect(close(pair.array, [0, 0, 0, 255, 255, 255, 255, 0]), "contrastStretch 8x4")
    let pairF = Buffer<vImage.InterleavedFx4>(pixelValues: [0.1, 0.2, 0, 0.9, 0.5, 0.6, 1, 0.1], size: two)
    pairF.contrastStretch(binCount: 256, destination: pairF)
    expect(like(pairF.array, [0, 0, 0, 1, 1, 1, 1, 0]), "contrastStretch Fx4")
    let grays = Buffer<vImage.Planar8x2>(planarBuffers: [gray, planar([4, 2, 3])]), graysF = Buffer<vImage.PlanarFx2>(planarBuffers: [grayF, planarF([0.4, 0.2, 0.3])])
    grays.contrastStretch(destination: grays)
    graysF.contrastStretch(binCount: 256, destination: graysF)
    expect(close(grays.withUnsafePixelBuffers { $0.flatMap(\.array) }, [0, 127, 255, 255, 0, 127]), "contrastStretch Planar8x2")
    expect(like(graysF.withUnsafePixelBuffers { $0.flatMap(\.array) }, [0, 0.5, 1, 1, 0, 0.5]), "contrastStretch PlanarFx2")

    // Equalization: the order stays, and the highest value becomes the largest
    func equalized(_ a: [Float], _ largest: Float) -> Bool { a.count == 4 && a[0] < a[1] && a[1] < a[2] && a[2] < a[3] && abs(a[3] - largest) <= largest * 0.02 }
    let dark = planar([1, 2, 3, 4]), darkF = planarF([0.1, 0.12, 0.14, 0.16]), darkResult = Buffer<vImage.Planar8>(size: four), darkResultF = Buffer<vImage.PlanarF>(size: four)
    dark.equalizeHistogram(destination: darkResult)
    darkF.equalizeHistogram(binCount: 256, destination: darkResultF)
    expect(equalized(darkResult.array.map { Float($0) }, 255) && equalized(darkResultF.array, 1), "equalizeHistogram of one plane")
    let darkColor = Buffer<vImage.Interleaved8x4>(pixelValues: (1 ... 16).map { UInt8($0) }, size: four), darkColorF = Buffer<vImage.InterleavedFx4>(pixelValues: (1 ... 16).map { Float($0) / 40 }, size: four)
    darkColor.equalizeHistogram(destination: darkColor)
    darkColorF.equalizeHistogram(binCount: 256, destination: darkColorF)
    expect((0 ..< 4).allSatisfy { c in equalized((0 ..< 4).map { Float(darkColor.array[$0 * 4 + c]) }, 255) && equalized((0 ..< 4).map { darkColorF.array[$0 * 4 + c] }, 1) }, "equalizeHistogram of four channels")
    let darks = Buffer<vImage.Planar8x2>(planarBuffers: [dark, planar([5, 6, 7, 8])]), darksF = Buffer<vImage.PlanarFx2>(planarBuffers: [darkF, planarF([0.2, 0.3, 0.4, 0.5])])
    darks.equalizeHistogram(destination: darks)
    darksF.equalizeHistogram(binCount: 256, destination: darksF)
    expect(darks.withUnsafePixelBuffers { $0.allSatisfy { equalized($0.array.map { Float($0) }, 255) } } && darksF.withUnsafePixelBuffers { $0.allSatisfy { equalized($0.array, 1) } }, "equalizeHistogram of planes")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
