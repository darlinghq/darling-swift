// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: reflection, scaling and affine transforms.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics

/// Without a background colour the edges are extended.
func backgroundFlags(_ hasColor: Bool, _ useFloat16Accumulator: Bool = false) -> vImage_Flags {
    vImage_Flags(hasColor ? kvImageBackgroundColorFill : kvImageEdgeExtend)
        | vImage_Flags(useFloat16Accumulator ? kvImageUseFP16Accumulator : kvImageNoFlags)
}

extension CGAffineTransform {
    fileprivate var doubles: vImage_AffineTransform_Double {
        vImage_AffineTransform_Double(a: Double(a), b: Double(b), c: Double(c), d: Double(d), tx: Double(tx), ty: Double(ty))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_Planar8($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_Planar8($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_Planar8($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_8? = Pixel_8(0),
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_Planar8($0, $1, nil, &matrix, backgroundColor ?? 0,
                                      backgroundFlags(backgroundColor != nil))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_Planar16U($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_Planar16F($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_Planar16F($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        let flags = vImage_Flags(useFloat16Accumulator ? kvImageUseFP16Accumulator : kvImageNoFlags)
        apply(to: destination) { vImageScale_Planar16F($0, $1, nil, flags) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_16F? = Pixel_16F(0), useFloat16Accumulator: Bool = false,
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_Planar16F($0, $1, nil, &matrix, backgroundColor ?? 0,
                                        backgroundFlags(backgroundColor != nil, useFloat16Accumulator))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_PlanarF($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_PlanarF($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_PlanarF($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_F? = Pixel_F(0),
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_PlanarF($0, $1, nil, &matrix, backgroundColor ?? 0,
                                      backgroundFlags(backgroundColor != nil))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_CbCr8($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_ARGB8888($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_8888? = (0, 0, 0, 0),
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_ARGB8888($0, $1, nil, &matrix, channelValues(backgroundColor ?? (0, 0, 0, 0), Format.ComponentType.self),
                                       backgroundFlags(backgroundColor != nil))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux2 {
    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_CbCr16U($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_ARGB16U($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_ARGB16U($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_ARGB16U($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_ARGB_16U? = (0, 0, 0, 0),
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_ARGB16U($0, $1, nil, &matrix, channelValues(backgroundColor ?? (0, 0, 0, 0), Format.ComponentType.self),
                                      backgroundFlags(backgroundColor != nil))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx2 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_CbCr16F($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_CbCr16F($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        let flags = vImage_Flags(useFloat16Accumulator ? kvImageUseFP16Accumulator : kvImageNoFlags)
        apply(to: destination) { vImageScale_CbCr16F($0, $1, nil, flags) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_16F16F? = (0, 0), useFloat16Accumulator: Bool = false,
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_CbCr16F($0, $1, nil, &matrix, channelValues(backgroundColor ?? (0, 0), Pixel_16F.self),
                                      backgroundFlags(backgroundColor != nil, useFloat16Accumulator))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_ARGB16F($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_ARGB16F($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(useFloat16Accumulator: Bool, destination: vImage.PixelBuffer<Format>) {
        let flags = vImage_Flags(useFloat16Accumulator ? kvImageUseFP16Accumulator : kvImageNoFlags)
        apply(to: destination) { vImageScale_ARGB16F($0, $1, nil, flags) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_ARGB_16F? = (0, 0, 0, 0), useFloat16Accumulator: Bool = false,
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_ARGB16F($0, $1, nil, &matrix, channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_16F.self),
                                      backgroundFlags(backgroundColor != nil, useFloat16Accumulator))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func reflect(over axis: vImage.ReflectionAxis, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            switch axis {
            case .horizontal: return vImageHorizontalReflect_ARGBFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            case .vertical: return vImageVerticalReflect_ARGBFFFF($0, $1, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func scale(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageScale_ARGBFFFF($0, $1, nil, vImage_Flags(kvImageNoFlags)) }
    }

    public func transform(_ transform: CGAffineTransform, backgroundColor: Pixel_FFFF? = (0, 0, 0, 0),
                          destination: vImage.PixelBuffer<Format>) {
        var matrix = transform.doubles
        apply(to: destination) {
            vImageAffineWarpD_ARGBFFFF($0, $1, nil, &matrix, channelValues(backgroundColor ?? (0, 0, 0, 0), Format.ComponentType.self),
                                       backgroundFlags(backgroundColor != nil))
        }
    }
}
