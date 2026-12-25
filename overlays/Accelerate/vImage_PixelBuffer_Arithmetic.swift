// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: clipping, thresholds, interpolation and matrix multiplication.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat, Format.ComponentType == Float {
    public func clip(to bounds: ClosedRange<Float>, destination: vImage.PixelBuffer<Format>) {
        applyToAllChannels(destination) { vImageClip_PlanarF($0, $1, bounds.upperBound, bounds.lowerBound, $2) }
    }

    /// 0 below threshold, else 1; also for a value that equals threshold, as on macOS (guest probe G-XM82).
    public func colorThreshold(_ threshold: Float, destination: vImage.PixelBuffer<Format>) {
        combine(self, destination) { value, _ in value >= threshold ? 1 : 0 }
    }

    /// self * (1 - interpolationConstant) + bufferB * interpolationConstant, as on macOS (guest probe G-XM82).
    public func linearInterpolate(bufferB: vImage.PixelBuffer<Format>, interpolationConstant: Float,
                                  destination: vImage.PixelBuffer<Format>) {
        combine(bufferB, destination) { $0 + ($1 - $0) * interpolationConstant }
    }

    private func combine(_ other: vImage.PixelBuffer<Format>, _ destination: vImage.PixelBuffer<Format>,
                         _ name: StaticString = #function, _ operation: (Float, Float) -> Float) {
        precondition(size == other.size && size == destination.size, "vImage.PixelBuffer.\(name): the sizes differ")
        withUnsafeVImageBuffer { a in
            other.withUnsafeVImageBuffer { b in
                destination.withUnsafeVImageBuffer { result in
                    for y in 0 ..< height {
                        let rowA = (a.data + y * a.rowBytes).assumingMemoryBound(to: Float.self)
                        let rowB = (b.data + y * b.rowBytes).assumingMemoryBound(to: Float.self)
                        let row = (result.data + y * result.rowBytes).assumingMemoryBound(to: Float.self)
                        for x in 0 ..< width * channelCount { row[x] = operation(rowA[x], rowB[x]) }
                    }
                }
            }
        }
    }
}

/// Calls body with the elements of a matrix, after a check of their number.
private func withMatrix<Matrix: AccelerateBuffer, R>(_ matrix: Matrix, count: Int, _ body: (UnsafeBufferPointer<Matrix.Element>) -> R) -> R {
    precondition(matrix.count == count, "vImage.PixelBuffer.multiply: the matrix must have \(count) elements")
    return matrix.withUnsafeBufferPointer(body)
}

private func int32(_ values: (Int, Int, Int, Int)) -> [Int32] { [values.0, values.1, values.2, values.3].map { Int32($0) } }
private func int16(_ values: (Int, Int, Int, Int)) -> [Int16] { [values.0, values.1, values.2, values.3].map { Int16($0) } }

