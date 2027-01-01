// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: conversions between formats. Values are Apple's documented examples and ranges.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    // Rows of 3 pixels in 2 rows: wrong widths or row lengths show up.
    let size = vImage.Size(width: 3, height: 2)

    func converted<S: StaticPixelFormat, D: StaticPixelFormat>(_: S.Type, _: D.Type, _ values: [S.ComponentType],
                                                               _ convert: (Buffer<S>, Buffer<D>) -> Void) -> [D.ComponentType] {
        let pixels = (0 ..< 6 * S.channelCount).map { values[$0 % values.count] }
        let result = Buffer<D>(size: size)
        convert(Buffer<S>(pixelValues: pixels, size: size), result)
        return result.array
    }
    func repeated<T>(_ values: [T], _ channels: Int) -> [T] { (0 ..< 6 * channels).map { values[$0 % values.count] } }
    func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-6 } }

    // The values repeat after 5, which is no divisor of a row: a channel or row that is left out or moved shows up.
    let bytes: [UInt8] = [0, 51, 102, 204, 255], words = bytes.map { UInt16($0) * 257 }, floats: [Float] = [0, 0.2, 0.4, 0.8, 1]
    let wide: [Float] = [-1, 0.2, 0.4, 0.8, 2] // clamped to 0 ... 1

    // 8 bits and float
    expect(near(converted(vImage.Planar8.self, vImage.PlanarF.self, bytes) { $0.convert(to: $1) }, repeated(floats, 1)), "Planar8 to PlanarF")
    expect(near(converted(vImage.Interleaved8x3.self, vImage.InterleavedFx3.self, bytes) { $0.convert(to: $1) }, repeated(floats, 3)), "8x3 to Fx3")
    expect(near(converted(vImage.Interleaved8x4.self, vImage.InterleavedFx4.self, bytes) { $0.convert(to: $1) }, repeated(floats, 4)), "8x4 to Fx4")
    expect(converted(vImage.PlanarF.self, vImage.Planar8.self, wide) { $0.convert(to: $1) } == repeated(bytes, 1), "PlanarF to Planar8")
    expect(converted(vImage.InterleavedFx3.self, vImage.Interleaved8x3.self, wide) { $0.convert(to: $1) } == repeated(bytes, 3), "Fx3 to 8x3")
    expect(converted(vImage.InterleavedFx4.self, vImage.Interleaved8x4.self, wide) { $0.convert(to: $1) } == repeated(bytes, 4), "Fx4 to 8x4")
    // 16 bits
    expect(converted(vImage.Interleaved16Ux4.self, vImage.Interleaved8x4.self, words) { $0.convert(to: $1) } == repeated(bytes, 4), "16Ux4 to 8x4")
    expect(converted(vImage.Interleaved8x4.self, vImage.Interleaved16Ux4.self, bytes) { $0.convert(to: $1) } == repeated(words, 4), "8x4 to 16Ux4")
    expect(near(converted(vImage.Interleaved16Ux4.self, vImage.InterleavedFx4.self, words) { $0.convert(to: $1) }, repeated(floats, 4)), "16Ux4 to Fx4")
    expect(converted(vImage.InterleavedFx4.self, vImage.Interleaved16Ux4.self, wide) { $0.convert(to: $1) } == repeated(words, 4), "Fx4 to 16Ux4")

    // Alpha is dropped
    let rgba = Buffer<vImage.Interleaved8x4>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: vImage.Size(width: 1, height: 2))
    let rgb = Buffer<vImage.Interleaved8x3>(size: rgba.size)
    rgba.convert(to: rgb, channelOrdering: .RGBA)
    expect(rgb.array == [1, 2, 3, 5, 6, 7], "8x4 to 8x3, RGBA")
    rgba.convert(to: rgb, channelOrdering: .ARGB)
    expect(rgb.array == [2, 3, 4, 6, 7, 8], "8x4 to 8x3, ARGB")
    let rgbaF = Buffer<vImage.InterleavedFx4>(pixelValues: [1, 2, 3, 4], size: vImage.Size(width: 1, height: 1))
    let rgbF = Buffer<vImage.InterleavedFx3>(size: rgbaF.size)
    rgbaF.convert(to: rgbF, channelOrdering: .RGBA)
    expect(rgbF.array == [1, 2, 3], "Fx4 to Fx3, RGBA")
    rgbaF.convert(to: rgbF, channelOrdering: .ARGB)
    expect(rgbF.array == [2, 3, 4], "Fx4 to Fx3, ARGB")

    #if !arch(x86_64) // which has no Float16
    let halves = floats.map { Float16($0) }, wideHalves = wide.map { Float16($0) }
    let widened = wideHalves.map { Float($0) }
    func nearWord(_ a: [UInt16], _ b: [UInt16]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= 1 } }
    func nearHalf(_ a: [Float16], _ b: [Float16]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 0.001 } }
    expect(nearHalf(converted(vImage.Planar8.self, vImage.Planar16F.self, bytes) { $0.convert(to: $1) }, repeated(halves, 1)), "Planar8 to Planar16F")
    expect(nearHalf(converted(vImage.Interleaved8x2.self, vImage.Interleaved16Fx2.self, bytes) { $0.convert(to: $1) }, repeated(halves, 2)), "8x2 to 16Fx2")
    expect(nearHalf(converted(vImage.Interleaved8x4.self, vImage.Interleaved16Fx4.self, bytes) { $0.convert(to: $1) }, repeated(halves, 4)), "8x4 to 16Fx4")
    expect(converted(vImage.Planar16F.self, vImage.Planar8.self, wideHalves) { $0.convert(to: $1) } == repeated(bytes, 1), "Planar16F to Planar8")
    expect(converted(vImage.Interleaved16Fx2.self, vImage.Interleaved8x2.self, wideHalves) { $0.convert(to: $1) } == repeated(bytes, 2), "16Fx2 to 8x2")
    expect(converted(vImage.Interleaved16Fx4.self, vImage.Interleaved8x4.self, wideHalves) { $0.convert(to: $1) } == repeated(bytes, 4), "16Fx4 to 8x4")
    expect(converted(vImage.PlanarF.self, vImage.Planar16F.self, wide) { $0.convert(to: $1) } == repeated(wideHalves, 1), "PlanarF to Planar16F")
    expect(converted(vImage.InterleavedFx2.self, vImage.Interleaved16Fx2.self, wide) { $0.convert(to: $1) } == repeated(wideHalves, 2), "Fx2 to 16Fx2")
    expect(converted(vImage.InterleavedFx4.self, vImage.Interleaved16Fx4.self, wide) { $0.convert(to: $1) } == repeated(wideHalves, 4), "Fx4 to 16Fx4")
    expect(converted(vImage.Planar16F.self, vImage.PlanarF.self, wideHalves) { $0.convert(to: $1) } == repeated(widened, 1), "Planar16F to PlanarF")
    expect(converted(vImage.Interleaved16Fx2.self, vImage.InterleavedFx2.self, wideHalves) { $0.convert(to: $1) } == repeated(widened, 2), "16Fx2 to Fx2")
    expect(converted(vImage.Interleaved16Fx4.self, vImage.InterleavedFx4.self, wideHalves) { $0.convert(to: $1) } == repeated(widened, 4), "16Fx4 to Fx4")
    expect(nearHalf(converted(vImage.Planar16U.self, vImage.Planar16F.self, words) { $0.convert(to: $1) }, repeated(halves, 1)), "Planar16U to Planar16F")
    expect(nearHalf(converted(vImage.Interleaved16Ux2.self, vImage.Interleaved16Fx2.self, words) { $0.convert(to: $1) }, repeated(halves, 2)), "16Ux2 to 16Fx2")
    expect(nearHalf(converted(vImage.Interleaved16Ux4.self, vImage.Interleaved16Fx4.self, words) { $0.convert(to: $1) }, repeated(halves, 4)), "16Ux4 to 16Fx4")
    let half16: [Float16] = [-1, 0.25, 0.5, 1, 2], word16: [UInt16] = [0, 16384, 32768, 65535, 65535]
    expect(nearWord(converted(vImage.Planar16F.self, vImage.Planar16U.self, half16) { $0.convert(to: $1) }, repeated(word16, 1)), "Planar16F to Planar16U")
    expect(nearWord(converted(vImage.Interleaved16Fx2.self, vImage.Interleaved16Ux2.self, half16) { $0.convert(to: $1) }, repeated(word16, 2)), "16Fx2 to 16Ux2")
    expect(nearWord(converted(vImage.Interleaved16Fx4.self, vImage.Interleaved16Ux4.self, half16) { $0.convert(to: $1) }, repeated(word16, 4)), "16Fx4 to 16Ux4")
    #endif

    // Y'CbCr: neutral chroma gives gray
    var info = vImage_YpCbCrToARGB()
    var range = vImage_YpCbCrPixelRange(Yp_bias: 0, CbCr_bias: 128, YpRangeMax: 255, CbCrRangeMax: 255, YpMax: 255, YpMin: 0, CbCrMax: 255, CbCrMin: 0)
    let generated = vImageConvert_YpCbCrToARGB_GenerateConversion(kvImage_YpCbCrToARGBMatrix_ITU_R_709_2, &range, &info,
                                                                  kvImage420Yp8_CbCr8, kvImageARGB8888, vImage_Flags(kvImageNoFlags))
    let luma = Buffer<vImage.Planar8>(pixelValues: [0, 100, 200, 255], size: vImage.Size(width: 2, height: 2))
    let chroma = Buffer<vImage.Interleaved8x2>(pixelValues: [128, 128], size: vImage.Size(width: 1, height: 1))
    expect(generated == kvImageNoError && Buffer<vImage.Interleaved8x4>(lumaSource: luma, chromaSource: chroma, conversionInfo: info).array
        == [255, 0, 0, 0, 255, 100, 100, 100, 255, 200, 200, 200, 255, 255, 255, 255], "Y'CbCr to ARGB")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
