// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: interleaving and deinterleaving.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

private let unit: [Float] = [1, 1, 1, 1]
private let zero: [Float] = [0, 0, 0, 0]

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// Calls body with the planes as the C functions take them, after a check of their number.
    fileprivate func withPlanes<Planar: StaticPixelFormat>(
        _ planarBuffers: [vImage.PixelBuffer<Planar>], _ name: StaticString = #function,
        _ body: (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>) -> vImage_Error
    ) {
        precondition(planarBuffers.count == Format.channelCount,
                     "vImage.PixelBuffer.\(name): \(Format.channelCount) planar buffers are needed")
        // The chunky C functions do not look at the planes' sizes. Larger ones are an error on macOS, too (guest probe G-XM82).
        precondition(planarBuffers.allSatisfy { $0.size == size }, "vImage.PixelBuffer.\(name): the buffers differ in size")
        withExtendedLifetime(planarBuffers) {
            withUnsafePointerToVImageBuffer { interleaved in
                vImage.check(body(interleaved, planarBuffers.map { $0.planes[0] }), name)
            }
        }
    }

    fileprivate typealias ToPlanes = (
        UnsafeMutablePointer<UnsafeRawPointer?>, UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, UInt32, Int,
        vImagePixelCount, vImagePixelCount, Int, vImage_Flags) -> vImage_Error
    fileprivate typealias FromPlanes = (
        UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, UnsafeMutablePointer<UnsafeMutableRawPointer?>, UInt32, Int,
        vImagePixelCount, vImagePixelCount, Int, vImage_Flags) -> vImage_Error

    fileprivate func split<Planar: StaticPixelFormat>(_ planarBuffers: [vImage.PixelBuffer<Planar>], _ function: ToPlanes) {
        withPlanes(planarBuffers) { interleaved, planes in
            let step = MemoryLayout<Format.ComponentType>.stride
            var channels: [UnsafeRawPointer?] = (0 ..< Format.channelCount).map { UnsafeRawPointer(interleaved.pointee.data + $0 * step) }
            var results: [UnsafePointer<vImage_Buffer>?] = (0 ..< Format.channelCount).map { planes + $0 }
            return function(&channels, &results, UInt32(Format.channelCount), byteCountPerPixel, interleaved.pointee.width,
                            interleaved.pointee.height, bytesPerRow, vImage_Flags(kvImageNoFlags))
        }
    }

    fileprivate func merge<Planar: StaticPixelFormat>(_ planarBuffers: [vImage.PixelBuffer<Planar>], _ function: FromPlanes) {
        withPlanes(planarBuffers) { interleaved, planes in
            let step = MemoryLayout<Format.ComponentType>.stride
            var channels: [UnsafeMutableRawPointer?] = (0 ..< Format.channelCount).map { interleaved.pointee.data + $0 * step }
            var sources: [UnsafePointer<vImage_Buffer>?] = (0 ..< Format.channelCount).map { planes + $0 }
            return function(&sources, &channels, UInt32(Format.channelCount), byteCountPerPixel, interleaved.pointee.width,
                            interleaved.pointee.height, bytesPerRow, vImage_Flags(kvImageNoFlags))
        }
    }

    fileprivate func makePlanes<Planar: StaticPixelFormat>(_ fill: ([vImage.PixelBuffer<Planar>]) -> Void) -> [vImage.PixelBuffer<Planar>] {
        let planes = (0 ..< Format.channelCount).map { _ in vImage.PixelBuffer<Planar>(size: size) }
        fill(planes)
        return planes
    }

    fileprivate init<Planar: StaticPixelFormat>(planes: [vImage.PixelBuffer<Planar>],
                                                _ fill: (Self, [vImage.PixelBuffer<Planar>]) -> Void) {
        precondition(planes.count == Format.channelCount, "vImage.PixelBuffer: \(Format.channelCount) planar buffers are needed")
        self.init(size: planes[0].size)
        fill(self, planes)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x2 {
    private func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanar8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    private func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunky8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x3 {
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanar8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunky8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }

    public func deinterleave(destination: vImage.PixelBuffer<vImage.Planar8x3>) {
        destination.withUnsafePixelBuffers { deinterleave(planarDestinationBuffers: $0) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanar8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunky8($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar8>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }

    public func deinterleave(destination: vImage.PixelBuffer<vImage.Planar8x4>) {
        destination.withUnsafePixelBuffers { deinterleave(planarDestinationBuffers: $0) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        self.init(planes: planarBuffers) { result, planes in
            result.withPlanes(planes) {
                vImageConvert_PlanarFToARGB8888($1, $1 + 1, $1 + 2, $1 + 3, $0, unit, zero, vImage_Flags(kvImageNoFlags))
            }
        }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] {
        makePlanes { planes in
            withPlanes(planes) { vImageConvert_ARGB8888toPlanarF($0, $1, $1 + 1, $1 + 2, $1 + 3, unit, zero, vImage_Flags(kvImageNoFlags)) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Ux4 {
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) {
        withPlanes(planarDestinationBuffers) { vImageConvert_ARGB16UtoPlanar16U($0, $1, $1 + 1, $1 + 2, $1 + 3, vImage_Flags(kvImageNoFlags)) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) {
        withPlanes(planarSourceBuffers) { vImageConvert_Planar16UtoARGB16U($1, $1 + 1, $1 + 2, $1 + 3, $0, vImage_Flags(kvImageNoFlags)) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.Planar16U>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar16U>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved16Fx4 {
    // The channels are only copied, so the 16-bit integer functions do.
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) {
        withPlanes(planarDestinationBuffers) { vImageConvert_ARGB16UtoPlanar16U($0, $1, $1 + 1, $1 + 2, $1 + 3, vImage_Flags(kvImageNoFlags)) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.Planar16F>]) {
        withPlanes(planarSourceBuffers) { vImageConvert_Planar16UtoARGB16U($1, $1 + 1, $1 + 2, $1 + 3, $0, vImage_Flags(kvImageNoFlags)) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx2 {
    private func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanarF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    private func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunkyF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx3 {
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanarF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunkyF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }

    public func deinterleave(destination: vImage.PixelBuffer<vImage.PlanarFx3>) {
        destination.withUnsafePixelBuffers { deinterleave(planarDestinationBuffers: $0) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.InterleavedFx4 {
    public func deinterleave(planarDestinationBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        split(planarDestinationBuffers) { vImageConvert_ChunkyToPlanarF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public func interleave(planarSourceBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        merge(planarSourceBuffers) { vImageConvert_PlanarToChunkyF($0, $1, $2, $3, $4, $5, $6, $7) }
    }

    public init(planarBuffers: [vImage.PixelBuffer<vImage.PlanarF>]) {
        self.init(planes: planarBuffers) { $0.interleave(planarSourceBuffers: $1) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.PlanarF>] {
        makePlanes { deinterleave(planarDestinationBuffers: $0) }
    }

    public func deinterleave(destination: vImage.PixelBuffer<vImage.PlanarFx4>) {
        destination.withUnsafePixelBuffers { deinterleave(planarDestinationBuffers: $0) }
    }

    public func planarBuffers() -> [vImage.PixelBuffer<vImage.Planar8>] {
        makePlanes { planes in
            withPlanes(planes) { vImageConvert_ARGBFFFFtoPlanar8($0, $1, $1 + 1, $1 + 2, $1 + 3, unit, zero, vImage_Flags(kvImageNoFlags)) }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8x3 {
    public init(interleavedBuffer: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        self.init(size: interleavedBuffer.size)
        interleavedBuffer.deinterleave(destination: self)
    }

    public func interleave(destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        withUnsafePixelBuffers { destination.interleave(planarSourceBuffers: $0) }
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x3>) {
        interleave(destination: destination)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Planar8x4 {
    public init(interleavedBuffer: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        self.init(size: interleavedBuffer.size)
        interleavedBuffer.deinterleave(destination: self)
    }

    public func interleave(destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        withUnsafePixelBuffers { destination.interleave(planarSourceBuffers: $0) }
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.Interleaved8x4>) {
        interleave(destination: destination)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarFx3 {
    public init(interleavedBuffer: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        self.init(size: interleavedBuffer.size)
        interleavedBuffer.deinterleave(destination: self)
    }

    public func interleave(destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        withUnsafePixelBuffers { destination.interleave(planarSourceBuffers: $0) }
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx3>) {
        interleave(destination: destination)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.PlanarFx4 {
    public init(interleavedBuffer: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        self.init(size: interleavedBuffer.size)
        interleavedBuffer.deinterleave(destination: self)
    }

    public func interleave(destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        withUnsafePixelBuffers { destination.interleave(planarSourceBuffers: $0) }
    }

    public func convert(to destination: vImage.PixelBuffer<vImage.InterleavedFx4>) {
        interleave(destination: destination)
    }
}
