// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: morphology.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

private typealias ElementFunction<T> = (
    UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>, vImagePixelCount, vImagePixelCount, UnsafePointer<T>,
    vImagePixelCount, vImagePixelCount, vImage_Flags
) -> vImage_Error
private typealias SizeFunction = (
    UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>, UnsafeMutableRawPointer?, vImagePixelCount, vImagePixelCount,
    vImagePixelCount, vImagePixelCount, vImage_Flags
) -> vImage_Error

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.MorphologyOperation {
    fileprivate func operation(erode: @escaping ElementFunction<ComponentType>, dilate: @escaping ElementFunction<ComponentType>,
                               minimize: @escaping SizeFunction, maximize: @escaping SizeFunction) -> BufferOperation {
        let flags = vImage_Flags(kvImageNoFlags)
        return { source, result in
            switch self {
            case .erode(let element): return erode(source, result, 0, 0, element.values, element.height, element.width, flags)
            case .dilate(let element): return dilate(source, result, 0, 0, element.values, element.height, element.width, flags)
            case .minimize: return minimize(source, result, nil, 0, 0, self.height, self.width, flags)
            case .maximize: return maximize(source, result, nil, 0, 0, self.height, self.width, flags)
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, operation.operation(erode: vImageErode_Planar8, dilate: vImageDilate_Planar8,
            minimize: vImageMin_Planar8, maximize: vImageMax_Planar8))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Pixel_F>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, operation.operation(erode: vImageErode_PlanarF, dilate: vImageDilate_PlanarF,
            minimize: vImageMin_PlanarF, maximize: vImageMax_PlanarF))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, operation.operation(erode: vImageErode_ARGB8888, dilate: vImageDilate_ARGB8888,
            minimize: vImageMin_ARGB8888, maximize: vImageMax_ARGB8888))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Pixel_F>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, operation.operation(erode: vImageErode_ARGBFFFF, dilate: vImageDilate_ARGBFFFF,
            minimize: vImageMin_ARGBFFFF, maximize: vImageMax_ARGBFFFF))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == UInt8, Format.PlanarPixelFormat.ComponentType == UInt8 {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Format.ComponentType>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, operation.operation(erode: vImageErode_Planar8, dilate: vImageDilate_Planar8,
            minimize: vImageMin_Planar8, maximize: vImageMax_Planar8))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == Float, Format.PlanarPixelFormat.ComponentType == Float {
    /// self and destination must not share memory; the width and height of the kernel must be odd.
    public func applyMorphology(operation: vImage.MorphologyOperation<Format.ComponentType>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, operation.operation(erode: vImageErode_PlanarF, dilate: vImageDilate_PlanarF,
            minimize: vImageMin_PlanarF, maximize: vImageMax_PlanarF))
    }
}
