// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: perspective transforms.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage_PerpsectiveTransform {
    public typealias QuadrilateralPoints = (CGPoint, CGPoint, CGPoint, CGPoint)

    public enum Interpolation {
        case nearest, linear

        fileprivate var value: vImage_WarpInterpolation {
            vImage_WarpInterpolation(self == .nearest ? kvImageInterpolationNearest : kvImageInterpolationLinear)
        }
    }

    /// nil when no transform maps the source points to the destination points.
    public init?(source: QuadrilateralPoints, destination: QuadrilateralPoints) {
        self.init()
        func floats(_ points: QuadrilateralPoints) -> [(Float, Float)] {
            [points.0, points.1, points.2, points.3].map { (Float($0.x), Float($0.y)) }
        }
        guard vImageGetPerspectiveWarp(floats(source), floats(destination), &self, vImage_Flags(kvImageNoFlags)) == kvImageNoError else { return nil }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_8, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform
        apply(to: destination) {
            vImagePerspectiveWarp_Planar8($0, $1, nil, &matrix, interpolation.value, backgroundColor, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_16U, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform
        apply(to: destination) {
            vImagePerspectiveWarp_Planar16U($0, $1, nil, &matrix, interpolation.value, backgroundColor, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_16F, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform
        apply(to: destination) {
            vImagePerspectiveWarp_Planar16F($0, $1, nil, &matrix, interpolation.value, backgroundColor, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_8888, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform, color = channelValues(backgroundColor, Format.ComponentType.self)
        apply(to: destination) {
            vImagePerspectiveWarp_ARGB8888($0, $1, nil, &matrix, interpolation.value, &color, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_ARGB_16U, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform, color = channelValues(backgroundColor, Format.ComponentType.self)
        apply(to: destination) {
            vImagePerspectiveWarp_ARGB16U($0, $1, nil, &matrix, interpolation.value, &color, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func transform(_ transform: vImage_PerpsectiveTransform, interpolation: vImage_PerpsectiveTransform.Interpolation,
                          backgroundColor: Pixel_ARGB_16F, destination: vImage.PixelBuffer<Format>) {
        var matrix = transform, color = channelValues(backgroundColor, Pixel_16F.self)
        apply(to: destination) {
            vImagePerspectiveWarp_ARGB16F($0, $1, nil, &matrix, interpolation.value, &color, vImage_Flags(kvImageBackgroundColorFill))
        }
    }
}
