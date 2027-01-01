// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: convolution with separable kernels.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// The background color is a 16-bit value.
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_16U>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageSepConvolve_Planar8($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == UInt8 {
    /// The background color is a 16-bit value.
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_16U>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) {
            vImageSepConvolve_Planar8($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags)
        }
    }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageSepConvolve_ARGB8888($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.channels(Pixel_8.self), edgeMode.vImageFlags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_F>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageSepConvolve_PlanarF($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == Float {
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_F>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) {
            vImageSepConvolve_PlanarF($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func separableConvolve(horizontalKernel: [Float], verticalKernel: [Float], bias: Float = 0,
                                  edgeMode: vImage.EdgeMode<Pixel_16F>, useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageSepConvolve_Planar16F($0, $1, nil, 0, 0, horizontalKernel, UInt32(horizontalKernel.count),
                                 verticalKernel, UInt32(verticalKernel.count), bias, edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags | accumulatorFlags(useFloat16Accumulator))
        }
    }
}
