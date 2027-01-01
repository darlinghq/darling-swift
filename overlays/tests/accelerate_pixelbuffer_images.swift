// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer and vImageConverter with Core Graphics images and Core Video pixel buffers.

import Accelerate
import CoreGraphics
import CoreVideo

setvbuf(stdout, nil, _IONBF, 0) // a trap must not lose the results before it
var failures = 0
func expect(_ condition: Bool, _ name: String) {
    print(condition ? "PASS" : "FAIL", name)
    if !condition { failures += 1 }
}
@available(macOS 13.0, *)
func error(_ body: () throws -> Void) -> vImage.Error? {
    do { try body(); return nil } catch { return error as? vImage.Error }
}

if #available(macOS 13.0, *) {
    typealias Buffer = vImage.PixelBuffer
    let size = vImage.Size(width: 3, height: 2)
    let gray = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 8, colorSpace: CGColorSpaceCreateDeviceGray(),
                                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue))!
    let rgba = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue))!
    let pixels = (0 ..< 24).map { UInt8($0 * 10) }
    let source = Buffer<vImage.Interleaved8x4>(pixelValues: pixels, size: size)

    // Core Graphics
    expect(source.makeCGImage(cgImageFormat: gray) == nil, "makeCGImage needs the pixel size of the buffer")
    let image = source.makeCGImage(cgImageFormat: rgba)!
    expect(image.width == 3 && image.height == 2 && image.bitsPerPixel == 32, "makeCGImage")
    var format = vImage_CGImageFormat()
    let copy = try! Buffer<vImage.Interleaved8x4>(cgImage: image, cgImageFormat: &format)
    expect(copy.array == pixels, "init(cgImage:) keeps the pixels")
    expect(format.bitsPerComponent == 8 && format.bitsPerPixel == 32, "an empty format is set from the image")
    expect(error { _ = try Buffer.makePixelBufferAndCGImageFormat(cgImage: image, pixelFormat: vImage.Planar8.self) } == .invalidImageFormat,
           "makePixelBufferAndCGImageFormat needs the pixel size of the image")
    source.withUnsafeRegionOfInterest(CGRect(x: 1, y: 1, width: 2, height: 1)) { region in
        let part = region.makeCGImage(cgImageFormat: rgba)!
        var partFormat = rgba
        expect(try! Buffer<vImage.Interleaved8x4>(cgImage: part, cgImageFormat: &partFormat).array == Array(pixels[16 ..< 24]), "makeCGImage of a region")
    }
    let dynamic = try! Buffer.makeDynamicPixelBufferAndCGImageFormat(cgImage: image)
    expect(dynamic.pixelBuffer.makeArray(of: UInt8.self, channelCount: 4) == pixels, "makeArray")
    let toSelf = try! vImageConverter.make(sourceFormat: dynamic.cgImageFormat, destinationFormat: rgba)
    let converted = Buffer<vImage.Interleaved8x4>(size: size)
    try! toSelf.convert(from: dynamic.pixelBuffer, to: converted)
    expect((0 ..< 24).allSatisfy { $0 % 4 == 3 || converted.array[$0] == pixels[$0] }, "convert(from:to:)")
    expect(error { try toSelf.convert(from: [dynamic.pixelBuffer, dynamic.pixelBuffer], to: [converted]) } == .invalidParameter,
           "convert(from:to:) needs one buffer per plane")

    let narrow = Buffer<vImage.Planar8>(size: vImage.Size(width: 1000, height: 1)), wideSource = Buffer<vImage.Interleaved8x4>(size: narrow.size)
    expect(error { try toSelf.convert(from: wideSource, to: narrow) } == .invalidRowBytes, "convert(from:to:) needs long enough rows")

    // Core Video
    source.withCVPixelBuffer(readOnly: false) { cvPixelBuffer in
        expect(CVPixelBufferGetPixelFormatType(cvPixelBuffer) == kCVPixelFormatType_32BGRA && vImage.Size(cvPixelBuffer: cvPixelBuffer) == size,
               "withCVPixelBuffer")
        CVPixelBufferGetBaseAddress(cvPixelBuffer)!.storeBytes(of: 7, toByteOffset: 1, as: UInt8.self)
    }
    expect(source.array[1] == 7, "the CVPixelBuffer shares the pixels")

    var created: CVPixelBuffer?
    CVPixelBufferCreate(nil, 3, 2, OSType(kCVPixelFormatType_32BGRA), nil, &created)
    let bgra = created!
    let cvFormat = vImageCVImageFormat.make(format: .format32BGRA, colorSpace: CGColorSpaceCreateDeviceRGB(), alphaIsOpaqueHint: true)!
    try! source.copy(to: bgra, cvImageFormat: cvFormat, cgImageFormat: rgba)
    CVPixelBufferLockBaseAddress(bgra, CVPixelBufferLockFlags(0))
    let bytes = CVPixelBufferGetBaseAddress(bgra)!.assumingMemoryBound(to: UInt8.self)
    expect(bytes[0] == 20 && bytes[1] == 7 && bytes[2] == 0, "copy(to:) reorders RGB to BGR")
    let toRGBA = try! vImageConverter.make(sourceFormat: cvFormat, destinationFormat: rgba)
    let referenced = Buffer(referencing: bgra, converter: toRGBA, destinationPixelFormat: vImage.Interleaved8x4.self)
    expect(referenced.size == size && referenced.array[0] == 20, "init(referencing:converter:)")
    let planes = try! toRGBA.makeCVToCGPixelBuffers(referencing: bgra)
    try! toRGBA.convert(from: planes, to: [converted])
    expect(converted.array[0] == 0 && converted.array[1] == 7 && converted.array[2] == 20, "makeCVToCGPixelBuffers")
    CVPixelBufferUnlockBaseAddress(bgra, CVPixelBufferLockFlags(0))
    var rgbaFormat = rgba
    let back = try! Buffer<vImage.Interleaved8x4>(copying: bgra, cvImageFormat: cvFormat, cgImageFormat: &rgbaFormat)
    expect(back.array[0] == 0 && back.array[1] == 7 && back.array[2] == 20, "init(copying:)")
    let small = Buffer<vImage.Interleaved8x4>(size: vImage.Size(width: 2, height: 2))
    expect(error { try small.copy(to: bgra, cvImageFormat: cvFormat, cgImageFormat: rgba) } == .bufferSizeMismatch, "copy(to:) needs equal sizes")

    var planar: CVPixelBuffer?
    CVPixelBufferCreate(nil, 4, 2, OSType(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange), nil, &planar)
    let yCbCr = planar!
    CVPixelBufferLockBaseAddress(yCbCr, CVPixelBufferLockFlags(0))
    let luma = Buffer(referencing: yCbCr, planeIndex: 0, pixelFormat: vImage.Planar8.self)
    let chroma = Buffer(referencing: yCbCr, planeIndex: 1, pixelFormat: vImage.Interleaved8x2.self)
    expect(luma.size == vImage.Size(width: 4, height: 2) && chroma.size == vImage.Size(width: 2, height: 1), "init(referencing:planeIndex:)")
    let override = Buffer(referencing: yCbCr, planeIndex: 1, overrideSize: vImage.Size(width: 1, height: 1), pixelFormat: vImage.Interleaved8x2.self)
    expect(override.width == 1, "overrideSize")
    CVPixelBufferUnlockBaseAddress(yCbCr, CVPixelBufferLockFlags(0))
}

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
