// Copyright (C) 2026 Lubos Dolezel
//
// Members of vImage types that are newer than the Swift 5.2.2 overlay.

import Accelerate

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }

if #available(macOS 15.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let affine = vImage_AffineTransform(a: 1 as CGFloat, b: 2, c: 3, d: 4, tx: 5, ty: 6), affineD = vImage_AffineTransform_Double(a: 1 as CGFloat, b: 2, c: 3, d: 4, tx: 5, ty: 6)
    expect([affine.a, affine.b, affine.c, affine.d, affine.tx, affine.ty] == [1, 2, 3, 4, 5, 6], "vImage_AffineTransform")
    expect([affineD.a, affineD.b, affineD.c, affineD.d, affineD.tx, affineD.ty] == [1, 2, 3, 4, 5, 6], "vImage_AffineTransform_Double")
    let sd = vImage_ARGBToYpCbCrMatrix.itu_R_601_4, hd = vImage_ARGBToYpCbCrMatrix.itu_R_709_2
    expect(near([sd.R_Yp, sd.G_Yp, sd.B_Yp, hd.R_Yp, hd.G_Yp, hd.B_Yp], [0.299, 0.587, 0.114, 0.2126, 0.7152, 0.0722]), "vImage_ARGBToYpCbCrMatrix")

    do {
        let buffer = try vImage_Buffer(size: CGSize(width: 5, height: 3), bitsPerPixel: 32)
        expect(buffer.width == 5 && buffer.height == 3 && buffer.rowBytes >= 20 && buffer.data != nil, "vImage_Buffer")
        buffer.free()
    } catch { expect(false, "vImage_Buffer: \(error)") }
    do {
        _ = try vImage_Buffer(size: CGSize(width: 5.5, height: 3), bitsPerPixel: 32)
        expect(false, "vImage_Buffer of 5.5 pixels")
    } catch { expect(error as? vImage.Error == .invalidParameter, "vImage_Buffer of 5.5 pixels") }

    var bytes: [UInt8] = [1, 2, 3], words: [UInt16] = [1, 2, 3], floats: [Float] = [1, 2, 3]
    let count = bytes.withUnsafePixelBuffer { buffer -> Int in
        buffer.withUnsafeVImageBuffer { $0.data.storeBytes(of: 7, toByteOffset: 1, as: UInt8.self) }
        return buffer.width * buffer.height
    }
    expect(count == 3 && bytes == [1, 7, 3], "withUnsafePixelBuffer UInt8")
    expect(words.withUnsafePixelBuffer { $0.array } == [1, 2, 3] && floats.withUnsafePixelBuffer { $0.array } == [1, 2, 3], "withUnsafePixelBuffer UInt16 and Float")
    #if !arch(x86_64) // which has no Float16
    var halves: [Float16] = [1, 2, 3]
    expect(halves.withUnsafePixelBuffer { $0.array } == [1, 2, 3], "withUnsafePixelBuffer Float16")
    #endif

    // From linear to sRGB
    let format = { vImage_CGImageFormat(bitsPerComponent: 32, bitsPerPixel: 128, colorSpace: CGColorSpace(name: $0)!, bitmapInfo:
        CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue))! }
    let linear = format(CGColorSpace.linearSRGB), encoded = format(CGColorSpace.sRGB)
    do {
        let info = CGColorConversionInfoCreate(CGColorSpace(name: CGColorSpace.linearSRGB)!, CGColorSpace(name: CGColorSpace.sRGB)!)!
        let converter = try vImageConverter.make(sourceFormat: linear, destinationFormat: encoded, colorConversionInfo: info)
        expect(converter.sourceBufferCount == 1 && converter.destinationBufferCount == 1, "vImageConverter with a color conversion")
    } catch { // Darling has no color conversions yet
        expect(error as? vImage.Error == .colorSyncIsAbsent, "vImageConverter with a color conversion: \(error)")
    }
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
