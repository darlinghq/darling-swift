// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer and vImageConverter: Core Graphics images and Core Video pixel buffers.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics
import CoreVideo

private func check(_ error: vImage_Error) throws {
    if error != kvImageNoError { throw vImage.Error(vImageError: error) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: SinglePlanePixelFormat {
    /// False if the pixels of the image format have another size than those of Format, which would read or write outside the
    /// rows. The size of a DynamicPixelFormat is not known.
    private static func matches(_ format: vImage_CGImageFormat) -> Bool {
        guard let pixelFormat = Format.self as? any StaticPixelFormat.Type else { return true }
        return Int(format.bitsPerPixel) == pixelFormat.bitCountPerPixel
            && Int(format.bitsPerComponent) * pixelFormat.channelCount == pixelFormat.bitCountPerPixel
    }

    /// An empty format is set to the format of the image, or to 8-bit sRGB if vImage cannot use that one, with a colour space
    /// that the caller must release; otherwise the image is converted to it.
    fileprivate init(image: CGImage, format: inout vImage_CGImageFormat) throws {
        var plane = vImage_Buffer()
        let wasEmpty = format.colorSpace == nil && format.bitsPerPixel == 0
        try check(vImageBuffer_InitWithCGImage(&plane, &format, nil, image, vImage_Flags(kvImageNoFlags)))
        let storage = PixelStorage(adopting: [plane])
        guard Self.matches(format) else {
            if wasEmpty {
                format.colorSpace?.release()
                format = vImage_CGImageFormat()
            }
            throw vImage.Error.invalidImageFormat
        }
        self.init(storage)
    }

    public init(copying cvPixelBuffer: CVPixelBuffer, cvImageFormat: vImageCVImageFormat,
                cgImageFormat: inout vImage_CGImageFormat, pixelFormat: Format.Type = Format.self) throws {
        var plane = vImage_Buffer()
        try check(vImageBuffer_InitWithCVPixelBuffer(&plane, &cgImageFormat, cvPixelBuffer, cvImageFormat, nil,
                                                     vImage_Flags(kvImageNoFlags)))
        let storage = PixelStorage(adopting: [plane])
        guard Self.matches(cgImageFormat) else { throw vImage.Error.invalidImageFormat }
        self.init(storage)
    }

    public func copy(to cvPixelBuffer: CVPixelBuffer, cvImageFormat: vImageCVImageFormat,
                     cgImageFormat: vImage_CGImageFormat) throws {
        guard Self.matches(cgImageFormat) else { throw vImage.Error.invalidImageFormat }
        guard size == vImage.Size(cvPixelBuffer: cvPixelBuffer) else { throw vImage.Error.bufferSizeMismatch }
        var format = cgImageFormat
        try withUnsafePointerToVImageBuffer {
            try check(vImageBuffer_CopyToCVPixelBuffer($0, &format, cvPixelBuffer, cvImageFormat, nil,
                                                       vImage_Flags(kvImageNoFlags)))
        }
    }

    /// References one plane. The pixel buffer must stay locked while self is used. Nothing checks that Format and overrideSize
    /// fit the plane.
    public init(referencing lockedCVPixelBuffer: CVPixelBuffer, planeIndex: Int, overrideSize: vImage.Size? = nil,
                pixelFormat: Format.Type = Format.self) {
        guard let data = CVPixelBufferGetBaseAddressOfPlane(lockedCVPixelBuffer, planeIndex) else {
            preconditionFailure("vImage.PixelBuffer: plane \(planeIndex) has no address; is the CVPixelBuffer planar and locked?")
        }
        let size = overrideSize ?? vImage.Size(width: CVPixelBufferGetWidthOfPlane(lockedCVPixelBuffer, planeIndex),
                                               height: CVPixelBufferGetHeightOfPlane(lockedCVPixelBuffer, planeIndex))
        self.init(data: data, width: size.width, height: size.height,
                  byteCountPerRow: CVPixelBufferGetBytesPerRowOfPlane(lockedCVPixelBuffer, planeIndex), pixelFormat: Format.self)
    }

    /// References the pixels that converter reads. The pixel buffer must stay locked while self is used.
    public init(referencing lockedCVPixelBuffer: CVPixelBuffer, converter: vImageConverter,
                destinationPixelFormat: Format.Type = Format.self) {
        do {
            let planes = try converter.sourcePlanes(of: lockedCVPixelBuffer)
            precondition(planes.count == 1, "vImage.PixelBuffer: the converter reads \(planes.count) planes instead of one")
            if let pixelFormat = Format.self as? any StaticPixelFormat.Type {
                precondition(Int(planes[0].width) * pixelFormat.bitCountPerPixel / 8 <= planes[0].rowBytes,
                             "vImage.PixelBuffer: the pixels of \(Format.self) are larger than those of the CVPixelBuffer")
            }
            self.init(planes: planes, storage: nil)
        } catch {
            preconditionFailure("vImage.PixelBuffer: the converter cannot read the CVPixelBuffer (\(error))")
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: StaticPixelFormat {
    /// Nil if the pixels of cgImageFormat have another size than those of Format.
    public func makeCGImage(cgImageFormat: vImage_CGImageFormat) -> CGImage? {
        guard Self.matches(cgImageFormat) else { return nil }
        var format = cgImageFormat
        var error = kvImageNoError
        return withUnsafePointerToVImageBuffer {
            vImageCreateCGImageFromBuffer($0, &format, nil, nil, vImage_Flags(kvImageNoFlags), &error)?.takeRetainedValue()
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format: InitializableFromCGImage & StaticPixelFormat {
    public init(cgImage: CGImage, cgImageFormat: inout vImage_CGImageFormat, pixelFormat: Format.Type = Format.self) throws {
        try self.init(image: cgImage, format: &cgImageFormat)
    }

    /// Throws invalidImageFormat unless the pixels of the image have the size of those of Format.
    public static func makePixelBufferAndCGImageFormat(
        cgImage: CGImage, pixelFormat: Format.Type = Format.self
    ) throws -> (pixelBuffer: vImage.PixelBuffer<Format>, cgImageFormat: vImage_CGImageFormat) {
        var format = vImage_CGImageFormat()
        return (try vImage.PixelBuffer(image: cgImage, format: &format), format)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.DynamicPixelFormat {
    public static func makeDynamicPixelBufferAndCGImageFormat(
        cgImage: CGImage
    ) throws -> (pixelBuffer: vImage.PixelBuffer<vImage.DynamicPixelFormat>, cgImageFormat: vImage_CGImageFormat) {
        var format = vImage_CGImageFormat()
        return (try vImage.PixelBuffer(image: cgImage, format: &format), format)
    }

    /// The visible width * height * channelCount values. Nothing checks that the pixels have that type.
    public func makeArray<U>(of scalarType: U.Type, channelCount: Int) -> [U] {
        let rowCount = width * channelCount
        return withUnsafeVImageBuffer { plane in
            precondition(rowCount * MemoryLayout<U>.stride <= plane.rowBytes, "vImage.PixelBuffer.makeArray: the rows are shorter")
            return [U](unsafeUninitializedCapacity: rowCount * height) { values, count in
                for y in 0 ..< height {
                    let row = (plane.data + y * plane.rowBytes).assumingMemoryBound(to: U.self)
                    (values.baseAddress! + y * rowCount).initialize(from: row, count: rowCount)
                }
                count = rowCount * height
            }
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage.PixelBuffer where Format == vImage.Interleaved8x4 {
    /// Calls body with a locked 32BGRA pixel buffer that shares the pixels, which are not reordered. It must not be used after
    /// body returns.
    public func withCVPixelBuffer(readOnly: Bool, body: (CVPixelBuffer) -> Void) {
        withUnsafeVImageBuffer { plane in
            var result: CVPixelBuffer?
            let status = CVPixelBufferCreateWithBytes(nil, width, height, OSType(kCVPixelFormatType_32BGRA), plane.data,
                                                      plane.rowBytes, nil, nil, nil, &result)
            guard status == kCVReturnSuccess, let pixelBuffer = result else {
                preconditionFailure("vImage.PixelBuffer.withCVPixelBuffer: Core Video error \(status)")
            }
            let flags = CVPixelBufferLockFlags(readOnly ? UInt64(kCVPixelBufferLock_ReadOnly) : 0)
            CVPixelBufferLockBaseAddress(pixelBuffer, flags)
            body(pixelBuffer)
            CVPixelBufferUnlockBaseAddress(pixelBuffer, flags)
        }
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImageConverter {
    fileprivate func sourcePlanes(of lockedCVPixelBuffer: CVPixelBuffer) throws -> [vImage_Buffer] {
        var planes = [vImage_Buffer](repeating: vImage_Buffer(), count: sourceBufferCount)
        try check(vImageBuffer_InitForCopyFromCVPixelBuffer(&planes, self, lockedCVPixelBuffer, vImage_Flags(kvImageNoAllocate)))
        return planes
    }

    /// The source buffers of a Core Video to Core Graphics converter. The pixel buffer must stay locked while they are used.
    public func makeCVToCGPixelBuffers(
        referencing lockedCVPixelBuffer: CVPixelBuffer
    ) throws -> [vImage.PixelBuffer<vImage.DynamicPixelFormat>] {
        try sourcePlanes(of: lockedCVPixelBuffer).map { vImage.PixelBuffer(planes: [$0], storage: nil) }
    }

    /// The destination buffers of a Core Graphics to Core Video converter. The pixel buffer must stay locked while they are used.
    public func makeCGToCVPixelBuffers(
        referencing lockedCVPixelBuffer: CVPixelBuffer
    ) throws -> [vImage.PixelBuffer<vImage.DynamicPixelFormat>] {
        var planes = [vImage_Buffer](repeating: vImage_Buffer(), count: destinationBufferCount)
        try check(vImageBuffer_InitForCopyToCVPixelBuffer(&planes, self, lockedCVPixelBuffer, vImage_Flags(kvImageNoAllocate)))
        return planes.map { vImage.PixelBuffer(planes: [$0], storage: nil) }
    }

    /// The buffers are in the order of sourceBuffers(colorSpace:) and destinationBuffers(colorSpace:).
    public func convert<F1: SinglePlanePixelFormat, F2: SinglePlanePixelFormat>(
        from sources: [vImage.PixelBuffer<F1>], to destinations: [vImage.PixelBuffer<F2>]
    ) throws {
        guard sources.count == sourceBufferCount, destinations.count == destinationBufferCount else {
            throw vImage.Error.invalidParameter
        }
        try withExtendedLifetime((sources, destinations)) {
            try check(vImageConvert_AnyToAny(self, sources.map { $0.planes[0] }, destinations.map { $0.planes[0] }, nil,
                                             vImage_Flags(kvImageNoFlags)))
        }
    }

    public func convert<Src: SinglePlanePixelFormat, Dest: SinglePlanePixelFormat>(
        from source: vImage.PixelBuffer<Src>, to destination: vImage.PixelBuffer<Dest>
    ) throws {
        try convert(from: [source], to: [destination])
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImageCVImageFormat {
    /// For formats without a Y'CbCr matrix and chroma siting, such as RGB. Nil for a format that vImage does not know.
    public static func make(format: Format, colorSpace: CGColorSpace, alphaIsOpaqueHint: Bool) -> vImageCVImageFormat? {
        vImageCVImageFormat_Create(format.ostype, nil, nil, colorSpace, alphaIsOpaqueHint ? 1 : 0)?.takeRetainedValue()
    }
}
