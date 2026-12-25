// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: permuting, extracting and overwriting channels, and alpha.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// Calls a C function with this buffer as the source.
    func apply<Destination: StaticPixelFormat>(
        to destination: vImage.PixelBuffer<Destination>,
        _ function: (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>) -> vImage_Error,
        _ name: StaticString = #function
    ) {
        withUnsafePointerToVImageBuffer { source in
            destination.withUnsafePointerToVImageBuffer { vImage.check(function(source, $0), name) }
        }
    }
}

/// The channels of a pixel, as the C functions take them.
func channelValues<Pixel, Channel>(_ pixel: Pixel, _: Channel.Type) -> [Channel] {
    withUnsafeBytes(of: pixel) { Array($0.bindMemory(to: Channel.self)) }
}

/// The mask of the C functions: its highest of four bits stands for channel 0.
private func copyMask(_ channels: [UInt8]) -> UInt8 {
    channels.reduce(0) {
        precondition($1 < 4, "vImage.PixelBuffer.overwriteChannels: there is no channel \($1)")
        return $0 | 8 >> $1
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x3 {
    public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImagePermuteChannels_RGB888($0, $1, channelValues(permuteMap, UInt8.self), vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// Sets all pixels.
    public func overwriteChannels(withScalar scalar: Pixel_8) {
        withUnsafePointerToVImageBuffer { vImage.check(vImageOverwriteChannelsWithScalar_Planar8(scalar, $0, vImage_Flags(kvImageNoFlags))) }
    }

    public func premultiply(alpha: vImage.PixelBuffer<Format>) {
        alpha.withUnsafePointerToVImageBuffer { alpha in
            apply(to: self) { vImagePremultiplyData_Planar8($0, alpha, $1, vImage_Flags(kvImageNoFlags)) }
        }
    }

    public func unpremultiply(alpha: vImage.PixelBuffer<Format>) {
        alpha.withUnsafePointerToVImageBuffer { alpha in
            apply(to: self) { vImageUnpremultiplyData_Planar8($0, alpha, $1, vImage_Flags(kvImageNoFlags)) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    /// Sets all pixels.
    public func overwriteChannels(withScalar scalar: Pixel_16F) {
        withUnsafePointerToVImageBuffer { vImage.check(vImageOverwriteChannelsWithScalar_Planar16F(scalar, $0, vImage_Flags(kvImageNoFlags))) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    /// Sets all pixels.
    public func overwriteChannels(withScalar scalar: Pixel_F) {
        withUnsafePointerToVImageBuffer { vImage.check(vImageOverwriteChannelsWithScalar_PlanarF(scalar, $0, vImage_Flags(kvImageNoFlags))) }
    }

    public func premultiply(alpha: vImage.PixelBuffer<Format>) {
        alpha.withUnsafePointerToVImageBuffer { alpha in
            apply(to: self) { vImagePremultiplyData_PlanarF($0, alpha, $1, vImage_Flags(kvImageNoFlags)) }
        }
    }

    public func unpremultiply(alpha: vImage.PixelBuffer<Format>) {
        alpha.withUnsafePointerToVImageBuffer { alpha in
            apply(to: self) { vImageUnpremultiplyData_PlanarF($0, alpha, $1, vImage_Flags(kvImageNoFlags)) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImagePermuteChannels_ARGB8888($0, $1, channelValues(permuteMap, UInt8.self), vImage_Flags(kvImageNoFlags)) }
    }

    public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar8>) {
        apply(to: destination) { vImageExtractChannel_ARGB8888($0, $1, channelIndex, vImage_Flags(kvImageNoFlags)) }
    }

    public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_8888, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageOverwriteChannelsWithPixel_ARGB8888(channelValues(pixel, Format.ComponentType.self), $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags))
        }
    }

    public func overwriteChannels(_ channels: [UInt8], withScalar scalar: Pixel_8, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageOverwriteChannelsWithScalar_ARGB8888(scalar, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
    }

    public func overwriteChannels(_ channels: [UInt8], withPlanarBuffer buffer: vImage.PixelBuffer<vImage.Planar8>,
                                  destination: vImage.PixelBuffer<Format>) {
        buffer.withUnsafePointerToVImageBuffer { values in
            apply(to: destination) { vImageOverwriteChannels_ARGB8888(values, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
        }
    }

    public func overwriteChannels(_ channels: [UInt8], withInterleavedBuffer buffer: vImage.PixelBuffer<Format>,
                                  destination: vImage.PixelBuffer<Format>) {
        buffer.withUnsafePointerToVImageBuffer { values in
            apply(to: destination) { vImageSelectChannels_ARGB8888(values, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
        }
    }

    /// Composites the image over an opaque background and drops the alpha channel.
    public func flatten(channelOrdering: vImage.ChannelOrdering, backgroundColor: Pixel_8888, isPremultiplied: Bool,
                        destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        let background = channelValues(backgroundColor, Format.ComponentType.self)
        apply(to: destination) {
            switch channelOrdering {
            case .ARGB: return vImageFlatten_ARGB8888ToRGB888($0, $1, background, isPremultiplied, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImageFlatten_RGBA8888ToRGB888($0, $1, background, isPremultiplied, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func premultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImagePremultiplyData_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImagePremultiplyData_RGBA8888($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func unpremultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImageUnpremultiplyData_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImageUnpremultiplyData_RGBA8888($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImagePermuteChannels_ARGB16U($0, $1, channelValues(permuteMap, UInt8.self), vImage_Flags(kvImageNoFlags)) }
    }

    public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.Planar16U>) {
        apply(to: destination) { vImageExtractChannel_ARGB16U($0, $1, channelIndex, vImage_Flags(kvImageNoFlags)) }
    }

    public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_ARGB_16U, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageOverwriteChannelsWithPixel_ARGB16U(channelValues(pixel, Format.ComponentType.self), $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags))
        }
    }

    public func premultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImagePremultiplyData_ARGB16U($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImagePremultiplyData_RGBA16U($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func unpremultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImageUnpremultiplyData_ARGB16U($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImageUnpremultiplyData_RGBA16U($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImagePermuteChannels_ARGB16F($0, $1, channelValues(permuteMap, UInt8.self), vImage_Flags(kvImageNoFlags)) }
    }

    /// The channels are RGBA.
    public func premultiply() {
        apply(to: self) { vImagePremultiplyData_RGBA16F($0, $1, vImage_Flags(kvImageNoFlags)) }
    }

    /// The channels are RGBA.
    public func unpremultiply() {
        apply(to: self) { vImageUnpremultiplyData_RGBA16F($0, $1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func permuteChannels(to permuteMap: (UInt8, UInt8, UInt8, UInt8), destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImagePermuteChannels_ARGBFFFF($0, $1, channelValues(permuteMap, UInt8.self), vImage_Flags(kvImageNoFlags)) }
    }

    public func extractChannel(at channelIndex: Int, destination: vImage.PixelBuffer<vImage.PlanarF>) {
        apply(to: destination) { vImageExtractChannel_ARGBFFFF($0, $1, channelIndex, vImage_Flags(kvImageNoFlags)) }
    }

    public func overwriteChannels(_ channels: [UInt8], withPixel pixel: Pixel_FFFF, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageOverwriteChannelsWithPixel_ARGBFFFF(channelValues(pixel, Format.ComponentType.self), $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags))
        }
    }

    public func overwriteChannels(_ channels: [UInt8], withScalar scalar: Pixel_F, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageOverwriteChannelsWithScalar_ARGBFFFF(scalar, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
    }

    public func overwriteChannels(_ channels: [UInt8], withPlanarBuffer buffer: vImage.PixelBuffer<vImage.PlanarF>,
                                  destination: vImage.PixelBuffer<Format>) {
        buffer.withUnsafePointerToVImageBuffer { values in
            apply(to: destination) { vImageOverwriteChannels_ARGBFFFF(values, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
        }
    }

    public func overwriteChannels(_ channels: [UInt8], withInterleavedBuffer buffer: vImage.PixelBuffer<Format>,
                                  destination: vImage.PixelBuffer<Format>) {
        buffer.withUnsafePointerToVImageBuffer { values in
            apply(to: destination) { vImageSelectChannels_ARGBFFFF(values, $0, $1, copyMask(channels), vImage_Flags(kvImageNoFlags)) }
        }
    }

    /// Composites the image over an opaque background and drops the alpha channel.
    public func flatten(channelOrdering: vImage.ChannelOrdering, backgroundColor: Pixel_FFFF, isPremultiplied: Bool,
                        destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        let background = channelValues(backgroundColor, Format.ComponentType.self)
        apply(to: destination) {
            switch channelOrdering {
            case .ARGB: return vImageFlatten_ARGBFFFFToRGBFFF($0, $1, background, isPremultiplied, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImageFlatten_RGBAFFFFToRGBFFF($0, $1, background, isPremultiplied, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func premultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImagePremultiplyData_ARGBFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImagePremultiplyData_RGBAFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func unpremultiply(channelOrdering: vImage.ChannelOrdering) {
        apply(to: self) {
            switch channelOrdering {
            case .ARGB: return vImageUnpremultiplyData_ARGBFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            case .RGBA: return vImageUnpremultiplyData_RGBAFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }
}