// The C functions take 16-bit matrices and biases of the source and 32-bit divisors and biases of the result; other values trap.

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8 {
    public func multiply(by factor: Int, divisor: Int, preBias: Int, postBias: Int, destination: vImage.PixelBuffer<vImage.Planar8>) {
        multiplyPlanes([self], [destination], [Int16(factor)], divisor, [Int16(preBias)], [Int32(postBias)])
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarF {
    public func multiply(by factor: Float, preBias: Float, postBias: Float, destination: vImage.PixelBuffer<vImage.PlanarF>) {
        multiplyPlanes([self], [destination], [factor], [preBias], [postBias])
    }
}

private func planePointers<R>(_ planes: [vImage_Buffer], _ body: (UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>) -> R) -> R {
    planes.withUnsafeBufferPointer { planes in
        var pointers: [UnsafePointer<vImage_Buffer>?] = planes.indices.map { planes.baseAddress! + $0 }
        return body(&pointers)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func multiplyPlanes(_ sources: [vImage.PixelBuffer<vImage.Planar8>], _ destinations: [vImage.PixelBuffer<vImage.Planar8>],
                            _ matrix: [Int16], _ divisor: Int, _ preBias: [Int16], _ postBias: [Int32]) {
    withExtendedLifetime((sources, destinations)) {
        planePointers(sources.map { $0.planes[0] }) { source in
            planePointers(destinations.map { $0.planes[0] }) {
                vImage.check(vImageMatrixMultiply_Planar8(source, $0, UInt32(sources.count), UInt32(destinations.count), matrix,
                                                          Int32(divisor), preBias, postBias, vImage_Flags(kvImageNoFlags)), "multiply")
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
private func multiplyPlanes(_ sources: [vImage.PixelBuffer<vImage.PlanarF>], _ destinations: [vImage.PixelBuffer<vImage.PlanarF>],
                            _ matrix: [Float], _ preBias: [Float], _ postBias: [Float]) {
    withExtendedLifetime((sources, destinations)) {
        planePointers(sources.map { $0.planes[0] }) { source in
            planePointers(destinations.map { $0.planes[0] }) {
                vImage.check(vImageMatrixMultiply_PlanarF(source, $0, UInt32(sources.count), UInt32(destinations.count), matrix,
                                                          preBias, postBias, vImage_Flags(kvImageNoFlags)), "multiply")
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat {
    /// The planes as single-plane buffers of a format with the same components.
    fileprivate func planarBuffers<Planar: StaticPixelFormat>(as _: Planar.Type) -> [vImage.PixelBuffer<Planar>] {
        planes.map { vImage.PixelBuffer<Planar>(planes: [$0], storage: storage) }
    }

    fileprivate static func checkBiases(_ preBias: Int, _ postBias: Int, _ destinationPlanes: Int) {
        precondition(preBias == Format.planeCount && postBias == destinationPlanes,
                     "vImage.PixelBuffer.multiply: one bias per plane is needed")
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == UInt8 {
    /// matrix has one row per source plane, with one element per destination plane.
    public func multiply<Matrix: AccelerateBuffer, DestFormat: MultiplePlanePixelFormat>(
        by matrix: Matrix, divisor: Int, preBias: [Int], postBias: [Int], destination: vImage.PixelBuffer<DestFormat>
    ) where Matrix.Element == Int, DestFormat.ComponentType == UInt8 {
        Self.checkBiases(preBias.count, postBias.count, DestFormat.planeCount)
        let elements = withMatrix(matrix, count: Format.planeCount * DestFormat.planeCount) { $0.map { Int16($0) } }
        multiplyPlanes(planarBuffers(as: vImage.Planar8.self), destination.planarBuffers(as: vImage.Planar8.self), elements,
                       divisor, preBias.map { Int16($0) }, postBias.map { Int32($0) })
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat, Format.ComponentType == Float {
    /// matrix has one row per source plane, with one element per destination plane.
    public func multiply<Matrix: AccelerateBuffer, DestFormat: MultiplePlanePixelFormat>(
        by matrix: Matrix, preBias: [Float], postBias: [Float], destination: vImage.PixelBuffer<DestFormat>
    ) where Matrix.Element == Float, DestFormat.ComponentType == Float {
        Self.checkBiases(preBias.count, postBias.count, DestFormat.planeCount)
        let elements = withMatrix(matrix, count: Format.planeCount * DestFormat.planeCount) { Array($0) }
        multiplyPlanes(planarBuffers(as: vImage.PlanarF.self), destination.planarBuffers(as: vImage.PlanarF.self), elements,
                       preBias, postBias)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func multiply(by matrix: (Int, Int, Int, Int), divisor: Int, preBias: (Int, Int, Int, Int), postBias: Int,
                         destination: vImage.PixelBuffer<vImage.Planar8>) {
        apply(to: destination) {
            vImageMatrixMultiply_ARGB8888ToPlanar8($0, $1, int16(matrix), Int32(divisor), int16(preBias), Int32(postBias), vImage_Flags(kvImageNoFlags))
        }
    }

    /// matrix has one row per source channel, with one element per destination channel.
    public func multiply<Matrix: AccelerateBuffer>(
        by matrix: Matrix, divisor: Int, preBias: (Int, Int, Int, Int), postBias: (Int, Int, Int, Int),
        destination: vImage.PixelBuffer<vImage.Interleaved8x4>
    ) where Matrix.Element == Int {
        let elements = withMatrix(matrix, count: 16) { $0.map { Int16($0) } }
        apply(to: destination) {
            vImageMatrixMultiply_ARGB8888($0, $1, elements, Int32(divisor), int16(preBias), int32(postBias), vImage_Flags(kvImageNoFlags))
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func multiply(by matrix: (Float, Float, Float, Float), preBias: (Float, Float, Float, Float), postBias: Float,
                         destination: vImage.PixelBuffer<vImage.PlanarF>) {
        apply(to: destination) {
            vImageMatrixMultiply_ARGBFFFFToPlanarF($0, $1, channelValues(matrix, Float.self), channelValues(preBias, Float.self), postBias,
                                                   vImage_Flags(kvImageNoFlags))
        }
    }

    /// matrix has one row per source channel, with one element per destination channel.
    public func multiply<Matrix: AccelerateBuffer>(
        by matrix: Matrix, preBias: (Float, Float, Float, Float), postBias: (Float, Float, Float, Float),
        destination: vImage.PixelBuffer<vImage.InterleavedFx4>
    ) where Matrix.Element == Float {
        withMatrix(matrix, count: 16) { elements in
            apply(to: destination) {
                vImageMatrixMultiply_ARGBFFFF($0, $1, elements.baseAddress!, channelValues(preBias, Float.self),
                                              channelValues(postBias, Float.self), vImage_Flags(kvImageNoFlags))
            }
        }
    }

    /// A column of the simd matrix holds the factors of one destination channel, as on macOS (guest probe G-XM82).
    public func multiply(by matrix: simd_float4x4, preBias: (Float, Float, Float, Float), postBias: (Float, Float, Float, Float),
                         destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        let columns = channelValues(matrix, Float.self), rows = (0 ..< 16).map { columns[$0 % 4 * 4 + $0 / 4] }
        multiply(by: rows, preBias: preBias, postBias: postBias, destination: destination)
    }
}
