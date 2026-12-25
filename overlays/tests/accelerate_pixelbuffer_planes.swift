// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: interleaving and deinterleaving. Values are Apple's documented examples and ranges.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let size = vImage.Size(width: 3, height: 2)
    func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-6 } }
    // Interleaving: value = 10 * channel + pixel
    func plane<F: StaticPixelFormat>(_: F.Type, _ c: Int, _ make: (Int) -> F.ComponentType) -> Buffer<F> {
        Buffer<F>(pixelValues: (0 ..< 6).map { make(10 * c + $0) }, size: size)
    }
    func mixed(_ channels: Int) -> [Int] { (0 ..< 6 * channels).map { 10 * ($0 % channels) + $0 / channels } }
    func check8<F: StaticPixelFormat>(_ f: F.Type, _ join: ([Buffer<vImage.Planar8>]) -> Buffer<F>,
                                      _ split: (Buffer<F>) -> [Buffer<vImage.Planar8>], _ name: String) where F.ComponentType == UInt8 {
        let planes = (0 ..< F.channelCount).map { plane(vImage.Planar8.self, $0) { UInt8($0) } }
        let all = join(planes)
        expect(all.array.map { Int($0) } == mixed(F.channelCount), "\(name) from planes")
        expect(split(all).map(\.array) == planes.map(\.array), "\(name) to planes")
    }
    func checkF<F: StaticPixelFormat>(_ f: F.Type, _ join: ([Buffer<vImage.PlanarF>]) -> Buffer<F>,
                                      _ split: (Buffer<F>) -> [Buffer<vImage.PlanarF>], _ name: String) where F.ComponentType == Float {
        let planes = (0 ..< F.channelCount).map { plane(vImage.PlanarF.self, $0) { Float($0) } }
        let all = join(planes)
        expect(all.array.map { Int($0) } == mixed(F.channelCount), "\(name) from planes")
        expect(split(all).map(\.array) == planes.map(\.array), "\(name) to planes")
    }
    check8(vImage.Interleaved8x2.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "8x2")
    check8(vImage.Interleaved8x3.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "8x3")
    check8(vImage.Interleaved8x4.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "8x4")
    checkF(vImage.InterleavedFx2.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "Fx2")
    checkF(vImage.InterleavedFx3.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "Fx3")
    checkF(vImage.InterleavedFx4.self, { .init(planarBuffers: $0) }, { $0.planarBuffers() }, "Fx4")
    let planes16 = (0 ..< 4).map { plane(vImage.Planar16U.self, $0) { UInt16($0) } }
    let all16 = Buffer<vImage.Interleaved16Ux4>(planarBuffers: planes16)
    expect(all16.array.map { Int($0) } == mixed(4) && all16.planarBuffers().map(\.array) == planes16.map(\.array), "16Ux4")
    #if !arch(x86_64) // which has no Float16
    let planesH = (0 ..< 4).map { plane(vImage.Planar16F.self, $0) { Float16($0) } }
    let allH = Buffer<vImage.Interleaved16Fx4>(size: size)
    allH.interleave(planarSourceBuffers: planesH)
    let backH = (0 ..< 4).map { _ in Buffer<vImage.Planar16F>(size: size) }
    allH.deinterleave(planarDestinationBuffers: backH)
    expect(allH.array.map { Int($0) } == mixed(4) && backH.map(\.array) == planesH.map(\.array), "16Fx4")
    #endif
    // Interleaving with a conversion
    let one = vImage.Size(width: 1, height: 1)
    let fractions = [17, 15, 5, 3].map { Buffer<vImage.PlanarF>(pixelValues: [1 / Float($0)], size: one) }
    let joined = Buffer<vImage.Interleaved8x4>(planarBuffers: fractions)
    expect(joined.array == [15, 17, 51, 85], "8x4 from float planes")
    let floatPlanes: [Buffer<vImage.PlanarF>] = joined.planarBuffers()
    expect(near(floatPlanes.flatMap(\.array), [1 / 17, 1 / 15, 1 / 5, 1 / 3]), "8x4 to float planes")
    let joinedF = Buffer<vImage.InterleavedFx4>(interleavedBuffer: joined)
    expect(near(joinedF.array, [1 / 17, 1 / 15, 1 / 5, 1 / 3]), "Fx4 from 8x4")
    let bytePlanes: [Buffer<vImage.Planar8>] = joinedF.planarBuffers()
    expect(bytePlanes.map(\.array) == [[15], [17], [51], [85]], "Fx4 to 8-bit planes")
    // Multiple-plane buffers
    let source4 = Buffer<vImage.Interleaved8x4>(pixelValues: (0 ..< 24).map { UInt8($0) }, size: size)
    let multi4 = Buffer<vImage.Planar8x4>(interleavedBuffer: source4), back4 = Buffer<vImage.Interleaved8x4>(size: size)
    multi4.convert(to: back4)
    expect(multi4.withUnsafePixelBuffer(at: 2) { $0.array } == [2, 6, 10, 14, 18, 22] && back4.array == source4.array, "Planar8x4")
    let source3 = Buffer<vImage.Interleaved8x3>(pixelValues: (0 ..< 18).map { UInt8($0) }, size: size)
    let multi3 = Buffer<vImage.Planar8x3>(interleavedBuffer: source3), back3 = Buffer<vImage.Interleaved8x3>(size: size)
    multi3.interleave(destination: back3)
    expect(multi3.withUnsafePixelBuffer(at: 1) { $0.array } == [1, 4, 7, 10, 13, 16] && back3.array == source3.array, "Planar8x3")
    let source4F = Buffer<vImage.InterleavedFx4>(pixelValues: (0 ..< 24).map { Float($0) }, size: size)
    let multi4F = Buffer<vImage.PlanarFx4>(interleavedBuffer: source4F), back4F = Buffer<vImage.InterleavedFx4>(size: size)
    multi4F.convert(to: back4F)
    expect(multi4F.withUnsafePixelBuffer(at: 3) { $0.array } == [3, 7, 11, 15, 19, 23] && back4F.array == source4F.array, "PlanarFx4")
    let source3F = Buffer<vImage.InterleavedFx3>(pixelValues: (0 ..< 18).map { Float($0) }, size: size)
    let multi3F = Buffer<vImage.PlanarFx3>(interleavedBuffer: source3F), back3F = Buffer<vImage.InterleavedFx3>(size: size)
    multi3F.convert(to: back3F)
    expect(multi3F.withUnsafePixelBuffer(at: 0) { $0.array } == [0, 3, 6, 9, 12, 15] && back3F.array == source3F.array, "PlanarFx3")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
