// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: convolution.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

typealias BufferOperation = (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>) -> vImage_Error

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat {
    /// Calls a C function for each plane.
    func applyToPlanes(of destination: vImage.PixelBuffer<Format>, _ operation: BufferOperation, _ name: StaticString = #function) {
        withUnsafeVImageBuffers { sources in
            destination.withUnsafeVImageBuffers { results in
                for (var source, var result) in zip(sources, results) { vImage.check(operation(&source, &result), name) }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.EdgeMode {
    /// The background color as the C functions take it for pixels with four channels.
    func channels<Channel: ExpressibleByIntegerLiteral>(_: Channel.Type) -> [Channel] {
        backgroundColor.map { channelValues($0, Channel.self) } ?? [0, 0, 0, 0]
    }
}

func accumulatorFlags(_ useFloat16Accumulator: Bool) -> vImage_Flags {
    vImage_Flags(useFloat16Accumulator ? kvImageUseFP16Accumulator : kvImageNoFlags)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.ConvolutionKernel2D where ComponentType == Int16 {
    fileprivate var sum: Int32 { values.reduce(0) { $0 + Int32($1) } }
}

// GUESS: a kernel with a sum of 0 and a divisor of nil is divided by 1, as the C functions do it for a divisor of 0.
// As on macOS (guest probe G-XM82), a bias of nil selects the C function without a bias, which rounds; with a bias, even of 0, the result is cut off.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func convolution(_ kernel: vImage.ConvolutionKernel2D<Int16>, _ divisor: Int32?, _ bias: Int32?,
                         _ edgeMode: vImage.EdgeMode<Pixel_8>) -> BufferOperation {
    let divisor = divisor ?? kernel.sum, height = UInt32(kernel.height), width = UInt32(kernel.width), color = edgeMode.backgroundColor ?? 0
    return {
        guard let bias = bias else { return vImageConvolve_Planar8($0, $1, nil, 0, 0, kernel.values, height, width, divisor, color, edgeMode.vImageFlags) }
        return vImageConvolveWithBias_Planar8($0, $1, nil, 0, 0, kernel.values, height, width, divisor, bias, color, edgeMode.vImageFlags)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func convolution(_ kernel: vImage.ConvolutionKernel2D<Int16>, _ divisor: Int32?, _ bias: Int32?,
                         _ edgeMode: vImage.EdgeMode<Pixel_8888>) -> BufferOperation {
    let divisor = divisor ?? kernel.sum, height = UInt32(kernel.height), width = UInt32(kernel.width), color = edgeMode.channels(Pixel_8.self)
    return {
        guard let bias = bias else { return vImageConvolve_ARGB8888($0, $1, nil, 0, 0, kernel.values, height, width, divisor, color, edgeMode.vImageFlags) }
        return vImageConvolveWithBias_ARGB8888($0, $1, nil, 0, 0, kernel.values, height, width, divisor, bias, color, edgeMode.vImageFlags)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func convolution(_ kernel: vImage.ConvolutionKernel2D<Float>, _ bias: Float?, _ edgeMode: vImage.EdgeMode<Pixel_F>) -> BufferOperation {
    { vImageConvolveWithBias_PlanarF($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0,
      edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func box(_ size: vImage.Size, _ edgeMode: vImage.EdgeMode<Pixel_8>) -> BufferOperation {
    { vImageBoxConvolve_Planar8($0, $1, nil, 0, 0, UInt32(size.height | 1), UInt32(size.width | 1), edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func tent(_ size: vImage.Size, _ edgeMode: vImage.EdgeMode<Pixel_8>) -> BufferOperation {
    { vImageTentConvolve_Planar8($0, $1, nil, 0, 0, UInt32(size.height | 1), UInt32(size.width | 1), edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Int16>, divisor: Int32?, bias: Int32? = nil, edgeMode: vImage.EdgeMode<Pixel_8>,
                         destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, convolution(kernel, divisor, bias, edgeMode))
    }

    /// An even width or height stands for the next odd number.
    public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, box(kernelSize, edgeMode))
    }

    /// An even width or height stands for the next odd number.
    public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, tent(kernelSize, edgeMode))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == UInt8 {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Int16>, divisor: Int32?, bias: Int32? = nil, edgeMode: vImage.EdgeMode<Pixel_8>,
                         destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, convolution(kernel, divisor, bias, edgeMode))
    }

    /// An even width or height stands for the next odd number.
    public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, box(kernelSize, edgeMode))
    }

    /// An even width or height stands for the next odd number.
    public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8>, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, tent(kernelSize, edgeMode))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Int16>, divisor: Int32?, bias: Int32? = nil, edgeMode: vImage.EdgeMode<Pixel_8888>,
                         destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, convolution(kernel, divisor, bias, edgeMode))
    }

    /// The kernels are those of the first to the last channel; divisors of nil stand for their sums. Not copied from macOS (guest
    /// probe G-XM84): with divisors of 1, 1, 1 and 2 it divides the last channel by 1. Its C function uses the divisor
    /// of each channel (guest probe G-XM55), as here.
    public func convolve(with kernels: (vImage.ConvolutionKernel2D<Int16>, vImage.ConvolutionKernel2D<Int16>,
                                        vImage.ConvolutionKernel2D<Int16>, vImage.ConvolutionKernel2D<Int16>),
                         divisors: (Int32, Int32, Int32, Int32)?, biases: (Int32, Int32, Int32, Int32) = (0, 0, 0, 0),
                         edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) {
        let first = kernels.0, all = [first, kernels.1, kernels.2, kernels.3]
        precondition(all.allSatisfy { $0.width == first.width && $0.height == first.height },
                     "vImage.PixelBuffer.convolve: the kernels have different sizes")
        all.flatMap { $0.values }.withUnsafeBufferPointer { values in
            var pointers: [UnsafePointer<Int16>?] = (0 ..< 4).map { values.baseAddress! + $0 * first.values.count }
            apply(to: destination) {
                vImageConvolveMultiKernel_ARGB8888($0, $1, nil, 0, 0, &pointers, UInt32(first.height), UInt32(first.width),
                    divisors.map { channelValues($0, Int32.self) } ?? all.map { $0.sum }, channelValues(biases, Int32.self),
                    edgeMode.channels(Pixel_8.self), edgeMode.vImageFlags)
            }
        }
    }

    @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_8888>,
                         destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageConvolveFloatKernel_ARGB8888($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0,
                edgeMode.channels(Pixel_8.self), edgeMode.vImageFlags)
        }
    }

    /// An even width or height stands for the next odd number.
    public func boxConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageBoxConvolve_ARGB8888($0, $1, nil, 0, 0, UInt32(kernelSize.height | 1), UInt32(kernelSize.width | 1),
                                        edgeMode.channels(Pixel_8.self), edgeMode.vImageFlags)
        }
    }

    /// An even width or height stands for the next odd number.
    public func tentConvolve(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageTentConvolve_ARGB8888($0, $1, nil, 0, 0, UInt32(kernelSize.height | 1), UInt32(kernelSize.width | 1),
                                        edgeMode.channels(Pixel_8.self), edgeMode.vImageFlags)
        }
    }

    public func boxConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>) -> vImage.PixelBuffer<Format> {
        let result = vImage.PixelBuffer<Format>(size: size)
        boxConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: result)
        return result
    }

    public func tentConvolved(kernelSize: vImage.Size, edgeMode: vImage.EdgeMode<Pixel_8888>) -> vImage.PixelBuffer<Format> {
        let result = vImage.PixelBuffer<Format>(size: size)
        tentConvolve(kernelSize: kernelSize, edgeMode: edgeMode, destination: result)
        return result
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_F>,
                         destination: vImage.PixelBuffer<Format>) {
        apply(to: destination, convolution(kernel, bias, edgeMode))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == Float {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_F>,
                         destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination, convolution(kernel, bias, edgeMode))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_FFFF>,
                         destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageConvolveWithBias_ARGBFFFF($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0,
                edgeMode.channels(Pixel_F.self), edgeMode.vImageFlags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16F {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_16F>,
                         useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageConvolveWithBias_Planar16F($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0,
                edgeMode.backgroundColor ?? 0, edgeMode.vImageFlags | accumulatorFlags(useFloat16Accumulator))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    public func convolve(with kernel: vImage.ConvolutionKernel2D<Float>, bias: Float? = nil, edgeMode: vImage.EdgeMode<Pixel_ARGB_16F>,
                         useFloat16Accumulator: Bool = false, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) {
            vImageConvolveWithBias_ARGB16F($0, $1, nil, 0, 0, kernel.values, UInt32(kernel.height), UInt32(kernel.width), bias ?? 0,
                edgeMode.channels(Pixel_16F.self), edgeMode.vImageFlags | accumulatorFlags(useFloat16Accumulator))
        }
    }
}
