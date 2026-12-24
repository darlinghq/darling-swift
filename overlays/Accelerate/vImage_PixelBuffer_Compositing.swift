// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: compositing, blending and flood fill.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// Calls a C function with topLayer, self as the bottom layer, and destination.
    fileprivate func composite(
        _ topLayer: vImage.PixelBuffer<Format>, _ destination: vImage.PixelBuffer<Format>, _ name: StaticString = #function,
        _ function: (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>, vImage_Flags) -> vImage_Error
    ) {
        topLayer.withUnsafePointerToVImageBuffer { top in
            apply(to: destination, { function(top, $0, $1, vImage_Flags(kvImageNoFlags)) }, name)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// Alpha is the first channel.
    public func alphaComposite(_ compositeMode: vImage.CompositeMode<Pixel_8>, topLayer: vImage.PixelBuffer<Format>,
                               destination: vImage.PixelBuffer<Format>) {
        composite(topLayer, destination) { top, bottom, result, flags in
            switch compositeMode {
            case .premultiplied: return vImagePremultipliedAlphaBlend_ARGB8888(top, bottom, result, flags)
            case .nonpremultiplied: return vImageAlphaBlend_ARGB8888(top, bottom, result, flags)
            case .premultipliedWithConstantAlpha(let alpha):
                return vImagePremultipliedConstAlphaBlend_ARGB8888(top, alpha, bottom, result, flags)
            case .nonpremultipliedToPremultiplied:
                return vImageAlphaBlend_NonpremultipliedToPremultiplied_ARGB8888(top, bottom, result, flags)
            }
        }
    }

    /// Alpha is the last channel.
    public func premultipliedAlphaBlend(_ blendMode: vImage.BlendMode, topLayer: vImage.PixelBuffer<Format>,
                                        destination: vImage.PixelBuffer<Format>) {
        composite(topLayer, destination) { top, bottom, result, flags in
            switch blendMode {
            case .darken: return vImagePremultipliedAlphaBlendDarken_RGBA8888(top, bottom, result, flags)
            case .lighten: return vImagePremultipliedAlphaBlendLighten_RGBA8888(top, bottom, result, flags)
            case .multiply: return vImagePremultipliedAlphaBlendMultiply_RGBA8888(top, bottom, result, flags)
            case .screen: return vImagePremultipliedAlphaBlendScreen_RGBA8888(top, bottom, result, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    /// Alpha is the first channel.
    public func alphaComposite(_ compositeMode: vImage.CompositeMode<Pixel_F>, topLayer: vImage.PixelBuffer<Format>,
                               destination: vImage.PixelBuffer<Format>) {
        composite(topLayer, destination) { top, bottom, result, flags in
            switch compositeMode {
            case .premultiplied: return vImagePremultipliedAlphaBlend_ARGBFFFF(top, bottom, result, flags)
            case .nonpremultiplied: return vImageAlphaBlend_ARGBFFFF(top, bottom, result, flags)
            case .premultipliedWithConstantAlpha(let alpha):
                return vImagePremultipliedConstAlphaBlend_ARGBFFFF(top, alpha, bottom, result, flags)
            case .nonpremultipliedToPremultiplied:
                return vImageAlphaBlend_NonpremultipliedToPremultiplied_ARGBFFFF(top, bottom, result, flags)
            }
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage {
    /// The neighbors that a flood fill goes on to. The raw value is their number, as the C functions take it.
    public enum FloodFillConnectivity: Int32 {
        case edges = 4
        case edgesAndCorners = 8
    }
}

private func pixel(of seed: CGPoint) -> (vImagePixelCount, vImagePixelCount) {
    guard let x = vImagePixelCount(exactly: seed.x), let y = vImagePixelCount(exactly: seed.y) else {
        preconditionFailure("vImage.PixelBuffer.floodFill: the seed \(seed) is not a pixel")
    }
    return (x, y)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// Replaces the pixels that are connected with seed and have its value. A seed outside the image changes nothing; one that
    /// is negative or between pixels is an error, as on macOS (guest probe G-XM82).
    public func floodFill(from seed: CGPoint, newColor: Pixel_8, connectivity: vImage.FloodFillConnectivity) {
        let (x, y) = pixel(of: seed)
        withUnsafePointerToVImageBuffer {
            vImage.check(vImageFloodFill_Planar8($0, nil, x, y, newColor,
                                            connectivity.rawValue, vImage_Flags(kvImageNoFlags)))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    /// Replaces the pixels that are connected with seed and have its value. A seed outside the image changes nothing; one that
    /// is negative or between pixels is an error, as on macOS (guest probe G-XM82).
    public func floodFill(from seed: CGPoint, newColor: Pixel_16U, connectivity: vImage.FloodFillConnectivity) {
        let (x, y) = pixel(of: seed)
        withUnsafePointerToVImageBuffer {
            vImage.check(vImageFloodFill_Planar16U($0, nil, x, y, newColor,
                                            connectivity.rawValue, vImage_Flags(kvImageNoFlags)))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// Replaces the pixels that are connected with seed and have its value. A seed outside the image changes nothing; one that
    /// is negative or between pixels is an error, as on macOS (guest probe G-XM82).
    public func floodFill(from seed: CGPoint, newColor: Pixel_8888, connectivity: vImage.FloodFillConnectivity) {
        let (x, y) = pixel(of: seed)
        var newColor = channelValues(newColor, Pixel_8.self)
        withUnsafePointerToVImageBuffer {
            vImage.check(vImageFloodFill_ARGB8888($0, nil, x, y, &newColor,
                                            connectivity.rawValue, vImage_Flags(kvImageNoFlags)))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    /// Replaces the pixels that are connected with seed and have its value. A seed outside the image changes nothing; one that
    /// is negative or between pixels is an error, as on macOS (guest probe G-XM82).
    public func floodFill(from seed: CGPoint, newColor: Pixel_ARGB_16U, connectivity: vImage.FloodFillConnectivity) {
        let (x, y) = pixel(of: seed)
        var newColor = channelValues(newColor, Pixel_16U.self)
        withUnsafePointerToVImageBuffer {
            vImage.check(vImageFloodFill_ARGB16U($0, nil, x, y, &newColor,
                                            connectivity.rawValue, vImage_Flags(kvImageNoFlags)))
        }
    }
}
