// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: channels and alpha. Values are Apple's documented examples where there is one.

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
    let column = vImage.Size(width: 1, height: 2), row = vImage.Size(width: 4, height: 1), one = vImage.Size(width: 1, height: 1)

    let bytes = Buffer<vImage.Interleaved8x4>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: column), result = Buffer<vImage.Interleaved8x4>(size: column)
    let floats = Buffer<vImage.InterleavedFx4>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: column), resultF = Buffer<vImage.InterleavedFx4>(size: column)
    let words = Buffer<vImage.Interleaved16Ux4>(pixelValues: [1, 2, 3, 4, 5, 6, 7, 8], size: column), resultW = Buffer<vImage.Interleaved16Ux4>(size: column)

    // Permuting
    bytes.permuteChannels(to: (3, 0, 1, 1), destination: result)
    expect(result.array == [4, 1, 2, 2, 8, 5, 6, 6], "permute 8x4")
    floats.permuteChannels(to: (3, 0, 1, 1), destination: resultF)
    expect(resultF.array == [4, 1, 2, 2, 8, 5, 6, 6], "permute Fx4")
    words.permuteChannels(to: (3, 0, 1, 1), destination: resultW)
    expect(resultW.array == [4, 1, 2, 2, 8, 5, 6, 6], "permute 16Ux4")
    let three = Buffer<vImage.Interleaved8x3>(pixelValues: [1, 2, 3, 4, 5, 6], size: column), result3 = Buffer<vImage.Interleaved8x3>(size: column)
    three.permuteChannels(to: (2, 0, 1), destination: result3)
    expect(result3.array == [3, 1, 2, 6, 4, 5], "permute 8x3")

    // Extracting
    let plane = Buffer<vImage.Planar8>(size: column), planeF = Buffer<vImage.PlanarF>(size: column), planeW = Buffer<vImage.Planar16U>(size: column)
    bytes.extractChannel(at: 2, destination: plane)
    floats.extractChannel(at: 0, destination: planeF)
    words.extractChannel(at: 3, destination: planeW)
    expect(plane.array == [3, 7] && planeF.array == [1, 5] && planeW.array == [4, 8], "extractChannel")

    // Overwriting channels 1 and 3
    bytes.overwriteChannels([3, 1], withPixel: (101, 102, 103, 104), destination: result)
    expect(result.array == [1, 102, 3, 104, 5, 102, 7, 104], "overwrite 8x4 with a pixel")
    floats.overwriteChannels([3, 1], withPixel: (101, 102, 103, 104), destination: resultF)
    expect(resultF.array == [1, 102, 3, 104, 5, 102, 7, 104], "overwrite Fx4 with a pixel")
    words.overwriteChannels([3, 1], withPixel: (101, 102, 103, 104), destination: resultW)
    expect(resultW.array == [1, 102, 3, 104, 5, 102, 7, 104], "overwrite 16Ux4 with a pixel")
    bytes.overwriteChannels([3, 1], withPlanarBuffer: Buffer<vImage.Planar8>(pixelValues: [101, 102], size: column), destination: result)
    expect(result.array == [1, 101, 3, 101, 5, 102, 7, 102], "overwrite 8x4 with a plane")
    floats.overwriteChannels([3, 1], withPlanarBuffer: Buffer<vImage.PlanarF>(pixelValues: [101, 102], size: column), destination: resultF)
    expect(resultF.array == [1, 101, 3, 101, 5, 102, 7, 102], "overwrite Fx4 with a plane")
    let others = Buffer<vImage.Interleaved8x4>(pixelValues: [101, 102, 103, 104, 105, 106, 107, 108], size: column)
    bytes.overwriteChannels([3, 1], withInterleavedBuffer: others, destination: result)
    expect(result.array == [1, 102, 3, 104, 5, 106, 7, 108], "overwrite 8x4 with a buffer")
    let othersF = Buffer<vImage.InterleavedFx4>(pixelValues: [101, 102, 103, 104, 105, 106, 107, 108], size: column)
    floats.overwriteChannels([3, 1], withInterleavedBuffer: othersF, destination: resultF)
    expect(resultF.array == [1, 102, 3, 104, 5, 106, 7, 108], "overwrite Fx4 with a buffer")
    bytes.overwriteChannels([0], withScalar: 9, destination: result)
    floats.overwriteChannels([0, 2], withScalar: 9, destination: resultF)
    expect(result.array == [9, 2, 3, 4, 9, 6, 7, 8] && resultF.array == [9, 2, 9, 4, 9, 6, 9, 8], "overwrite with a scalar")
    plane.overwriteChannels(withScalar: 5)
    planeF.overwriteChannels(withScalar: 0.5)
    expect(plane.array == [5, 5] && planeF.array == [0.5, 0.5], "overwrite a plane with a scalar")

    // Premultiplied alpha
    func planar(_ values: [UInt8]) -> Buffer<vImage.Planar8> { Buffer(pixelValues: values, size: row) }
    func planarF(_ values: [Float]) -> Buffer<vImage.PlanarF> { Buffer(pixelValues: values, size: row) }
    let color = planar([32, 64, 128, 255]), color2 = planar([32, 64, 128, 255]), alpha = planar([0, 128, 128, 255])
    color.premultiply(alpha: alpha)
    expect(color.array == [0, 32, 64, 255], "premultiply Planar8")
    color2.unpremultiply(alpha: alpha)
    expect(color2.array == [0, 128, 255, 255], "unpremultiply Planar8")
    let colorF = planarF([0.125, 0.25, 0.5, 1]), alphaF = planarF([0, 0.25, 0.5, 1])
    colorF.premultiply(alpha: alphaF)
    expect(near(colorF.array, [0, 0.0625, 0.25, 1]), "premultiply PlanarF")
    let color2F = planarF([0.125, 0.25, 0.5, 1])
    color2F.unpremultiply(alpha: planarF([0.5, 0.25, 0.5, 1]))
    expect(near(color2F.array, [0.25, 1, 1, 1]), "unpremultiply PlanarF")
    func changed8(_ v: [UInt8], _ f: (Buffer<vImage.Interleaved8x4>) -> Void) -> [UInt8] { let b = Buffer<vImage.Interleaved8x4>(pixelValues: v, size: one); f(b); return b.array }
    func changedF(_ v: [Float], _ f: (Buffer<vImage.InterleavedFx4>) -> Void) -> [Float] { let b = Buffer<vImage.InterleavedFx4>(pixelValues: v, size: one); f(b); return b.array }
    func changedW(_ v: [UInt16], _ f: (Buffer<vImage.Interleaved16Ux4>) -> Void) -> [UInt16] { let b = Buffer<vImage.Interleaved16Ux4>(pixelValues: v, size: one); f(b); return b.array }
    expect(changed8([127, 32, 64, 128]) { $0.premultiply(channelOrdering: .ARGB) } == [127, 16, 32, 64], "premultiply ARGB 8x4")
    expect(changed8([32, 64, 128, 127]) { $0.premultiply(channelOrdering: .RGBA) } == [16, 32, 64, 127], "premultiply RGBA 8x4")
    expect(changed8([127, 32, 64, 128]) { $0.unpremultiply(channelOrdering: .ARGB) } == [127, 64, 129, 255], "unpremultiply ARGB 8x4")
    expect(changed8([32, 64, 128, 127]) { $0.unpremultiply(channelOrdering: .RGBA) } == [64, 129, 255, 127], "unpremultiply RGBA 8x4")
    expect(near(changedF([0.5, 0.125, 0.25, 0.5]) { $0.premultiply(channelOrdering: .ARGB) }, [0.5, 0.0625, 0.125, 0.25]), "premultiply ARGB Fx4")
    expect(near(changedF([0.125, 0.25, 0.5, 0.5]) { $0.premultiply(channelOrdering: .RGBA) }, [0.0625, 0.125, 0.25, 0.5]), "premultiply RGBA Fx4")
    expect(near(changedF([0.5, 0.125, 0.25, 0.5]) { $0.unpremultiply(channelOrdering: .ARGB) }, [0.5, 0.25, 0.5, 1]), "unpremultiply ARGB Fx4")
    expect(near(changedF([0.125, 0.25, 0.5, 0.5]) { $0.unpremultiply(channelOrdering: .RGBA) }, [0.25, 0.5, 1, 0.5]), "unpremultiply RGBA Fx4")
    expect(changedW([32767, 8191, 16383, 32767]) { $0.premultiply(channelOrdering: .ARGB) } == [32767, 4095, 8191, 16383], "premultiply ARGB 16Ux4")
    // Apple's documentation shows 16383 and 32767; the C function of darling gives 16382 and 32766.
    let divided = changedW([32767, 8191, 16383, 32767]) { $0.unpremultiply(channelOrdering: .ARGB) }
    expect(divided.count == 4 && zip(divided, [32767, 16383, 32767, 65535]).allSatisfy { abs(Int($0) - $1) <= 1 }, "unpremultiply ARGB 16Ux4")
    #if !arch(x86_64) // which has no Float16
    let half = Buffer<vImage.Interleaved16Fx4>(pixelValues: [0.125, 0.25, 0.5, 0.5], size: one), half2 = Buffer<vImage.Interleaved16Fx4>(size: one)
    half.permuteChannels(to: (3, 0, 1, 2), destination: half2)
    expect(half2.array == [0.5, 0.125, 0.25, 0.5], "permute 16Fx4")
    half.copy(to: half2)
    half.premultiply()
    half2.unpremultiply()
    expect(half.array == [0.0625, 0.125, 0.25, 0.5] && half2.array == [0.25, 0.5, 1, 0.5], "premultiply and unpremultiply 16Fx4")
    #endif

    // Flattening over an opaque background
    let rgb = Buffer<vImage.Interleaved8x3>(size: one)
    Buffer<vImage.Interleaved8x4>(pixelValues: [0, 9, 9, 9], size: one)
        .flatten(channelOrdering: .ARGB, backgroundColor: (255, 10, 20, 30), isPremultiplied: false, destination: rgb)
    expect(rgb.array == [10, 20, 30], "flatten a transparent ARGB pixel")
    Buffer<vImage.Interleaved8x4>(pixelValues: [40, 50, 60, 255], size: one)
        .flatten(channelOrdering: .RGBA, backgroundColor: (10, 20, 30, 255), isPremultiplied: false, destination: rgb)
    expect(rgb.array == [40, 50, 60], "flatten an opaque RGBA pixel")
    let rgbF = Buffer<vImage.InterleavedFx3>(size: one), translucent = Buffer<vImage.InterleavedFx4>(pixelValues: [0.5, 0.25, 0.5, 0], size: one)
    translucent.flatten(channelOrdering: .ARGB, backgroundColor: (1, 1, 0, 0), isPremultiplied: true, destination: rgbF)
    expect(near(rgbF.array, [0.75, 0.5, 0]), "flatten premultiplied Fx4")
    translucent.flatten(channelOrdering: .ARGB, backgroundColor: (1, 1, 0, 0), isPremultiplied: false, destination: rgbF)
    expect(near(rgbF.array, [0.625, 0.25, 0]), "flatten nonpremultiplied Fx4")
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
