// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: storage, creation and access to the pixels.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics

/// Frees the malloc'ed planes of a pixel buffer that owns its memory.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
final class PixelStorage {
    let planes: [vImage_Buffer]

    init(adopting planes: [vImage_Buffer]) {
        self.planes = planes
    }

    init(size: vImage.Size, bitCountPerPixel: Int, planeCount: Int = 1) {
        planes = (0 ..< planeCount).map { _ in
            var buffer = vImage_Buffer()
            let error = vImageBuffer_Init(&buffer, vImagePixelCount(size.height), vImagePixelCount(size.width),
                                          UInt32(bitCountPerPixel), vImage_Flags(kvImageNoFlags))
            precondition(error >= 0, "vImage.PixelBuffer: cannot allocate \(size.width) x \(size.height) pixels (error \(error))")
            return buffer
        }
    }

    deinit {
        for plane in planes { free(plane.data) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage {
    /// An image whose pixel type is part of its Swift type. Copies of a PixelBuffer share the pixels.
    public struct PixelBuffer<Format: PixelFormat> {
        /// One buffer per plane.
        let planes: [vImage_Buffer]
        /// Keeps the memory of planes alive; nil if the memory belongs to the caller.
        let storage: PixelStorage?

        public let size: vImage.Size
        public var width: Int { size.width }
        public var height: Int { size.height }

        init(planes: [vImage_Buffer], storage: PixelStorage?) {
            self.planes = planes
            self.storage = storage
            size = vImage.Size(width: planes[0].width, height: planes[0].height)
        }

        init(_ storage: PixelStorage) {
            self.init(planes: storage.planes, storage: storage)
        }
    }

    /// The operations do not throw: like a wrong index, a wrong argument is a programming error.
    static func check(_ error: vImage_Error, _ operation: StaticString = #function) {
        precondition(error == kvImageNoError, "vImage.PixelBuffer.\(operation): vImage error \(error)")
    }
}

// MARK: - One plane

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: SinglePlanePixelFormat {
    /// References the memory at data, which must outlive the pixel buffer.
    public init(data: UnsafeMutableRawPointer, width: Int, height: Int, byteCountPerRow: Int, pixelFormat: Format.Type) {
        let size = vImage.Size(width: width, height: height)
        self.init(planes: [vImage_Buffer(data: data, height: vImagePixelCount(size.height),
                                         width: vImagePixelCount(size.width), rowBytes: byteCountPerRow)], storage: nil)
    }

    public func withUnsafeVImageBuffer<R>(_ body: (vImage_Buffer) throws -> R) rethrows -> R {
        try withExtendedLifetime(storage) { try body(planes[0]) }
    }

    public func withUnsafePointerToVImageBuffer<R>(_ body: (UnsafePointer<vImage_Buffer>) throws -> R) rethrows -> R {
        try withExtendedLifetime(storage) { try withUnsafePointer(to: planes[0], body) }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// The pixels are not initialized.
    public init(size: vImage.Size, pixelFormat: Format.Type = Format.self) {
        self.init(PixelStorage(size: size, bitCountPerPixel: Format.bitCountPerPixel))
    }

    public init(width: Int, height: Int, pixelFormat: Format.Type = Format.self) {
        self.init(size: vImage.Size(width: width, height: height))
    }

    /// References the memory at data. Without byteCountPerRow, the rows follow each other without padding.
    public init(data: UnsafeMutableRawPointer, width: Int, height: Int, byteCountPerRow: Int? = nil,
                pixelFormat: Format.Type = Format.self) {
        let rowBytes = byteCountPerRow ?? width * MemoryLayout<Format.ComponentType>.stride * Format.channelCount
        self.init(planes: [vImage_Buffer(data: data, height: vImagePixelCount(height), width: vImagePixelCount(width),
                                         rowBytes: rowBytes)], storage: nil)
    }

    /// Copies width * height * channelCount values.
    public init<U: AccelerateBuffer>(pixelValues: U, size: vImage.Size, pixelFormat: Format.Type = Format.self)
    where Format.ComponentType == U.Element {
        self.init(size: size)
        let rowCount = size.width * Format.channelCount
        precondition(pixelValues.count == rowCount * size.height,
                     "vImage.PixelBuffer: pixelValues must contain width * height * channelCount elements")
        pixelValues.withUnsafeBufferPointer { values in
            for y in 0 ..< size.height {
                row(y).update(from: values.baseAddress! + y * rowCount, count: rowCount)
            }
        }
    }

    /// The caller keeps self alive.
    private func row(_ y: Int) -> UnsafeMutablePointer<Format.ComponentType> {
        (planes[0].data + y * planes[0].rowBytes).assumingMemoryBound(to: Format.ComponentType.self)
    }

    public var channelCount: Int { Format.channelCount }
    public var byteCountPerPixel: Int { Format.bitCountPerPixel / 8 }
    public var bytesPerRow: Int { planes[0].rowBytes }

    /// The row length in whole pixels, with the padding. A 3-channel row can have padding that is not a whole pixel.
    public var rowStride: Int { bytesPerRow / byteCountPerPixel }

    /// The visible values, without the padding of the rows.
    public var array: [Format.ComponentType] {
        let rowCount = width * channelCount
        return withExtendedLifetime(storage) {
            [Format.ComponentType](unsafeUninitializedCapacity: rowCount * height) { values, count in
                for y in 0 ..< height {
                    (values.baseAddress! + y * rowCount).initialize(from: row(y), count: rowCount)
                }
                count = rowCount * height
            }
        }
    }

    /// Regions of one buffer must not overlap.
    public func copy(to destinationBuffer: vImage.PixelBuffer<Format>) {
        precondition(size == destinationBuffer.size, "vImage.PixelBuffer.copy(to:): the sizes differ")
        withUnsafePointerToVImageBuffer { source in
            destinationBuffer.withUnsafePointerToVImageBuffer { destination in
                vImage.check(vImageCopyBuffer(source, destination, byteCountPerPixel, vImage_Flags(kvImageNoFlags)))
            }
        }
    }

    /// Calls body with a pixel buffer that shares the pixels of the region. Pixels that are partly inside belong to it, those
    /// outside the buffer do not; a region without pixels is an error. All as on macOS (guest probes G-XM82 and G-XM84).
    public func withUnsafeRegionOfInterest<R>(_ regionOfInterest: CGRect,
                                              _ body: (vImage.PixelBuffer<Format>) throws -> R) rethrows -> R {
        let region = regionOfInterest.integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
        precondition(!regionOfInterest.isEmpty && !region.isEmpty, "vImage.PixelBuffer: the region \(regionOfInterest) has no pixels of the buffer")
        let x = Int(region.minX), y = Int(region.minY), size = vImage.Size(width: Int(region.width), height: Int(region.height))
        let plane = vImage_Buffer(data: planes[0].data + y * bytesPerRow + x * byteCountPerPixel,
                                  height: vImagePixelCount(size.height), width: vImagePixelCount(size.width),
                                  rowBytes: bytesPerRow)
        return try body(vImage.PixelBuffer(planes: [plane], storage: storage))
    }

    /// The pixels start at the one that origin lies in. If only some of them are in the buffer, destination stays as it is.
    /// Both as on macOS (guest probe G-XM84).
    public func crop(at origin: CGPoint, destination: vImage.PixelBuffer<Format>) {
        let start = CGPoint(x: origin.x.rounded(.down), y: origin.y.rounded(.down))
        withUnsafeRegionOfInterest(CGRect(origin: start, size: CGSize(width: destination.width, height: destination.height))) {
            if $0.size == destination.size { $0.copy(to: destination) }
        }
    }

    public func cropped(to rect: CGRect) -> vImage.PixelBuffer<Format> {
        withUnsafeRegionOfInterest(rect) { region in
            let result = vImage.PixelBuffer<Format>(size: region.size)
            region.copy(to: result)
            return result
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer: AccelerateBuffer, AccelerateMutableBuffer where Format: StaticPixelFormat {
    /// The number of values, with the padding that rowStride counts, as documented. For a region of a larger buffer they include
    /// pixels beside the region and may end after the memory of the larger buffer, so use the rows of a region instead.
    public var count: Int { rowStride * channelCount * height }

    public func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Format.ComponentType>) throws -> R) rethrows -> R {
        try withExtendedLifetime(storage) {
            try body(UnsafeBufferPointer(start: planes[0].data.assumingMemoryBound(to: Format.ComponentType.self), count: count))
        }
    }

    public func withUnsafeMutableBufferPointer<R>(
        _ body: (inout UnsafeMutableBufferPointer<Format.ComponentType>) throws -> R
    ) rethrows -> R {
        try withExtendedLifetime(storage) {
            var pointer = UnsafeMutableBufferPointer(start: planes[0].data.assumingMemoryBound(to: Format.ComponentType.self),
                                                     count: count)
            return try body(&pointer)
        }
    }
}

// MARK: - Several planes

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat {
    /// The pixels are not initialized.
    public init(size: vImage.Size, pixelFormat: Format.Type = Format.self) {
        self.init(PixelStorage(size: size, bitCountPerPixel: Format.bitCountPerPlanarPixel, planeCount: Format.planeCount))
    }

    /// Copies one buffer per plane; all have the same size.
    public init(planarBuffers: [vImage.PixelBuffer<Format.PlanarPixelFormat>], pixelFormat: Format.Type = Format.self) {
        precondition(planarBuffers.count == Format.planeCount, "vImage.PixelBuffer: \(Format.planeCount) planar buffers are needed")
        self.init(size: planarBuffers[0].size)
        withUnsafePixelBuffers { for (source, plane) in zip(planarBuffers, $0) { source.copy(to: plane) } }
    }

    public func withUnsafePixelBuffer<R>(at index: Int,
                                         _ body: (vImage.PixelBuffer<Format.PlanarPixelFormat>) throws -> R) rethrows -> R {
        try body(vImage.PixelBuffer(planes: [planes[index]], storage: storage))
    }

    public func withUnsafePixelBuffers<R>(_ body: ([vImage.PixelBuffer<Format.PlanarPixelFormat>]) throws -> R) rethrows -> R {
        try body(planes.map { vImage.PixelBuffer(planes: [$0], storage: storage) })
    }

    public func withUnsafeVImageBuffers<R>(_ body: ([vImage_Buffer]) throws -> R) rethrows -> R {
        try withExtendedLifetime(storage) { try body(planes) }
    }
}
