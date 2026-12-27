// CMBlockBuffer's Swift API, written for Darling from Apple's public documentation over the C functions of
// CMBlockBuffer.h. Not Apple code.

@_exported import CoreMedia // Clang module
import Foundation

/// A block buffer, or a range of one. Indices are byte offsets into the data of `owner`, also in a slice.
@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
public protocol CMBlockBufferProtocol {
  var owner: CMBlockBuffer { get }
  var startIndex: Int { get }
  var endIndex: Int { get }
}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension CMBlockBufferProtocol {
  public var dataLength: Int {
    return endIndex - startIndex
  }

  public subscript(bounds: Range<Int>) -> CMBlockBuffer.Slice {
    // QUIRK: a slice of a slice may reach past it, only the range of the owner counts. Not documented. Evidence:
    // black-box observation on macOS 26.7.3 (tier 2). Test: overlays/tests/coremedia_block_buffer.swift.
    precondition(bounds.lowerBound >= 0 && bounds.upperBound <= owner.endIndex, "Range out of bounds")
    return CMBlockBuffer.Slice(owner: owner, startIndex: bounds.lowerBound, endIndex: bounds.upperBound)
  }

  /// Copies all of the data; `destination` must have room for it.
  public func copyDataBytes(to destination: UnsafeMutableRawBufferPointer) throws {
    guard let bytes = destination.baseAddress else { throw statusError(kCMBlockBufferBadPointerParameterErr) }
    precondition(destination.count >= dataLength, "The destination is smaller than the data")
    try check(CMBlockBufferCopyDataBytes(owner, startIndex, dataLength, bytes))
  }

  /// Replaces the first bytes of the data; `sourceBytes` must not be longer than it.
  /// Differs from macOS: that replaces all of the data, and reads past the end of a shorter `sourceBytes`.
  public func replaceDataBytes(with sourceBytes: UnsafeRawBufferPointer) throws {
    guard let bytes = sourceBytes.baseAddress else { throw statusError(kCMBlockBufferBadPointerParameterErr) }
    precondition(sourceBytes.count <= dataLength, "The source is larger than the data")
    try check(CMBlockBufferReplaceDataBytes(bytes, owner, startIndex, sourceBytes.count))
  }
}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension CMBlockBuffer: CMBlockBufferProtocol {
  public struct Flags: OptionSet {
    public let rawValue: CMBlockBufferFlags
    public init(rawValue: CMBlockBufferFlags) { self.rawValue = rawValue }

    public static let assureMemoryNow = Flags(rawValue: CMBlockBufferFlags(kCMBlockBufferAssureMemoryNowFlag))
    public static let alwaysCopyData = Flags(rawValue: CMBlockBufferFlags(kCMBlockBufferAlwaysCopyDataFlag))
    public static let dontOptimizeDepth = Flags(rawValue: CMBlockBufferFlags(kCMBlockBufferDontOptimizeDepthFlag))
    public static let permitEmptyReference = Flags(rawValue: CMBlockBufferFlags(kCMBlockBufferPermitEmptyReferenceFlag))
  }

  public struct Slice: CMBlockBufferProtocol {
    public let owner: CMBlockBuffer
    public let startIndex: Int
    public let endIndex: Int
  }

  public var owner: CMBlockBuffer { return self }
  public var startIndex: Int { return 0 }
  public var endIndex: Int { return CMBlockBufferGetDataLength(self) }
}

public protocol _CMBlockBufferInitTrampoline: _CMInitTrampoline where T == CMBlockBuffer {}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension _CMBlockBufferInitTrampoline {
  public init(length: Int, allocator: CFAllocator? = kCFAllocatorDefault, range: Range<Int>? = nil,
              flags: CMBlockBuffer.Flags = []) throws {
    var buffer: CMBlockBuffer?
    try check(CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, nil, length, allocator, nil,
                                                 range?.lowerBound ?? 0, range?.count ?? length, flags.rawValue, &buffer))
    self.init(referencing: buffer!)
  }

  /// As in CMBlockBufferCreateWithBufferReference, an empty slice stands for the data from there to the end.
  public init<Buffer: CMBlockBufferProtocol>(bufferReference: Buffer, flags: CMBlockBuffer.Flags = []) throws {
    var buffer: CMBlockBuffer?
    try check(CMBlockBufferCreateWithBufferReference(kCFAllocatorDefault, bufferReference.owner,
                                                     bufferReference.startIndex, bufferReference.dataLength,
                                                     flags.rawValue, &buffer))
    self.init(referencing: buffer!)
  }
}

extension CMBlockBuffer: _CMBlockBufferInitTrampoline {
  public typealias T = CMBlockBuffer
}

extension _CMInitTrampoline where Self == CMBlockBuffer {
  public init(referencing buffer: CMBlockBuffer) {
    self = buffer
  }
}
