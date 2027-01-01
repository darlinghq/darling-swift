// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: rotation.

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

    func rotations<F: StaticPixelFormat>(_ format: F.Type, _ make: @escaping (Float) -> F.ComponentType, _ rotate: (Buffer<F>, vImage.Rotation, Buffer<F>) -> Void)
    where F.ComponentType: Comparable {
        let source = filled(format) { make(Float($0)) }, upright = Buffer<F>(size: vImage.Size(width: 2, height: 3)), level = Buffer<F>(size: source.size)
        let left = [2, 5, 1, 4, 0, 3], right = [3, 0, 4, 1, 5, 2], around = [5, 4, 3, 2, 1, 0], none = [0, 1, 2, 3, 4, 5]
        for (rotation, order) in [(vImage.Rotation.clockwise90Degrees, right), (.counterClockwise270Degrees, right), (.counterClockwise90Degrees, left),
                                  (.clockwise270Degrees, left)] {
            rotate(source, rotation, upright)
            expect(upright.array == pixels(format, order).map(make), "\(format) \(rotation)")
        }
        for (rotation, order) in [(vImage.Rotation.clockwise0Degrees, none), (.counterClockwise0Degrees, none), (.clockwise180Degrees, around),
                                  (.counterClockwise180Degrees, around)] {
            rotate(source, rotation, level)
            expect(level.array == pixels(format, order).map(make), "\(format) \(rotation)")
        }
        // Resampled; in a square the pixels stay whole
        let square = Buffer<F>(size: vImage.Size(width: 3, height: 3))
        for rotation in [vImage.Rotation.angleInRadians(.pi / 2), .angleInDegrees(90)] {
            rotate(source, rotation, square)
            expect(same(square.array, pixels(format, [2, 5, nil, 1, 4, nil, 0, 3, nil]), make, 0.3, 0.3), "\(format) \(rotation)")
        }
    }
    rotations(vImage.Planar8.self, { UInt8($0) }) { $0.rotate($1, destination: $2) }
    rotations(vImage.PlanarF.self, { Float($0) }) { $0.rotate($1, destination: $2) }
    rotations(vImage.Interleaved8x4.self, { UInt8($0) }) { $0.rotate($1, destination: $2) }
    rotations(vImage.Interleaved16Ux4.self, { UInt16($0) }) { $0.rotate($1, destination: $2) }
    rotations(vImage.InterleavedFx4.self, { Float($0) }) { $0.rotate($1, destination: $2) }

    // A larger destination shows the background, or without one the edge
    let gray = filled(vImage.Planar8.self) { UInt8($0) }, wide = Buffer<vImage.Planar8>(width: 5, height: 2)
    gray.rotate(.clockwise0Degrees, backgroundColor: 9, destination: wide)
    expect(wide.array == [9, 1, 2, 3, 9, 9, 4, 5, 6, 9], "background Planar8")
    gray.rotate(.clockwise0Degrees, backgroundColor: nil, destination: wide)
    expect(wide.array == [0, 1, 2, 3, 0, 0, 4, 5, 6, 0], "quarter turn without a background color")
    gray.rotate(.angleInDegrees(0), backgroundColor: 9, destination: wide)
    expect(wide.array == [9, 1, 2, 3, 9, 9, 4, 5, 6, 9], "background Planar8 for an angle")
    gray.rotate(.angleInDegrees(0), backgroundColor: nil, destination: wide)
    expect(wide.array == [1, 1, 2, 3, 3, 4, 4, 5, 6, 6], "extended edge Planar8 for an angle")
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: [5, 6, 7, 8], size: vImage.Size(width: 1, height: 1)), three = Buffer<vImage.Interleaved8x4>(width: 3, height: 1)
    color.rotate(.clockwise180Degrees, backgroundColor: (1, 2, 3, 4), destination: three)
    expect(three.array == [1, 2, 3, 4, 5, 6, 7, 8, 1, 2, 3, 4], "background 8x4")

    #if !arch(x86_64) // which has no Float16
    for useFloat16Accumulator in [false, true] {
        rotations(vImage.Planar16F.self, { Float16($0) }) { $0.rotate($1, useFloat16Accumulator: useFloat16Accumulator, destination: $2) }
        rotations(vImage.Interleaved16Fx2.self, { Float16($0) }) { $0.rotate($1, useFloat16Accumulator: useFloat16Accumulator, destination: $2) }
        rotations(vImage.Interleaved16Fx4.self, { Float16($0) }) { $0.rotate($1, useFloat16Accumulator: useFloat16Accumulator, destination: $2) }
    }
    #endif
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
