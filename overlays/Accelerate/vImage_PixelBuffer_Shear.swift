// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: shearing.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_8? = Pixel_8(0), destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_Planar8($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_Planar8($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    public func shear(direction: vImage.ShearDirection, translate: Float, slope: Float, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_16U? = Pixel_16U(0), destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShear_Planar16U($0, $1, 0, 0, translate, slope, resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShear_Planar16U($0, $1, 0, 0, translate, slope, resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_16F? = Pixel_16F(0), useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_Planar16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_Planar16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_F? = Pixel_F(0), destination: vImage.PixelBuffer<Format>) {
        let color = backgroundColor ?? 0, flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_PlanarF($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_PlanarF($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
    public func shear(direction: vImage.ShearDirection, translate: Float, slope: Float, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_88? = (0, 0), destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0), Pixel_8.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShear_CbCr8($0, $1, 0, 0, translate, slope, resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShear_CbCr8($0, $1, 0, 0, translate, slope, resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_8888? = (0, 0, 0, 0), destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_8.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_ARGB8888($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_ARGB8888($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux2 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_16U16U? = (0, 0), destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0), Pixel_16U.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_CbCr16U($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_CbCr16U($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_ARGB_16U? = (0, 0, 0, 0), destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_16U.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_ARGB16U($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_ARGB16U($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx2 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_16F16F? = (0, 0), useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0), Pixel_16F.self), flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_CbCr16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_CbCr16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_ARGB_16F? = (0, 0, 0, 0), useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_16F.self), flags = backgroundFlags(backgroundColor != nil, useFloat16Accumulator)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_ARGB16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_ARGB16F($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func shear<T: BinaryFloatingPoint>(direction: vImage.ShearDirection, translate: T, slope: T, resamplingFilter: ResamplingFilter,
                      backgroundColor: Pixel_FFFF? = (0, 0, 0, 0), destination: vImage.PixelBuffer<Format>) {
        let color = channelValues(backgroundColor ?? (0, 0, 0, 0), Pixel_F.self), flags = backgroundFlags(backgroundColor != nil)
        apply(to: destination) {
            switch direction {
            case .horizontal: return vImageHorizontalShearD_ARGBFFFF($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            case .vertical: return vImageVerticalShearD_ARGBFFFF($0, $1, 0, 0, Double(translate), Double(slope), resamplingFilter, color, flags)
            }
        }
    }
}
