// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: morphology.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let line = vImage.Size(width: 5, height: 1), area = vImage.Size(width: 3, height: 3), three = vImage.Size(width: 3, height: 1)
    let flat = vImage.StructuringElement<UInt8>(values: [0, 10, 0], size: three), flatF = vImage.StructuringElement<Float>(values: [0, 10, 0], size: three)
    // The values without those of the element are compared; its middle value is added to the result.
    let peak: [UInt8] = [0, 0, 100, 0, 0], dilated: [UInt8] = [10, 110, 100, 110, 10], eroded: [UInt8] = [0, 0, 10, 0, 0]
    let maximum: [UInt8] = [0, 100, 100, 100, 0], minimum: [UInt8] = [0, 0, 0, 0, 0]
    func four<T>(_ values: [T]) -> [T] { values.flatMap { [$0, $0, $0, $0] } }

    let operations: [(vImage.MorphologyOperation<UInt8>, vImage.MorphologyOperation<Float>, [UInt8])] = [
        (.dilate(structuringElement: flat), .dilate(structuringElement: flatF), dilated), (.erode(structuringElement: flat), .erode(structuringElement: flatF), eroded),
        (.maximize(kernelSize: three), .maximize(kernelSize: three), maximum), (.minimize(kernelSize: three), .minimize(kernelSize: three), minimum),
    ]
    let peakF = peak.map { Float($0) }
    let bytes = Buffer<vImage.Planar8>(pixelValues: peak, size: line), byteResult = Buffer<vImage.Planar8>(size: line)
    let floats = Buffer<vImage.PlanarF>(pixelValues: peakF, size: line), floatResult = Buffer<vImage.PlanarF>(size: line)
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: four(peak), size: line), colorResult = Buffer<vImage.Interleaved8x4>(size: line)
    let colorF = Buffer<vImage.InterleavedFx4>(pixelValues: four(peakF), size: line), colorResultF = Buffer<vImage.InterleavedFx4>(size: line)
    let planes = Buffer<vImage.Planar8x2>(planarBuffers: [bytes, bytes]), planesResult = Buffer<vImage.Planar8x2>(size: line)
    let planesF = Buffer<vImage.PlanarFx2>(planarBuffers: [floats, floats]), planesResultF = Buffer<vImage.PlanarFx2>(size: line)
    for (operation, operationF, expected) in operations {
        let expectedF = expected.map { Float($0) }
        bytes.applyMorphology(operation: operation, destination: byteResult)
        expect(byteResult.array == expected, "Planar8 \(operation)")
        floats.applyMorphology(operation: operationF, destination: floatResult)
        expect(floatResult.array == expectedF, "PlanarF \(operation)")
        color.applyMorphology(operation: operation, destination: colorResult)
        expect(colorResult.array == four(expected), "8x4 \(operation)")
        colorF.applyMorphology(operation: operationF, destination: colorResultF)
        expect(colorResultF.array == four(expectedF), "Fx4 \(operation)")
        planes.applyMorphology(operation: operation, destination: planesResult)
        expect(planesResult.withUnsafePixelBuffers { $0.flatMap(\.array) } == expected + expected, "Planar8x2 \(operation)")
        planesF.applyMorphology(operation: operationF, destination: planesResultF)
        expect(planesResultF.withUnsafePixelBuffers { $0.flatMap(\.array) } == expectedF + expectedF, "PlanarFx2 \(operation)")
    }

    // A kernel that is higher than wide
    let corner = Buffer<vImage.Planar8>(pixelValues: [9, 0, 0, 0, 0, 0, 0, 0, 0], size: area), cornerResult = Buffer<vImage.Planar8>(size: area)
    corner.applyMorphology(operation: .maximize(kernelSize: vImage.Size(width: 1, height: 3)), destination: cornerResult)
    expect(cornerResult.array == [9, 0, 0, 9, 0, 0, 0, 0, 0], "maximize with a column")
    corner.applyMorphology(operation: .dilate(structuringElement: vImage.StructuringElement(values: [0, 0, 0], width: 1, height: 3)), destination: cornerResult)
    expect(cornerResult.array == [9, 0, 0, 9, 0, 0, 0, 0, 0], "dilate with a column")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
