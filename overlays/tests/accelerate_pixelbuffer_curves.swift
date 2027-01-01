// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: gamma, polynomials and lookup tables. Values are Apple's documented examples where there is one.

import Accelerate
import Darwin

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 14.0, *) {
    typealias Buffer = vImage.PixelBuffer
    func size(_ width: Int) -> vImage.Size { vImage.Size(width: width, height: 1) }
    func closeBytes(_ a: [UInt8], _ b: [UInt8]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= 1 } }

    // Gamma
    let half = Buffer<vImage.PlanarF>(pixelValues: [0.5], size: size(1))
    half.applyGamma(.fullPrecision(2), destination: half)
    expect(near(half.array, [0.25]), "gamma PlanarF")
    let byte = Buffer<vImage.Planar8>(pixelValues: [128], size: size(1))
    byte.applyGamma(.fullPrecision(2), destination: byte)
    expect(closeBytes(byte.array, [64]), "gamma Planar8")
    let color = Buffer<vImage.Interleaved8x4>(pixelValues: [0, 64, 128, 255], size: size(1)), between = Buffer<vImage.InterleavedFx4>(size: size(1))
    color.applyGamma(.fullPrecision(2), intermediateBuffer: between, destination: color)
    expect(closeBytes(color.array, [0, 16, 64, 255]) && near(between.array, [0, 0.063, 0.252, 1]), "gamma 8x4 through a buffer")
    let gammas: [(vImage.Gamma, Double)] = [
        (.halfPrecision(1.5), 1.5), (.fiveOverNineHalfPrecision, 5.0 / 9), (.nineOverFiveHalfPrecision, 9.0 / 5), (.fiveOverElevenHalfPrecision, 5.0 / 11),
        (.elevenOverFiveHalfPrecision, 11.0 / 5), (.elevenOverNineHalfPrecision, 11.0 / 9), (.nineOverElevenHalfPrecision, 9.0 / 11),
    ]
    for (gamma, exponent) in gammas {
        let values: [Float] = [0.1, 0.4, 0.7, 1], result = Buffer<vImage.PlanarF>(size: size(4))
        Buffer<vImage.PlanarF>(pixelValues: values, size: size(4)).applyGamma(gamma, destination: result)
        expect(zip(values, result.array).allSatisfy { abs(pow(Double($0), exponent) - Double($1)) < 0.005 }, "gamma \(gamma)")
    }
    for (name, forward, reverse, linear) in [("sRGB", vImage.Gamma.sRGBForwardHalfPrecision, vImage.Gamma.sRGBReverseHalfPrecision, Float(0.133)),
                                     ("BT.709", .bt709ForwardHalfPrecision, .bt709ReverseHalfPrecision, 0.173)] {
        let values: [Float] = [0.1, 0.4, 0.7, 1], result = Buffer<vImage.PlanarF>(pixelValues: values, size: size(4))
        result.applyGamma(forward, destination: result)
        expect(abs(result.array[1] - linear) < 0.002, "gamma \(name) of 0.4")
        result.applyGamma(reverse, destination: result)
        expect(zip(values, result.array).allSatisfy { abs($0 - $1) < 0.01 }, "gamma \(name) forward and reverse")
    }

    // Piecewise gamma: twice the value below the boundary, else its square
    let two = Buffer<vImage.Interleaved8x2>(pixelValues: [64, 191], size: size(1))
    two.applyGamma(linearParameters: (scale: 2, bias: 0), exponentialParameters: (scale: 1, preBias: 0, gamma: 2, postBias: 0), boundary: 128, destination: two)
    expect(closeBytes(two.array, [128, 143]), "piecewise gamma 8x2")
    let twoF = Buffer<vImage.InterleavedFx2>(pixelValues: [0.25, 0.75], size: size(1))
    twoF.applyGamma(linearParameters: (scale: 2, bias: 0.125), exponentialParameters: (scale: 2, preBias: -1, gamma: 2, postBias: 0.5), boundary: 0.5, destination: twoF)
    expect(near(twoF.array, [0.625, 0.75]), "piecewise gamma Fx2 uses every parameter")

    // Polynomials: 1, x and x * x. Three of them, so that one has to be added for the C function.
    let thirds: [Float] = [0, 1.0 / 3, 2.0 / 3, 1]
    func segments(_ factor: Float) -> [[Float]] { [[factor, 0, 0], [0, factor, 0], [0, 0, factor]] }
    let quarters = Buffer<vImage.InterleavedFx4>(pixelValues: [0.25, 0.5, 0.75, 1], size: size(1)), bytes = Buffer<vImage.Interleaved8x4>(size: size(1))
    quarters.applyPolynomial(coefficientSegments: segments(255), boundaries: thirds, destination: bytes)
    expect(closeBytes(bytes.array, [255, 127, 143, 255]), "polynomials Fx4 to 8x4")
    let floats = Buffer<vImage.InterleavedFx4>(size: size(1))
    quarters.applyPolynomial(coefficientSegments: segments(1), boundaries: thirds, destination: floats)
    expect(near(floats.array, [1, 0.5, 0.5625, 1]), "polynomials Fx4")
    let parabola = Buffer<vImage.PlanarF>(size: size(4))
    Buffer<vImage.Planar8>(pixelValues: [0, 51, 102, 255], size: size(4)).applyPolynomial(coefficientSegments: [[1, 2, 3]], boundaries: [0, 0.5], destination: parabola)
    expect(near(parabola.array, [1, 1.52, 2.28, 2.75]), "one polynomial Planar8 to PlanarF, clamped to its boundaries")

    // Lookup tables
    let index = Buffer<vImage.Planar8>(pixelValues: [0, 1, 128, 255], size: size(4)), all = 0 ..< 256
    let table8 = Buffer<vImage.Planar8>(size: size(4)), table16 = Buffer<vImage.Planar16U>(size: size(4)), tableF = Buffer<vImage.PlanarF>(size: size(4))
    index.applyLookup(all.map { UInt8(255 - $0) }, destination: table8)
    index.applyLookup(all.map { UInt16($0 * 256) }, destination: table16)
    index.applyLookup(all.map { Float($0) / 2 }, destination: tableF)
    expect(table8.array == [255, 254, 127, 0] && table16.array == [0, 256, 32768, 65280] && tableF.array == [0, 0.5, 64, 127.5], "lookup Planar8")
    let rgb = Buffer<vImage.Interleaved8x3>(size: size(4)), rgbF = Buffer<vImage.InterleavedFx3>(size: size(4))
    index.applyLookup(all.map { Pixel_8888(9, UInt8($0), UInt8(255 - $0), 7) }, destination: rgb)
    index.applyLookup(all.map { Pixel_FFFF(9, Float($0), Float(255 - $0), 7) }, destination: rgbF)
    expect(rgb.array == [0, 255, 7, 1, 254, 7, 128, 127, 7, 255, 0, 7] && rgbF.array == rgb.array.map { Float($0) }, "lookup Planar8 to three channels")
    let wide = Buffer<vImage.Planar16U>(pixelValues: [0, 1, 40000, 65535], size: size(4))
    wide.applyLookup((0 ..< 65536).map { UInt16(65535 - $0) }, destination: wide)
    expect(wide.array == [65535, 65534, 25535, 0], "lookup Planar16U")
    let line = Buffer<vImage.PlanarF>(pixelValues: [0, 0.25, 0.75, 1], size: size(4)), lineResult = Buffer<vImage.PlanarF>(size: size(4))
    line.applyLookup([10, 20, 40] as [Float], destination: lineResult)
    expect(near(lineResult.array, [10, 15, 30, 40]), "lookup PlanarF interpolates")
    line.applyLookup((0 ..< 4096).map { UInt8($0 / 16) }, destination: table8)
    expect(closeBytes(table8.array, [0, 64, 192, 255]), "lookup PlanarF to Planar8")
    let argb = Buffer<vImage.Interleaved8x4>(pixelValues: [1, 2, 3, 4], size: size(1))
    argb.applyLookup(alphaTable: nil, redTable: all.map { UInt8(255 - $0) }, greenTable: nil, blueTable: all.map { UInt8($0 / 2) }, destination: argb)
    expect(argb.array == [1, 253, 3, 2], "lookup 8x4 with two tables")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
