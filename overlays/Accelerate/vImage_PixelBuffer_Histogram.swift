// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: histograms.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: PixelFormat, Format.ComponentType == UInt8 {
    public typealias Histogram888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
    public typealias Histogram8888 = ([vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: PixelFormat, Format.ComponentType == Float {
    public typealias HistogramFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
    public typealias HistogramFFFF = (binCount: Int, [vImagePixelCount], [vImagePixelCount], [vImagePixelCount], [vImagePixelCount])
}

/// The histograms that body writes through pointers to their first bins.
private func makeHistograms(
    _ channelCount: Int, _ binCount: Int, _ name: StaticString = #function,
    _ body: (UnsafeMutablePointer<UnsafeMutablePointer<vImagePixelCount>?>) -> vImage_Error
) -> [[vImagePixelCount]] {
    precondition(binCount > 0, "vImage.PixelBuffer.\(name): binCount must be positive")
    var bins = [vImagePixelCount](repeating: 0, count: channelCount * binCount)
    bins.withUnsafeMutableBufferPointer { bins in
        var pointers: [UnsafeMutablePointer<vImagePixelCount>?] = (0 ..< channelCount).map { bins.baseAddress! + $0 * binCount }
        vImage.check(body(&pointers), name)
    }
    return (0 ..< channelCount).map { Array(bins[$0 * binCount ..< ($0 + 1) * binCount]) }
}

/// Calls body with pointers to the first bins of the histograms.
private func withHistograms(_ histograms: [[vImagePixelCount]], _ binCount: Int, _ name: StaticString = #function,
                            _ body: (UnsafeMutablePointer<UnsafePointer<vImagePixelCount>?>) -> vImage_Error) {
    precondition(binCount > 0 && histograms.allSatisfy { $0.count == binCount },
                 "vImage.PixelBuffer.\(name): a histogram does not have \(binCount) bins")
    histograms.flatMap { $0 }.withUnsafeBufferPointer { bins in
        var pointers: [UnsafePointer<vImagePixelCount>?] = histograms.indices.map { bins.baseAddress! + $0 * binCount }
        vImage.check(body(&pointers), name)
    }
}

/// Calls body for each plane until one fails.
private func forEachPlane(_ planes: [vImage_Buffer], _ body: (UnsafePointer<vImage_Buffer>, Int) -> vImage_Error) -> vImage_Error {
    for (index, var plane) in planes.enumerated() {
        let error = body(&plane, index)
        if error != kvImageNoError { return error }
    }
    return vImage_Error(kvImageNoError)
}

// The bins of a floating-point histogram cover the values 0 ... 1; the first and the last also count those outside, as on
// macOS (guest probe G-XM82).

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func histogram() -> vImage.PixelBuffer<Format>.Histogram8888 {
        let channels = withUnsafePointerToVImageBuffer { source in
            makeHistograms(4, 256) { vImageHistogramCalculation_ARGB8888(source, $0, vImage_Flags(kvImageNoFlags)) }
        }
        return (channels[0], channels[1], channels[2], channels[3])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.Histogram8888, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.0, histogram.1, histogram.2, histogram.3], 256) { bins in
            withUnsafePointerToVImageBuffer { source in
                destination.withUnsafePointerToVImageBuffer {
                    vImageHistogramSpecification_ARGB8888(source, $0, bins, vImage_Flags(kvImageNoFlags))
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8x3 {
    public func histogram() -> vImage.PixelBuffer<Format>.Histogram888 {
        let channels = withUnsafeVImageBuffers { planes in
            makeHistograms(3, 256) { bins in forEachPlane(planes) { vImageHistogramCalculation_Planar8($0, bins[$1]!, vImage_Flags(kvImageNoFlags)) } }
        }
        return (channels[0], channels[1], channels[2])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.Histogram888, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.0, histogram.1, histogram.2], 256) { bins in
            withUnsafeVImageBuffers { sources in
                destination.withUnsafeVImageBuffers { results in
                    forEachPlane(sources) { source, index in
                        withUnsafePointer(to: results[index]) {
                            vImageHistogramSpecification_Planar8(source, $0, bins[index]!, vImage_Flags(kvImageNoFlags))
                        }
                    }
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8x4 {
    public func histogram() -> vImage.PixelBuffer<Format>.Histogram8888 {
        let channels = withUnsafeVImageBuffers { planes in
            makeHistograms(4, 256) { bins in forEachPlane(planes) { vImageHistogramCalculation_Planar8($0, bins[$1]!, vImage_Flags(kvImageNoFlags)) } }
        }
        return (channels[0], channels[1], channels[2], channels[3])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.Histogram8888, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.0, histogram.1, histogram.2, histogram.3], 256) { bins in
            withUnsafeVImageBuffers { sources in
                destination.withUnsafeVImageBuffers { results in
                    forEachPlane(sources) { source, index in
                        withUnsafePointer(to: results[index]) {
                            vImageHistogramSpecification_Planar8(source, $0, bins[index]!, vImage_Flags(kvImageNoFlags))
                        }
                    }
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func histogram(binCount: Int) -> vImage.PixelBuffer<Format>.HistogramFFFF {
        let channels = withUnsafePointerToVImageBuffer { source in
            makeHistograms(4, binCount) { vImageHistogramCalculation_ARGBFFFF(source, $0, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
        }
        return (binCount: binCount, channels[0], channels[1], channels[2], channels[3])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.HistogramFFFF, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.1, histogram.2, histogram.3, histogram.4], histogram.binCount) { bins in
            withUnsafePointerToVImageBuffer { source in
                destination.withUnsafePointerToVImageBuffer {
                    vImageHistogramSpecification_ARGBFFFF(source, $0, nil, bins, UInt32(histogram.binCount), 0, 1, vImage_Flags(kvImageNoFlags))
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarFx3 {
    public func histogram(binCount: Int) -> vImage.PixelBuffer<Format>.HistogramFFF {
        let channels = withUnsafeVImageBuffers { planes in
            makeHistograms(3, binCount) { bins in forEachPlane(planes) { vImageHistogramCalculation_PlanarF($0, bins[$1]!, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) } }
        }
        return (binCount: binCount, channels[0], channels[1], channels[2])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.HistogramFFF, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.1, histogram.2, histogram.3], histogram.binCount) { bins in
            withUnsafeVImageBuffers { sources in
                destination.withUnsafeVImageBuffers { results in
                    forEachPlane(sources) { source, index in
                        withUnsafePointer(to: results[index]) {
                            vImageHistogramSpecification_PlanarF(source, $0, nil, bins[index]!, UInt32(histogram.binCount), 0, 1, vImage_Flags(kvImageNoFlags))
                        }
                    }
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarFx4 {
    public func histogram(binCount: Int) -> vImage.PixelBuffer<Format>.HistogramFFFF {
        let channels = withUnsafeVImageBuffers { planes in
            makeHistograms(4, binCount) { bins in forEachPlane(planes) { vImageHistogramCalculation_PlanarF($0, bins[$1]!, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) } }
        }
        return (binCount: binCount, channels[0], channels[1], channels[2], channels[3])
    }

    public func specifyHistogram(_ histogram: vImage.PixelBuffer<Format>.HistogramFFFF, destination: vImage.PixelBuffer<Format>) {
        withHistograms([histogram.1, histogram.2, histogram.3, histogram.4], histogram.binCount) { bins in
            withUnsafeVImageBuffers { sources in
                destination.withUnsafeVImageBuffers { results in
                    forEachPlane(sources) { source, index in
                        withUnsafePointer(to: results[index]) {
                            vImageHistogramSpecification_PlanarF(source, $0, nil, bins[index]!, UInt32(histogram.binCount), 0, 1, vImage_Flags(kvImageNoFlags))
                        }
                    }
                }
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageEqualization_Planar8($0, $1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageContrastStretch_Planar8($0, $1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageEqualization_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageContrastStretch_ARGB8888($0, $1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == UInt8 {
    public func equalizeHistogram(destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) { vImageEqualization_Planar8($0, $1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) { vImageContrastStretch_Planar8($0, $1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageEqualization_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageContrastStretch_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageEqualization_ARGBFFFF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        apply(to: destination) { vImageContrastStretch_ARGBFFFF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == Float {
    public func equalizeHistogram(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) { vImageEqualization_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }

    public func contrastStretch(binCount: Int, destination: vImage.PixelBuffer<Format>) {
        applyToPlanes(of: destination) { vImageContrastStretch_PlanarF($0, $1, nil, UInt32(binCount), 0, 1, vImage_Flags(kvImageNoFlags)) }
    }
}
