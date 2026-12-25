// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: shearing with the default filter by whole pixels.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    /// 3 x 2 pixels; their channels are 1, 2, 3 ...
    func filled<F: StaticPixelFormat>(_: F.Type, _ make: (Int) -> F.ComponentType) -> Buffer<F> {
        Buffer(pixelValues: (1 ... 6 * F.channelCount).map(make), size: vImage.Size(width: 3, height: 2))
    }
    /// The channels of the given pixels of that image; nil stands for zeros.
    func pixels<F: StaticPixelFormat>(_: F.Type, _ order: [Int?]) -> [Float] {
        order.flatMap { pixel in (1 ... F.channelCount).map { channel in pixel.map { Float($0 * F.channelCount + channel) } ?? 0 } }
    }
    func same<T: Comparable>(_ a: [T], _ b: [Float], _ make: (Float) -> T, _ low: Float, _ high: Float) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { make($1 - low) <= $0 && $0 <= make($1 + high) }
    }

    let filter = vImageNewResamplingFilter(1, vImage_Flags(kvImageNoFlags))!
    func shears<F: StaticPixelFormat>(_ format: F.Type, _ make: @escaping (Float) -> F.ComponentType,
                                      _ shear: (Buffer<F>, vImage.ShearDirection, Float, Float, Buffer<F>) -> Void) where F.ComponentType: Comparable {
        let source = filled(format) { make(Float($0)) }, result = Buffer<F>(size: source.size)
        // The slope counts from the middle of the last row or the first column.
        let cases: [(vImage.ShearDirection, Float, Float, [Int?])] = [
            (.horizontal, 0, 0, [0, 1, 2, 3, 4, 5]), (.horizontal, 1, 0, [nil, 0, 1, nil, 3, 4]), (.horizontal, 0.5, 1, [nil, nil, 0, nil, 3, 4]),
            (.vertical, 0, 0, [0, 1, 2, 3, 4, 5]), (.vertical, 1, 0, [3, 4, 5, nil, nil, nil]), (.vertical, -0.5, 1, [0, 4, nil, 3, nil, nil]),
        ]
        for (direction, translate, slope, order) in cases {
            shear(source, direction, translate, slope, result)
            expect(same(result.array, pixels(format, order), make, 0.05, 0.05), "\(format) \(direction) \(translate) \(slope)")
        }
    }
    shears(vImage.Planar8.self, { UInt8($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.Planar16U.self, { UInt16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.PlanarF.self, { Float($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.Interleaved8x2.self, { UInt8($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.Interleaved8x4.self, { UInt8($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.Interleaved16Ux2.self, { UInt16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.Interleaved16Ux4.self, { UInt16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }
    shears(vImage.InterleavedFx4.self, { Float($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, destination: $4) }

    let gray = filled(vImage.Planar8.self) { UInt8($0) }, result = Buffer<vImage.Planar8>(size: gray.size)
    gray.shear(direction: .horizontal, translate: 1.0 as Double, slope: 0, resamplingFilter: filter, backgroundColor: 9, destination: result)
    expect(result.array == [9, 1, 2, 9, 4, 5], "background Planar8")
    gray.shear(direction: .horizontal, translate: 1.0, slope: 0, resamplingFilter: filter, backgroundColor: nil, destination: result)
    expect(result.array == [1, 1, 2, 4, 4, 5], "extended edge Planar8")
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: [5, 6, 7, 8], size: vImage.Size(width: 1, height: 1)), shifted = Buffer<vImage.Interleaved8x4>(size: color.size)
    color.shear(direction: .vertical, translate: 1.0, slope: 0, resamplingFilter: filter, backgroundColor: (1, 2, 3, 4), destination: shifted)
    expect(shifted.array == [1, 2, 3, 4], "background 8x4")

    #if !arch(x86_64) // which has no Float16
    for useFloat16Accumulator in [false, true] {
        shears(vImage.Planar16F.self, { Float16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, useFloat16Accumulator: useFloat16Accumulator, destination: $4) }
        shears(vImage.Interleaved16Fx2.self, { Float16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, useFloat16Accumulator: useFloat16Accumulator, destination: $4) }
        shears(vImage.Interleaved16Fx4.self, { Float16($0) }) { $0.shear(direction: $1, translate: $2, slope: $3, resamplingFilter: filter, useFloat16Accumulator: useFloat16Accumulator, destination: $4) }
    }
    #endif
    vImageDestroyResamplingFilter(filter)
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
