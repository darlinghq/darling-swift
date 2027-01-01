// Copyright (C) 2026 Lubos Dolezel
import Accelerate
import CoreGraphics
import CoreVideo

// The Swift 5.2.2 wrappers of vImageCVImageFormat, the buffer types and the converters to and from Core Video formats.
let rgb = CGColorSpaceCreateDeviceRGB()!
precondition(rgb.model == .rgb && CGColorSpaceCreateDeviceGray()!.model == .monochrome)
precondition(vImage.BufferType(bufferTypeCode: Int(kvImageBufferTypeCode_ColorSpaceChannel1), model: .rgb) == .rgbRed)
precondition(vImage.BufferType(bufferTypeCode: Int(kvImageBufferTypeCode_ColorSpaceChannel1), model: .cmyk) == .cmykCyan)

var matrix = vImage_ARGBToYpCbCrMatrix(R_Yp: 0.299, G_Yp: 0.587, B_Yp: 0.114, R_Cb: -0.168736, G_Cb: -0.331264,
    B_Cb_R_Cr: 0.5, G_Cr: -0.418688, B_Cr: -0.081312)
let video = vImageCVImageFormat.make(format: .format420YpCbCr8BiPlanarFullRange, matrix: matrix, chromaSiting: .center,
    colorSpace: rgb, alphaIsOpaqueHint: false)!
precondition(video.formatCode == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)
precondition(video.channelCount == 3 && video.channels == [.luminance, .Cb, .Cr])
precondition(video.channelDescription(bufferType: .luminance)!.full == 255)

// The getters borrow: reading them many times must not release what the format holds.
for _ in 0 ..< 1000 {
    precondition(video.colorSpace!.model == .rgb)
    guard case .center? = video.chromaSiting else { fatalError("siting") }
}
video.chromaSiting = .left
guard case .left? = video.chromaSiting else { fatalError("changed siting") }

var pixels: CVPixelBuffer?
precondition(CVPixelBufferCreate(nil, 4, 4, kCVPixelFormatType_32BGRA, nil, &pixels) == kCVReturnSuccess)
let packed = vImageCVImageFormat.make(buffer: pixels!)!
precondition(packed.formatCode == kCVPixelFormatType_32BGRA)

let image = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: rgb,
    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue))!
let encode = try vImageConverter.make(sourceFormat: image, destinationFormat: video)
let decode = try vImageConverter.make(sourceFormat: video, destinationFormat: image)
precondition(encode.sourceBuffers(colorSpace: rgb) == [.coreGraphics])
precondition(encode.destinationBuffers(colorSpace: rgb) == [.luminance, .chroma])
precondition(decode.sourceBuffers(colorSpace: rgb) == [.luminance, .chroma])
print("PASS Swift Accelerate Core Video image formats")
