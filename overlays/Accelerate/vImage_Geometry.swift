// Copyright (C) 2026 Lubos Dolezel
//
// Sizes, kernels and options of the vImage.PixelBuffer operations.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage
import CoreGraphics
import CoreVideo

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage {
    /// A width and height in pixels, both greater than 0.
    public struct Size: Equatable {
        public let width: Int
        public let height: Int

        public init(width: Int, height: Int) {
            precondition(width > 0 && height > 0, "vImage.Size: width and height must be greater than 0")
            self.width = width
            self.height = height
        }

        public init(width: vImagePixelCount, height: vImagePixelCount) {
            self.init(width: Int(width), height: Int(height))
        }

        public init?<T: BinaryInteger>(exactWidth: T, height: T) {
            guard let w = Int(exactly: exactWidth), let h = Int(exactly: height), w > 0, h > 0 else { return nil }
            self.init(width: w, height: h)
        }

        public init?<T: BinaryFloatingPoint>(exactWidth: T, height: T) {
            guard let w = Int(exactly: exactWidth), let h = Int(exactly: height), w > 0, h > 0 else { return nil }
            self.init(width: w, height: h)
        }

        public init?(exactly size: CGSize) {
            self.init(exactWidth: size.width, height: size.height)
        }

        public init(cvPixelBuffer: CVPixelBuffer) {
            self.init(width: CVPixelBufferGetWidth(cvPixelBuffer), height: CVPixelBufferGetHeight(cvPixelBuffer))
        }
    }

    /// The values are those of macOS (guest probe G-XM82).
    public struct ConvolutionKernel {
        public static let gaussian1Dx3: [Float] = [0.25, 0.5, 0.25]
        public static let gaussian1Dx5: [Float] = [0.0625, 0.25, 0.375, 0.25, 0.0625]
        public static let gaussian1Dx7: [Float] = [0.015625, 0.09375, 0.234375, 0.3125, 0.234375, 0.09375, 0.015625]
    }

    /// A kernel or structuring element with an odd width and height.
    public struct ConvolutionKernel2D<ComponentType> {
        public let width: vImagePixelCount
        public let height: vImagePixelCount
        public let values: [ComponentType]

        public init(values: [ComponentType], width: Int, height: Int) {
            self.init(values: values, size: Size(width: width, height: height))
        }

        public init(values: [ComponentType], size: vImage.Size) {
            precondition(size.width % 2 == 1 && size.height % 2 == 1, "vImage.ConvolutionKernel2D: width and height must be odd")
            precondition(values.count == size.width * size.height, "vImage.ConvolutionKernel2D: values must contain width * height elements")
            self.width = vImagePixelCount(size.width)
            self.height = vImagePixelCount(size.height)
            self.values = values
        }
    }

    public typealias StructuringElement = ConvolutionKernel2D

    public enum EdgeMode<PixelType> {
        case copyInPlace
        case truncateKernel
        case fill(backgroundColor: PixelType)
        case extend

        var vImageFlags: vImage_Flags {
            switch self {
            case .copyInPlace: return vImage_Flags(kvImageCopyInPlace)
            case .truncateKernel: return vImage_Flags(kvImageTruncateKernel)
            case .fill: return vImage_Flags(kvImageBackgroundColorFill)
            case .extend: return vImage_Flags(kvImageEdgeExtend)
            }
        }

        var backgroundColor: PixelType? {
            if case .fill(let color) = self { return color }
            return nil
        }
    }

    public enum MorphologyOperation<ComponentType> {
        case erode(structuringElement: vImage.ConvolutionKernel2D<ComponentType>)
        case dilate(structuringElement: vImage.ConvolutionKernel2D<ComponentType>)
        case maximize(kernelSize: vImage.Size)
        case minimize(kernelSize: vImage.Size)

        /// The element of erode and dilate; nil for maximize and minimize.
        public var structuringElement: vImage.ConvolutionKernel2D<ComponentType>? {
            switch self {
            case .erode(let element), .dilate(let element): return element
            case .maximize, .minimize: return nil
            }
        }

        public var width: vImagePixelCount {
            switch self {
            case .erode(let element), .dilate(let element): return element.width
            case .maximize(let size), .minimize(let size): return vImagePixelCount(size.width)
            }
        }

        public var height: vImagePixelCount {
            switch self {
            case .erode(let element), .dilate(let element): return element.height
            case .maximize(let size), .minimize(let size): return vImagePixelCount(size.height)
            }
        }
    }

    public enum CompositeMode<ComponentType> {
        case premultiplied
        case nonpremultiplied
        case premultipliedWithConstantAlpha(ComponentType)
        case nonpremultipliedToPremultiplied
    }

    public enum BlendMode {
        case darken, lighten, multiply, screen
    }

    /// Where the alpha channel is: first (ARGB) or last (RGBA).
    public enum ChannelOrdering {
        case ARGB, RGBA
    }

    public enum ReflectionAxis {
        case horizontal, vertical
    }

    public enum ShearDirection {
        case horizontal, vertical
    }

    public enum Rotation {
        case angleInDegrees(Float)
        case angleInRadians(Float)
        case clockwise0Degrees, clockwise90Degrees, clockwise180Degrees, clockwise270Degrees
        case counterClockwise0Degrees, counterClockwise90Degrees, counterClockwise180Degrees, counterClockwise270Degrees
    }
}
