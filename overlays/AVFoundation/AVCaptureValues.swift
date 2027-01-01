// Copyright (C) 2026 Lubos Dolezel
//
// The typed forms of the NSNumber and dictionary arrays of AVFoundation's capture classes, from the public
// AVFoundation Swift API. The older overlay sources have them for iOS only; macOS declares them too.

@_exported import AVFoundation // Clang module
import CoreGraphics
import Foundation

#if os(macOS)

extension AVCapturePhotoOutput {
  @nonobjc public var supportedFlashModes: [AVCaptureDevice.FlashMode] {
    return __supportedFlashModes.compactMap { AVCaptureDevice.FlashMode(rawValue: $0.intValue) }
  }

  @nonobjc public var availablePhotoPixelFormatTypes: [OSType] {
    return __availablePhotoPixelFormatTypes.map { OSType(truncatingIfNeeded: $0.intValue) }
  }

  @nonobjc public var availableRawPhotoPixelFormatTypes: [OSType] {
    return __availableRawPhotoPixelFormatTypes.map { OSType(truncatingIfNeeded: $0.intValue) }
  }
}

extension AVCaptureDeviceFormat {
  @nonobjc public var supportedColorSpaces: [AVCaptureColorSpace] {
    return __supportedColorSpaces.compactMap { AVCaptureColorSpace(rawValue: $0.intValue) }
  }
}

extension AVMetadataMachineReadableCodeObject {
  // The Objective-C array holds CGPointCreateDictionaryRepresentation dictionaries.
  @nonobjc public var corners: [CGPoint] {
    return __corners.compactMap { CGPoint(dictionaryRepresentation: $0 as CFDictionary) }
  }
}

#endif
