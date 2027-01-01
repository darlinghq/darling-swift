// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: rotation.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

extension vImage.Rotation {
    fileprivate enum Turn {
        case quarters(UInt8)
        case radians(Float)
    }

    /// Positive angles turn counterclockwise, as on macOS (guest probe G-XM82).
    fileprivate var turn: Turn {
        switch self {
        case .angleInDegrees(let angle): return .radians(angle * .pi / 180)
        case .angleInRadians(let angle): return .radians(angle)
        case .clockwise0Degrees, .counterClockwise0Degrees: return .quarters(UInt8(kRotate0DegreesClockwise))
        case .clockwise90Degrees, .counterClockwise270Degrees: return .quarters(UInt8(kRotate90DegreesClockwise))
        case .clockwise180Degrees, .counterClockwise180Degrees: return .quarters(UInt8(kRotate180DegreesClockwise))
        case .clockwise270Degrees, .counterClockwise90Degrees: return .quarters(UInt8(kRotate270DegreesClockwise))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_8? = Pixel_8(0),
                       destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_Planar8($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_Planar8($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_16F? = Pixel_16F(0), useFloat16Accumulator: Bool = false,
                       destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_Planar16F($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_Planar16F($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_F? = Pixel_F(0),
                       destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_PlanarF($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_PlanarF($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_8888? = (0, 0, 0, 0),
                       destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_8.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_ARGB8888($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_ARGB8888($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_ARGB_16U? = (0, 0, 0, 0),
                       destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_16U.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_ARGB16U($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_ARGB16U($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx2 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_16F16F? = (0, 0), useFloat16Accumulator: Bool = false,
                       destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0), Pixel_16F.self), flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_CbCr16F($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_CbCr16F($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_ARGB_16F? = (0, 0, 0, 0), useFloat16Accumulator: Bool = false,
                       destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_16F.self), flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_ARGB16F($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_ARGB16F($0, $1, nil, angle, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    /// nil for backgroundColor extends the edge; quarter turns ignore that and fill with 0, as the C functions do.
    public func rotate(_ rotation: vImage.Rotation, backgroundColor: Pixel_FFFF? = (0, 0, 0, 0),
                       destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_F.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch rotation.turn {
            case .quarters(let count): return vImageRotate90_ARGBFFFF($0, $1, count, color, flags)
            case .radians(let angle): return vImageRotate_ARGBFFFF($0, $1, nil, angle, color, flags)
            }
        }
    }
}
