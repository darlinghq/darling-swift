// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: conversions between formats.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

typealias PlanarOperation = (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>, vImage_Flags) -> vImage_Error

// 8-bit and 16-bit integers stand for 0 ... 1.
private let from8toF: PlanarOperation = { vImageConvert_Planar8toPlanarF($0, $1, 1, 0, $2) }
private let fromFto8: PlanarOperation = { vImageConvert_PlanarFtoPlanar8($0, $1, 1, 0, $2) }
private let from8to16F: PlanarOperation = { vImageConvert_Planar8toPlanar16F($0, $1, $2) }
private let from16Fto8: PlanarOperation = { vImageConvert_Planar16FtoPlanar8($0, $1, $2) }
private let fromFto16F: PlanarOperation = { vImageConvert_PlanarFtoPlanar16F($0, $1, $2) }
private let from16FtoF: PlanarOperation = { vImageConvert_Planar16FtoPlanarF($0, $1, $2) }
private let from16Uto16F: PlanarOperation = { vImageConvert_16Uto16F($0, $1, $2) }
private let from16Fto16U: PlanarOperation = { vImageConvert_16Fto16U($0, $1, $2) }
private let from16Uto8: PlanarOperation = { vImageConvert_16UToPlanar8($0, $1, $2) }
private let from8to16U: PlanarOperation = { vImageConvert_Planar8To16U($0, $1, $2) }
private let from16UtoF: PlanarOperation = { vImageConvert_16UToF($0, $1, 0, 1 / 65535, $2) }
private let fromFto16U: PlanarOperation = { vImageConvert_FTo16U($0, $1, 0, 1 / 65535, $2) }

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// Applies an operation of one channel to all channels: they are one plane that is channelCount times as wide.
    func applyToAllChannels<Destination: StaticPixelFormat>(_ destination: vImage.PixelBuffer<Destination>,
                                                            _ operation: PlanarOperation, _ name: StaticString = #function) {
        withUnsafeVImageBuffer { source in
            destination.withUnsafeVImageBuffer { result in
                var source = source, result = result
                source.width *= vImagePixelCount(Format.channelCount)
                result.width *= vImagePixelCount(Destination.channelCount)
                vImage.check(operation(&source, &result, vImage_Flags(kvImageNoFlags)), name)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func convert(to destination: vImage.PixelBuffer<vImage.PlanarF>) {
        applyToAllChannels(destination, from8toF)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) {
        applyToAllChannels(destination, from8to16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) {
        applyToAllChannels(destination, from16Uto16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func convert(to destination: vImage.PixelBuffer<vImage.Planar8>) {
        applyToAllChannels(destination, from16Fto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.PlanarF>) {
        applyToAllChannels(destination, from16FtoF)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Planar16U>) {
        applyToAllChannels(destination, from16Fto16U)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func convert(to destination: vImage.PixelBuffer<vImage.Planar8>) {
        applyToAllChannels(destination, fromFto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Planar16F>) {
        applyToAllChannels(destination, fromFto16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) {
        applyToAllChannels(destination, from8to16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x3 {
    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        applyToAllChannels(destination, from8toF)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        applyToAllChannels(destination, from8toF)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) {
        applyToAllChannels(destination, from8to16F)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) {
        applyToAllChannels(destination, from8to16U)
    }

    /// The result is ARGB with an alpha of 255, as on macOS (guest probe G-XM82).
    public init(lumaSource: vImage.PixelBuffer<vImage.Planar8>, chromaSource: vImage.PixelBuffer<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) {
        self.init(size: lumaSource.size)
        convert(lumaSource: lumaSource, chromaSource: chromaSource, conversionInfo: conversionInfo)
    }

    /// The result is ARGB with an alpha of 255, as on macOS (guest probe G-XM82).
    public func convert(lumaSource: vImage.PixelBuffer<vImage.Planar8>, chromaSource: vImage.PixelBuffer<vImage.Interleaved8x2>, conversionInfo: vImage_YpCbCrToARGB) {
        precondition(chromaSource.width >= (width + 1) / 2 && chromaSource.height >= (height + 1) / 2,
                     "vImage.PixelBuffer.convert: chromaSource needs a pixel for every 2 x 2 pixels")
        var info = conversionInfo
        lumaSource.withUnsafePointerToVImageBuffer { luma in
            chromaSource.withUnsafePointerToVImageBuffer { chroma in
                withUnsafePointerToVImageBuffer {
                    vImage.check(vImageConvert_420Yp8_CbCr8ToARGB8888(luma, chroma, $0, &info, [0, 1, 2, 3], 255, vImage_Flags(kvImageNoFlags)))
                }
            }
        }
    }

    /// Drops the alpha channel.
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x3>, channelOrdering: vImage.ChannelOrdering) {
        withUnsafePointerToVImageBuffer { source in
            destination.withUnsafePointerToVImageBuffer { result in
                switch channelOrdering {
                case .ARGB: vImage.check(vImageConvert_ARGB8888toRGB888(source, result, vImage_Flags(kvImageNoFlags)))
                case .RGBA: vImage.check(vImageConvert_RGBA8888toRGB888(source, result, vImage_Flags(kvImageNoFlags)))
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux2 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) {
        applyToAllChannels(destination, from16Uto16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) {
        applyToAllChannels(destination, from16Uto16F)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        applyToAllChannels(destination, from16Uto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        applyToAllChannels(destination, from16UtoF)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx2 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x2>) {
        applyToAllChannels(destination, from16Fto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx2>) {
        applyToAllChannels(destination, from16FtoF)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux2>) {
        applyToAllChannels(destination, from16Fto16U)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        applyToAllChannels(destination, from16Fto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        applyToAllChannels(destination, from16FtoF)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) {
        applyToAllChannels(destination, from16Fto16U)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx2 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx2>) {
        applyToAllChannels(destination, fromFto16F)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx3 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        applyToAllChannels(destination, fromFto8)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        applyToAllChannels(destination, fromFto8)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Fx4>) {
        applyToAllChannels(destination, fromFto16F)
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved16Ux4>) {
        applyToAllChannels(destination, fromFto16U)
    }

    public init(interleavedBuffer: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        self.init(size: interleavedBuffer.size)
        interleavedBuffer.convert(to: self)
    }

    /// Drops the alpha channel.
    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx3>, channelOrdering: vImage.ChannelOrdering) {
        withUnsafePointerToVImageBuffer { source in
            destination.withUnsafePointerToVImageBuffer { result in
                switch channelOrdering {
                case .ARGB: vImage.check(vImageConvert_ARGBFFFFtoRGBFFF(source, result, vImage_Flags(kvImageNoFlags)))
                case .RGBA: vImage.check(vImageConvert_RGBAFFFFtoRGBFFF(source, result, vImage_Flags(kvImageNoFlags)))
                }
            }
        }
    }
}
