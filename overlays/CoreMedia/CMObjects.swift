// Properties and methods of CoreMedia's CF types, written for Darling from the CoreMedia public API
// (CMSync.h, CMSampleBuffer.h, CMFormatDescription.h) and the SDK's CoreMedia.swiftinterface. Not Apple code.

@_exported import CoreMedia // Clang module
import Foundation

// macOS throws an NSError in NSOSStatusErrorDomain that carries the OSStatus (black-box, macOS 26.7.3).
func statusError(_ status: Int) -> Error {
  return NSError(domain: NSOSStatusErrorDomain, code: status, userInfo: nil)
}

func check(_ status: OSStatus) throws {
  if status != noErr { throw statusError(Int(status)) }
}

extension CMTime : Hashable {
  public func hash(into hasher: inout Hasher) {
    // Equal times with different timescales must hash alike.
    if isNumeric {
      hasher.combine(seconds)
    } else {
      hasher.combine(flags.rawValue)
    }
  }
}

extension CMTimeRange : Hashable {
  public func hash(into hasher: inout Hasher) {
    hasher.combine(start)
    hasher.combine(duration)
  }
}

extension CMTimebase {
  public var rate: Double {
    return CMTimebaseGetRate(self)
  }

  public var time: CMTime {
    return CMTimebaseGetTime(self)
  }

  public func setRate(_ rate: Double) throws {
    try check(CMTimebaseSetRate(self, rate))
  }

  public func setTime(_ time: CMTime) throws {
    try check(CMTimebaseSetTime(self, time))
  }

  public func setRateAndAnchorTime(rate: Double, anchorTime: CMTime, referenceTime: CMTime) throws {
    try check(CMTimebaseSetRateAndAnchorTime(self, rate, anchorTime, referenceTime))
  }
}

extension CMSampleBuffer {
  public var dataBuffer: CMBlockBuffer? {
    return CMSampleBufferGetDataBuffer(self)
  }

  public var imageBuffer: CVImageBuffer? {
    return CMSampleBufferGetImageBuffer(self)
  }

  public var decodeTimeStamp: CMTime {
    return CMSampleBufferGetDecodeTimeStamp(self)
  }

  public var presentationTimeStamp: CMTime {
    return CMSampleBufferGetPresentationTimeStamp(self)
  }

  public var outputPresentationTimeStamp: CMTime {
    return CMSampleBufferGetOutputPresentationTimeStamp(self)
  }

  public var duration: CMTime {
    return CMSampleBufferGetDuration(self)
  }

  public var totalSampleSize: Int {
    return CMSampleBufferGetTotalSampleSize(self)
  }

  public var formatDescription: CMFormatDescription? {
    return CMSampleBufferGetFormatDescription(self)
  }

  public var isValid: Bool {
    return CMSampleBufferIsValid(self)
  }
}

extension CMFormatDescription {
  public struct MediaSubType : RawRepresentable, Equatable, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }

    // The four-character codes of CMFormatDescription.h.
    public static let h264 = MediaSubType(rawValue: 0x61766331)        // 'avc1'
    public static let hevc = MediaSubType(rawValue: 0x68766331)        // 'hvc1'
    public static let enhancedAC3 = MediaSubType(rawValue: 0x65632d33) // 'ec-3'
  }

  public struct Extensions {
    public struct Key : RawRepresentable, Hashable {
      public let rawValue: CFString
      public init(rawValue: CFString) { self.rawValue = rawValue }

      public static func == (lhs: Key, rhs: Key) -> Bool {
        return CFEqual(lhs.rawValue, rhs.rawValue)
      }
      public func hash(into hasher: inout Hasher) {
        hasher.combine(CFHash(rawValue))
      }

      public static let alphaChannelMode = Key(rawValue: kCMFormatDescriptionExtension_AlphaChannelMode)
      public static let containsAlphaChannel = Key(rawValue: kCMFormatDescriptionExtension_ContainsAlphaChannel)
    }

    public struct Value {
      public let propertyListRepresentation: AnyObject
    }

    let dictionary: NSDictionary?

    public subscript(key: Key) -> Value? {
      guard let value = dictionary?.object(forKey: key.rawValue as String) else { return nil }
      return Value(propertyListRepresentation: value as AnyObject)
    }
  }

  public var mediaSubType: MediaSubType {
    return MediaSubType(rawValue: CMFormatDescriptionGetMediaSubType(self))
  }

  public var dimensions: CMVideoDimensions {
    return CMVideoFormatDescriptionGetDimensions(self)
  }

  public var extensions: Extensions {
    return Extensions(dictionary: CMFormatDescriptionGetExtensions(self) as NSDictionary?)
  }

  public static func == (lhs: CMFormatDescription, rhs: CMFormatDescription) -> Bool {
    return CMFormatDescriptionEqual(lhs, rhs)
  }
}
