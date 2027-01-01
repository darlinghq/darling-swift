// The media type and the audio properties of a CMFormatDescription, and its creation from an image buffer, written for
// Darling from Apple's public documentation over the C functions of CMFormatDescription.h. Not Apple code.

@_exported import CoreMedia // Clang module
import CoreAudio
import Foundation

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension CMFormatDescription {
  public struct MediaType: RawRepresentable, Hashable, CustomStringConvertible, Sendable {
    public let rawValue: CMMediaType
    public init(rawValue: CMMediaType) { self.rawValue = rawValue }

    public static let video = MediaType(rawValue: CMMediaType(kCMMediaType_Video))
    public static let audio = MediaType(rawValue: CMMediaType(kCMMediaType_Audio))
    public static let muxed = MediaType(rawValue: CMMediaType(kCMMediaType_Muxed))
    public static let text = MediaType(rawValue: CMMediaType(kCMMediaType_Text))
    public static let closedCaption = MediaType(rawValue: CMMediaType(kCMMediaType_ClosedCaption))
    public static let subtitle = MediaType(rawValue: CMMediaType(kCMMediaType_Subtitle))
    public static let timeCode = MediaType(rawValue: CMMediaType(kCMMediaType_TimeCode))
    public static let metadata = MediaType(rawValue: CMMediaType(kCMMediaType_Metadata))
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    public static let taggedBufferGroup = MediaType(rawValue: CMMediaType(kCMMediaType_TaggedBufferGroup))

    /// The four characters in quotes, or the number in hexadecimal if one is not printable ASCII.
    public var description: String {
      let bytes = withUnsafeBytes(of: rawValue.bigEndian) { Array($0) }
      guard bytes.allSatisfy({ 0x20...0x7e ~= $0 }) else { return String(format: "0x%08x", rawValue) }
      return "'" + String(decoding: bytes, as: UTF8.self) + "'"
    }
  }

  public var mediaType: MediaType {
    return MediaType(rawValue: CMFormatDescriptionGetMediaType(self))
  }

  public var audioStreamBasicDescription: AudioStreamBasicDescription? {
    return CMAudioFormatDescriptionGetStreamBasicDescription(self)?.pointee
  }

  /// A copy of the channel layout, if there is one.
  public var audioChannelLayout: ManagedAudioChannelLayout? {
    var size = 0
    guard let layout = CMAudioFormatDescriptionGetChannelLayout(self, &size) else { return nil }
    let copy = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
    copy.copyMemory(from: layout, byteCount: size)
    return ManagedAudioChannelLayout(
      audioChannelLayoutPointer: .init(UnsafePointer(copy.assumingMemoryBound(to: AudioChannelLayout.self))),
      deallocator: { _ in copy.deallocate() })
  }

  /// A copy of the magic cookie, if there is one.
  public var magicCookie: Data? {
    var size = 0
    guard let cookie = CMAudioFormatDescriptionGetMagicCookie(self, &size) else { return nil }
    return Data(bytes: cookie, count: size)
  }
}

public protocol _CMFormatDescriptionInitTrampoline: _CMInitTrampoline where T == CMFormatDescription {}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension _CMFormatDescriptionInitTrampoline {
  public init(imageBuffer: CVImageBuffer) throws {
    var description: CMFormatDescription?
    try check(CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, imageBuffer, &description))
    self.init(referencing: description!)
  }
}

extension CMFormatDescription: _CMFormatDescriptionInitTrampoline {
  public typealias T = CMFormatDescription
}

extension _CMInitTrampoline where Self == CMFormatDescription {
  public init(referencing description: CMFormatDescription) {
    self = description
  }
}
