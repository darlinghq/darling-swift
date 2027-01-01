// Copyright (C) 2026 Lubos Dolezel
//
// The pixel formats of vImage.PixelBuffer.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol PixelFormat {
    associatedtype ComponentType: Equatable
}

/// A format whose pixels are in one vImage_Buffer.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol SinglePlanePixelFormat: PixelFormat {}

/// A single-plane format known at compile time.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol StaticPixelFormat: SinglePlanePixelFormat {
    static var bitCountPerPixel: Int { get }
    static var channelCount: Int { get }
}

/// A format with one vImage_Buffer per channel.
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol MultiplePlanePixelFormat: PixelFormat {
    associatedtype PlanarPixelFormat: StaticPixelFormat
    static var bitCountPerPlanarPixel: Int { get }
    static var planeCount: Int { get }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol InitializableFromCGImage: SinglePlanePixelFormat {
    static var bitCountPerComponent: Int { get }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage {
    /// A format that is only known at run time.
    public struct DynamicPixelFormat: SinglePlanePixelFormat {
        public typealias ComponentType = Never // GUESS: not documented
    }

    public struct Planar8: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_8
        public static var bitCountPerComponent: Int { 8 }
        public static var bitCountPerPixel: Int { 8 }
        public static var channelCount: Int { 1 }
    }

    public struct Planar16U: StaticPixelFormat {
        public typealias ComponentType = Pixel_16U
        public static var bitCountPerPixel: Int { 16 }
        public static var channelCount: Int { 1 }
    }

    public struct Planar16F: StaticPixelFormat, InitializableFromCGImage {
#if arch(x86_64)
        public typealias ComponentType = Pixel_16F // GUESS: Swift has no Float16 on Intel Macs
#else
        public typealias ComponentType = Float16
#endif
        public static var bitCountPerComponent: Int { 16 }
        public static var bitCountPerPixel: Int { 16 }
        public static var channelCount: Int { 1 }
    }

    public struct PlanarF: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_F
        public static var bitCountPerComponent: Int { 32 }
        public static var bitCountPerPixel: Int { 32 }
        public static var channelCount: Int { 1 }
    }

    public struct Interleaved8x2: StaticPixelFormat {
        public typealias ComponentType = Pixel_8
        public static var bitCountPerPixel: Int { 16 }
        public static var channelCount: Int { 2 }
    }

    public struct Interleaved8x3: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_8
        public static var bitCountPerComponent: Int { 8 }
        public static var bitCountPerPixel: Int { 24 }
        public static var channelCount: Int { 3 }
    }

    public struct Interleaved8x4: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_8
        public static var bitCountPerComponent: Int { 8 }
        public static var bitCountPerPixel: Int { 32 }
        public static var channelCount: Int { 4 }
    }

    public struct Interleaved16Ux2: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_16U
        public static var bitCountPerComponent: Int { 16 }
        public static var bitCountPerPixel: Int { 32 }
        public static var channelCount: Int { 2 }
    }

    public struct Interleaved16Ux4: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_16U
        public static var bitCountPerComponent: Int { 16 }
        public static var bitCountPerPixel: Int { 64 }
        public static var channelCount: Int { 4 }
    }

    public struct Interleaved16Fx2: StaticPixelFormat {
#if arch(x86_64)
        public typealias ComponentType = Pixel_16F // GUESS: Swift has no Float16 on Intel Macs
#else
        public typealias ComponentType = Float16
#endif
        public static var bitCountPerPixel: Int { 32 }
        public static var channelCount: Int { 2 }
    }

    public struct Interleaved16Fx4: StaticPixelFormat, InitializableFromCGImage {
#if arch(x86_64)
        public typealias ComponentType = Pixel_16F // GUESS: Swift has no Float16 on Intel Macs
#else
        public typealias ComponentType = Float16
#endif
        public static var bitCountPerComponent: Int { 16 }
        public static var bitCountPerPixel: Int { 64 }
        public static var channelCount: Int { 4 }
    }

    public struct InterleavedFx2: StaticPixelFormat {
        public typealias ComponentType = Pixel_F
        public static var bitCountPerPixel: Int { 64 }
        public static var channelCount: Int { 2 }
    }

    public struct InterleavedFx3: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_F
        public static var bitCountPerComponent: Int { 32 }
        public static var bitCountPerPixel: Int { 96 }
        public static var channelCount: Int { 3 }
    }

    public struct InterleavedFx4: StaticPixelFormat, InitializableFromCGImage {
        public typealias ComponentType = Pixel_F
        public static var bitCountPerComponent: Int { 32 }
        public static var bitCountPerPixel: Int { 128 }
        public static var channelCount: Int { 4 }
    }

    public struct Planar8x2: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_8
        public typealias PlanarPixelFormat = Planar8
        public static var bitCountPerPlanarPixel: Int { 8 }
        public static var planeCount: Int { 2 }
    }

    public struct Planar8x3: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_8
        public typealias PlanarPixelFormat = Planar8
        public static var bitCountPerPlanarPixel: Int { 8 }
        public static var planeCount: Int { 3 }
    }

    public struct Planar8x4: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_8
        public typealias PlanarPixelFormat = Planar8
        public static var bitCountPerPlanarPixel: Int { 8 }
        public static var planeCount: Int { 4 }
    }

    public struct PlanarFx2: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_F
        public typealias PlanarPixelFormat = PlanarF
        public static var bitCountPerPlanarPixel: Int { 32 }
        public static var planeCount: Int { 2 }
    }

    public struct PlanarFx3: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_F
        public typealias PlanarPixelFormat = PlanarF
        public static var bitCountPerPlanarPixel: Int { 32 }
        public static var planeCount: Int { 3 }
    }

    public struct PlanarFx4: MultiplePlanePixelFormat {
        public typealias ComponentType = Pixel_F
        public typealias PlanarPixelFormat = PlanarF
        public static var bitCountPerPlanarPixel: Int { 32 }
        public static var planeCount: Int { 4 }
    }
}
