// Copyright (C) 2026 Lubos Dolezel
//
// Members of vImage types that are newer than the Swift 5.2.2 overlay.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage_AffineTransform {
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        self.init(a: Float(a), b: Float(b), c: Float(c), d: Float(d), tx: Float(tx), ty: Float(ty))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage_AffineTransform_Double {
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        self.init(a: Double(a), b: Double(b), c: Double(c), d: Double(d), tx: Double(tx), ty: Double(ty))
    }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension vImage_ARGBToYpCbCrMatrix {
    public static let itu_R_601_4 = kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4.pointee
    public static let itu_R_709_2 = kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2.pointee
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension vImage_Buffer {
    /// The memory is not initialized. A size that is not a whole number of pixels is an invalid parameter.
    public init(size: CGSize, bitsPerPixel: UInt32) throws {
        guard let width = Int(exactly: size.width), let height = Int(exactly: size.height) else { throw vImage.Error.invalidParameter }
        try self.init(width: width, height: height, bitsPerPixel: bitsPerPixel)
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImageConverter {
    public static func make(sourceFormat: vImage_CGImageFormat, destinationFormat: vImage_CGImageFormat,
                            colorConversionInfo: CGColorConversionInfo) throws -> vImageConverter {
        var source = sourceFormat, destination = destinationFormat, error = vImage_Error(kvImageNoError)
        let converter = vImageConverter_CreateWithCGColorConversionInfo(colorConversionInfo, &source, &destination, nil,
                                                                        vImage_Flags(kvImageNoFlags), &error)
        guard error == kvImageNoError, let result = converter else { throw vImage.Error(vImageError: error) }
        return result.takeRetainedValue()
    }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AccelerateMutableBuffer where Element == UInt8 {
    /// The elements are one row of pixels. The pixel buffer is valid only until body returns.
    public mutating func withUnsafePixelBuffer<R>(body: (vImage.PixelBuffer<vImage.Planar8>) throws -> R) rethrows -> R {
        try withUnsafeMutableBufferPointer {
            try body(vImage.PixelBuffer(data: UnsafeMutableRawPointer($0.baseAddress!), width: $0.count, height: 1))
        }
    }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AccelerateMutableBuffer where Element == UInt16 {
    /// The elements are one row of pixels. The pixel buffer is valid only until body returns.
    public mutating func withUnsafePixelBuffer<R>(body: (vImage.PixelBuffer<vImage.Planar16U>) throws -> R) rethrows -> R {
        try withUnsafeMutableBufferPointer {
            try body(vImage.PixelBuffer(data: UnsafeMutableRawPointer($0.baseAddress!), width: $0.count, height: 1))
        }
    }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AccelerateMutableBuffer where Element == Float {
    /// The elements are one row of pixels. The pixel buffer is valid only until body returns.
    public mutating func withUnsafePixelBuffer<R>(body: (vImage.PixelBuffer<vImage.PlanarF>) throws -> R) rethrows -> R {
        try withUnsafeMutableBufferPointer {
            try body(vImage.PixelBuffer(data: UnsafeMutableRawPointer($0.baseAddress!), width: $0.count, height: 1))
        }
    }
}

#if !arch(x86_64) // which has no Float16
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AccelerateMutableBuffer where Element == Float16 {
    /// The elements are one row of pixels. The pixel buffer is valid only until body returns.
    public mutating func withUnsafePixelBuffer<R>(body: (vImage.PixelBuffer<vImage.Planar16F>) throws -> R) rethrows -> R {
        try withUnsafeMutableBufferPointer {
            try body(vImage.PixelBuffer(data: UnsafeMutableRawPointer($0.baseAddress!), width: $0.count, height: 1))
        }
    }
}
#endif
