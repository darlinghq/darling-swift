// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: gamma, piecewise polynomials and lookup tables.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage {
    public enum Gamma {
        case fullPrecision(Float)
        case halfPrecision(Float)
        case fiveOverNineHalfPrecision, nineOverFiveHalfPrecision, fiveOverElevenHalfPrecision, elevenOverFiveHalfPrecision,
             sRGBForwardHalfPrecision, sRGBReverseHalfPrecision, elevenOverNineHalfPrecision, nineOverElevenHalfPrecision,
             bt709ForwardHalfPrecision, bt709ReverseHalfPrecision

        private var parameters: (gamma: Float, type: Int) {
            switch self {
            case .fullPrecision(let gamma): return (gamma, kvImageGamma_UseGammaValue)
            case .halfPrecision(let gamma): return (gamma, kvImageGamma_UseGammaValue_half_precision)
            case .fiveOverNineHalfPrecision: return (0, kvImageGamma_5_over_9_half_precision)
            case .nineOverFiveHalfPrecision: return (0, kvImageGamma_9_over_5_half_precision)
            case .fiveOverElevenHalfPrecision: return (0, kvImageGamma_5_over_11_half_precision)
            case .elevenOverFiveHalfPrecision: return (0, kvImageGamma_11_over_5_half_precision)
            case .sRGBForwardHalfPrecision: return (0, kvImageGamma_sRGB_forward_half_precision)
            case .sRGBReverseHalfPrecision: return (0, kvImageGamma_sRGB_reverse_half_precision)
            case .elevenOverNineHalfPrecision: return (0, kvImageGamma_11_over_9_half_precision)
            case .nineOverElevenHalfPrecision: return (0, kvImageGamma_9_over_11_half_precision)
            case .bt709ForwardHalfPrecision: return (0, kvImageGamma_BT709_forward_half_precision)
            case .bt709ReverseHalfPrecision: return (0, kvImageGamma_BT709_reverse_half_precision)
            }
        }

        fileprivate func withFunction<R>(_ body: (GammaFunction) -> R) -> R {
            let (gamma, type) = parameters
            guard let function = vImageCreateGammaFunction(gamma, Int32(type), vImage_Flags(kvImageNoFlags)) else {
                preconditionFailure("vImage.Gamma: \(self) is not possible")
            }
            defer { vImageDestroyGammaFunction(function) }
            return body(function)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat, Format.ComponentType == Float {
    public func applyGamma(_ gamma: vImage.Gamma, destination: vImage.PixelBuffer<Format>) {
        gamma.withFunction { function in
            applyToAllChannels(destination) { vImageGamma_PlanarF($0, $1, function, $2) }
        }
    }

    public func applyGamma(linearParameters: (scale: Float, bias: Float),
                           exponentialParameters: (scale: Float, preBias: Float, gamma: Float, postBias: Float),
                           boundary: Float, destination: vImage.PixelBuffer<Format>) {
        let exponential = exponentialParameters
        applyToAllChannels(destination) {
            vImagePiecewiseGamma_PlanarF($0, $1, [exponential.scale, exponential.preBias, exponential.postBias], exponential.gamma,
                                         [linearParameters.scale, linearParameters.bias], boundary, $2)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat, Format.ComponentType == UInt8 {
    fileprivate func applyGamma<Intermediate: StaticPixelFormat>(
        _ gamma: vImage.Gamma, through intermediateBuffer: vImage.PixelBuffer<Intermediate>?, to destination: vImage.PixelBuffer<Format>
    ) {
        let intermediate = intermediateBuffer ?? vImage.PixelBuffer<Intermediate>(size: size)
        gamma.withFunction { function in
            applyToAllChannels(intermediate) { vImageGamma_Planar8toPlanarF($0, $1, function, $2) }
        }
        intermediate.applyToAllChannels(destination) { vImageConvert_PlanarFtoPlanar8($0, $1, 1, 0, $2) }
    }

    public func applyGamma(linearParameters: (scale: Float, bias: Float),
                           exponentialParameters: (scale: Float, preBias: Float, gamma: Float, postBias: Float),
                           boundary: Pixel_8, destination: vImage.PixelBuffer<Format>) {
        let exponential = exponentialParameters
        applyToAllChannels(destination) {
            vImagePiecewiseGamma_Planar8($0, $1, [exponential.scale, exponential.preBias, exponential.postBias], exponential.gamma,
                                         [linearParameters.scale, linearParameters.bias], boundary, $2)
        }
    }
}

/// Calls body as the C functions take polynomials: they want 2, 4, 8 ... of them. The last one is repeated for an empty range
/// at the upper end to reach such a number.
/// Values outside the boundaries are clamped, and 8-bit sources stand for 0 ... 1, as on macOS (guest probe G-XM84).
private func withPolynomials(
    _ segments: [[Float]], _ boundaries: [Float],
    _ body: (UnsafeMutablePointer<UnsafePointer<Float>?>, [Float], UInt32, UInt32) -> vImage_Error
) -> vImage_Error {
    guard let last = segments.last, let end = boundaries.last, !last.isEmpty else {
        preconditionFailure("vImage.PixelBuffer.applyPolynomial: there are no coefficients")
    }
    precondition(segments.allSatisfy { $0.count == last.count }, "vImage.PixelBuffer.applyPolynomial: the orders differ")
    precondition(boundaries.count == segments.count + 1, "vImage.PixelBuffer.applyPolynomial: one boundary more than segments is needed")
    var log2 = 0
    while 1 << log2 < segments.count { log2 += 1 }
    let missing = 1 << log2 - segments.count
    let coefficients = (segments + repeatElement(last, count: missing)).flatMap { $0 }
    return coefficients.withUnsafeBufferPointer { values in
        var pointers: [UnsafePointer<Float>?] = (0 ..< 1 << log2).map { values.baseAddress! + $0 * last.count }
        return body(&pointers, boundaries + repeatElement(end, count: missing), UInt32(last.count - 1), UInt32(log2))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    /// The destination of the first step is intermediateBuffer, or a new buffer.
    public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.PlanarF>? = nil,
                           destination: vImage.PixelBuffer<vImage.Planar8>) {
        applyGamma(gamma, through: intermediateBuffer, to: destination)
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.PlanarF>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_Planar8toPlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_8], destination: vImage.PixelBuffer<vImage.Planar8>) {
        precondition(lookupTable.count == 256, "vImage.PixelBuffer.applyLookup: the table must have 256 values")
        apply(to: destination) { vImageTableLookUp_Planar8($0, $1, lookupTable, vImage_Flags(kvImageNoFlags)) }
    }

    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_16U], destination: vImage.PixelBuffer<vImage.Planar16U>) {
        precondition(lookupTable.count == 256, "vImage.PixelBuffer.applyLookup: the table must have 256 values")
        apply(to: destination) { vImageLookupTable_Planar8toPlanar16($0, $1, lookupTable, vImage_Flags(kvImageNoFlags)) }
    }

    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_F], destination: vImage.PixelBuffer<vImage.PlanarF>) {
        precondition(lookupTable.count == 256, "vImage.PixelBuffer.applyLookup: the table must have 256 values")
        apply(to: destination) { vImageLookupTable_Planar8toPlanarF($0, $1, lookupTable, vImage_Flags(kvImageNoFlags)) }
    }

    /// The table is ARGB; alpha is left out.
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_8888], destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        precondition(lookupTable.count == 256, "vImage.PixelBuffer.applyLookup: the table must have 256 values")
        lookupTable.withUnsafeBytes { table in
            apply(to: destination) { vImageLookupTable_Planar8toPlanar24($0, $1, table.baseAddress!.assumingMemoryBound(to: UInt32.self), vImage_Flags(kvImageNoFlags)) }
        }
    }

    /// The table is ARGB; alpha is left out.
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_FFFF], destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        precondition(lookupTable.count == 256, "vImage.PixelBuffer.applyLookup: the table must have 256 values")
        lookupTable.withUnsafeBytes { table in
            apply(to: destination) { vImageLookupTable_Planar8toPlanar96($0, $1, table.baseAddress!.assumingMemoryBound(to: Pixel_FFFF.self), vImage_Flags(kvImageNoFlags)) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<Format>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Planar8>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarFtoPlanar8(source, result, $0, $1, $2, $3, flags) }
        }
    }

    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_8], destination: vImage.PixelBuffer<vImage.Planar8>) {
        precondition(lookupTable.count == 4096, "vImage.PixelBuffer.applyLookup: the table must have 4096 values")
        apply(to: destination) { vImageLookupTable_PlanarFtoPlanar8($0, $1, lookupTable, vImage_Flags(kvImageNoFlags)) }
    }

    /// Interpolates between the values of a table of any size. It covers the source values 0 ... 1, as on macOS (guest probe G-XM82).
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_F], destination: vImage.PixelBuffer<vImage.PlanarF>) {
        apply(to: destination) {
            vImageInterpolatedLookupTable_PlanarF($0, $1, lookupTable, vImagePixelCount(lookupTable.count), 1, 0, vImage_Flags(kvImageNoFlags))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
    /// The destination of the first step is intermediateBuffer, or a new buffer.
    public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx2>? = nil,
                           destination: vImage.PixelBuffer<vImage.Interleaved8x2>) {
        applyGamma(gamma, through: intermediateBuffer, to: destination)
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx2>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_Planar8toPlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x3 {
    /// The destination of the first step is intermediateBuffer, or a new buffer.
    public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx3>? = nil,
                           destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        applyGamma(gamma, through: intermediateBuffer, to: destination)
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_Planar8toPlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// The destination of the first step is intermediateBuffer, or a new buffer.
    public func applyGamma(_ gamma: vImage.Gamma, intermediateBuffer: vImage.PixelBuffer<vImage.InterleavedFx4>? = nil,
                           destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        applyGamma(gamma, through: intermediateBuffer, to: destination)
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_Planar8toPlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    /// A channel without a table is copied. The tables are in the order of the channels.
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(alphaTable: [Pixel_8]?, redTable: [Pixel_8]?, greenTable: [Pixel_8]?, blueTable: [Pixel_8]?,
                            destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        precondition([alphaTable, redTable, greenTable, blueTable].allSatisfy { ($0?.count ?? 256) == 256 },
                     "vImage.PixelBuffer.applyLookup: the tables must have 256 values")
        apply(to: destination) { vImageTableLookUp_ARGB8888($0, $1, alphaTable, redTable, greenTable, blueTable, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx2 {
    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<Format>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x2>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarFtoPlanar8(source, result, $0, $1, $2, $3, flags) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx3 {
    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<Format>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarFtoPlanar8(source, result, $0, $1, $2, $3, flags) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<Format>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarF(source, result, $0, $1, $2, $3, flags) }
        }
    }

    public func applyPolynomial(coefficientSegments: [[Float]], boundaries: [Float], destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        applyToAllChannels(destination) { source, result, flags in
            withPolynomials(coefficientSegments, boundaries) { vImagePiecewisePolynomial_PlanarFtoPlanar8(source, result, $0, $1, $2, $3, flags) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar16U {
    /// This differs from the documentation on purpose: it asks for 256 values, but the C function reads one for each of the
    /// 65536 source values.
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public func applyLookup(_ lookupTable: [Pixel_16U], destination: vImage.PixelBuffer<vImage.Planar16U>) {
        precondition(lookupTable.count == 65536, "vImage.PixelBuffer.applyLookup: the table must have 65536 values")
        apply(to: destination) { vImageLookupTable_Planar16($0, $1, lookupTable, vImage_Flags(kvImageNoFlags)) }
    }
}
