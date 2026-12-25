// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: formats, storage, regions and planes. Most values are the examples of Apple's documentation.

import Accelerate
import CoreGraphics

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer

    // Sizes
    expect(vImage.Size(exactly: CGSize(width: 2.5, height: 1)) == nil, "Size(exactly:) needs whole numbers")
    expect(vImage.Size(exactWidth: 0, height: 3) == nil, "Size(exactWidth:) needs a width above 0")
    expect(vImage.Size(exactWidth: UInt64.max, height: 3) == nil, "Size(exactWidth:) needs values that fit an Int")
    expect(vImage.Size(exactWidth: Double.nan, height: 3) == nil, "Size(exactWidth:) rejects NaN")
    expect(vImage.Size(exactly: CGSize(width: 4, height: 3)) == vImage.Size(width: 4, height: 3), "Size(exactly:)")

    // Formats
    let x = Buffer<vImage.InterleavedFx2>(size: vImage.Size(width: 1, height: 1))
    let y = Buffer<vImage.Interleaved8x4>(size: vImage.Size(width: 1, height: 1))
    expect(x.byteCountPerPixel == 8 && y.byteCountPerPixel == 4, "byteCountPerPixel")
    expect(x.channelCount == 2 && y.channelCount == 4, "channelCount")
    func matches<F: StaticPixelFormat>(_: F.Type) -> Bool {
        F.bitCountPerPixel == MemoryLayout<F.ComponentType>.size * 8 * F.channelCount
    }
    expect(matches(vImage.Planar8.self) && matches(vImage.Planar16U.self) && matches(vImage.Planar16F.self) && matches(vImage.PlanarF.self)
        && matches(vImage.Interleaved8x2.self) && matches(vImage.Interleaved8x3.self) && matches(vImage.Interleaved8x4.self)
        && matches(vImage.Interleaved16Ux2.self) && matches(vImage.Interleaved16Ux4.self) && matches(vImage.Interleaved16Fx2.self)
        && matches(vImage.Interleaved16Fx4.self) && matches(vImage.InterleavedFx2.self) && matches(vImage.InterleavedFx3.self)
        && matches(vImage.InterleavedFx4.self), "bitCountPerPixel is the size of the components")

    // Values, padding
    let values: [Float] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
    let wide = Buffer(pixelValues: values, size: vImage.Size(width: 5, height: 1), pixelFormat: vImage.InterleavedFx2.self)
    expect(wide.array == values, "array of an InterleavedFx2 buffer")
    expect(wide.rowStride >= 5 && wide.rowStride == wide.withUnsafeVImageBuffer { $0.rowBytes / 8 }, "rowStride")
    expect(wide.count == wide.rowStride * 2 && wide.withUnsafeBufferPointer { $0.count } == wide.count, "count has the padding")

    let grid: [UInt8] = [10, 11, 12, 13, 14, 20, 21, 22, 23, 24, 30, 31, 32, 33, 34, 40, 41, 42, 43, 44, 50, 51, 52, 53, 54]
    let square = Buffer<vImage.Planar8>(pixelValues: grid, size: vImage.Size(width: 5, height: 5))
    expect(square.array == grid, "array of a Planar8 buffer")
    expect(square.withUnsafeBufferPointer { $0[square.rowStride] } == 20, "the second row starts at rowStride")

    // Memory of the caller
    let data = UnsafeMutableBufferPointer<Float>.allocate(capacity: 12)
    _ = data.initialize(from: (0 ..< 12).map(Float.init))
    let shared = Buffer(data: data.baseAddress!, width: 5, height: 2, byteCountPerRow: nil, pixelFormat: vImage.PlanarF.self)
    expect(shared.array == (0 ..< 10).map(Float.init) && shared.rowStride == 5, "data without padding")
    let padded = Buffer(data: data.baseAddress!, width: 5, height: 2, byteCountPerRow: 24, pixelFormat: vImage.PlanarF.self)
    expect(padded.array == [0, 1, 2, 3, 4, 6, 7, 8, 9, 10] && padded.count == 12, "data with padding")
    padded.withUnsafeMutableBufferPointer { $0[6] = 99 }
    expect(data[6] == 99, "the memory is shared")
    data.deallocate()

    // Regions
    let small = Buffer<vImage.Planar8>(size: vImage.Size(width: 3, height: 3))
    square.crop(at: CGPoint(x: 1, y: 1), destination: small)
    let center: [UInt8] = [21, 22, 23, 31, 32, 33, 41, 42, 43]
    expect(small.array == center, "crop(at:destination:)")
    expect(square.cropped(to: CGRect(x: 1, y: 1, width: 3, height: 3)).array == center, "cropped(to:)")
    square.withUnsafeRegionOfInterest(CGRect(x: 3, y: 4, width: 2, height: 1)) { region in
        expect(region.array == [53, 54], "the region at the bottom right corner")
        region.withUnsafeMutableBufferPointer { $0[1] = 0 }
    }
    expect(square.array[24] == 0 && square.array[23] == 53, "a region shares the pixels")
    square.crop(at: CGPoint(x: 2.6, y: 0.2), destination: small)
    let shifted: [UInt8] = [12, 13, 14, 22, 23, 24, 32, 33, 34]
    expect(small.array == shifted, "crop(at:destination:) between pixels")
    square.crop(at: CGPoint(x: 4, y: 4), destination: small)
    expect(small.array == shifted, "crop(at:destination:) with too few pixels changes nothing")
    let row = Buffer<vImage.Planar8>(pixelValues: [10, 20, 30], size: vImage.Size(width: 3, height: 1))
    expect(row.withUnsafeRegionOfInterest(CGRect(x: 2, y: 0, width: 5, height: 1)) { $0.array } == [30], "a region beyond the buffer is cut")
    expect(row.withUnsafeRegionOfInterest(CGRect(x: 0.5, y: 0, width: 1.5, height: 1)) { $0.array } == [10, 20], "a region of partial pixels")
    let rgb = Buffer<vImage.Interleaved8x3>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], size: vImage.Size(width: 2, height: 2))
    expect(rgb.cropped(to: CGRect(x: 1, y: 0, width: 1, height: 2)).array == [4, 5, 6, 10, 11, 12], "a region of 3 channels")

    // Planes
    let planes = [UInt8](1 ... 4).map { Buffer<vImage.Planar8>(pixelValues: [$0, $0 + 10], size: vImage.Size(width: 2, height: 1)) }
    let multi = Buffer<vImage.Planar8x4>(planarBuffers: planes)
    planes[0].withUnsafeMutableBufferPointer { $0[0] = 77 }
    expect(multi.withUnsafePixelBuffers { $0.map(\.array) } == [[1, 11], [2, 12], [3, 13], [4, 14]], "planes are copied")
    multi.withUnsafePixelBuffer(at: 2) { $0.withUnsafeMutableBufferPointer { $0[1] = 55 } }
    expect(multi.withUnsafeVImageBuffers { $0.count == 4 && $0[2].data.load(fromByteOffset: 1, as: UInt8.self) == 55 }, "planes are shared")
    expect(multi.width == 2 && multi.height == 1, "size of a multiple-plane buffer")

    // Our choice: the pixels live as long as any buffer that uses them, a region included. On macOS a region does not count.
    var kept: Buffer<vImage.Planar8>? = Buffer(pixelValues: grid, size: vImage.Size(width: 5, height: 5))
    let part = kept!.withUnsafeRegionOfInterest(CGRect(x: 0, y: 1, width: 2, height: 1)) { $0 }
    kept = nil
    expect(part.array == [20, 21], "a region keeps the memory alive")

    // Options
    let element = vImage.StructuringElement<UInt8>(values: [0, 0, 0], width: 3, height: 1)
    let erode = vImage.MorphologyOperation.erode(structuringElement: element)
    expect(erode.width == 3 && erode.height == 1 && erode.structuringElement?.values == [0, 0, 0], "erode")
    let maximize = vImage.MorphologyOperation<UInt8>.maximize(kernelSize: vImage.Size(width: 5, height: 7))
    expect(maximize.width == 5 && maximize.height == 7 && maximize.structuringElement == nil, "maximize")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
