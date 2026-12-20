// SPDX-License-Identifier: Apache-2.0
// VTMotionEstimationSession and VTHDRPerFrameMetadataGenerationSession, written for Darling from the public macOS 26
// SDK (VideoToolbox.swiftinterface, VTMotionEstimationSession.h, VTMotionEstimationSessionProperties.h,
// VTHDRPerFrameMetadataGenerationSession.h). Not Apple code. Both wrap C sessions that Darling does not export yet:
// without them, creating a session throws kVTCouldNotCreateInstanceErr.

@_weakLinked import CoreVideo
import CoreMedia
import Foundation

// The C session objects are CF types; the overlay holds them as AnyObject and passes them as raw pointers.
private func _vtPointer(_ object: AnyObject) -> UnsafeMutableRawPointer {
  return Unmanaged.passUnretained(object).toOpaque()
}

private func _vtTakeCreated(_ status: OSStatus, _ created: UnsafeMutableRawPointer?) throws -> AnyObject {
  guard status == noErr, let created else {
    throw _vtError(status == noErr ? OSStatus(kVTCouldNotCreateInstanceErr) : status)
  }
  return Unmanaged<AnyObject>.fromOpaque(created).takeRetainedValue()
}

// Resumes a continuation once, whether the output handler or the failed call reports first.
internal final class _VTResumeOnce<T>: @unchecked Sendable {
  private let lock = NSLock()
  private var continuation: CheckedContinuation<T, any Error>?

  init(_ continuation: CheckedContinuation<T, any Error>) {
    self.continuation = continuation
  }

  func resume(_ result: Result<T, any Error>) {
    lock.lock()
    let pending = continuation
    continuation = nil
    lock.unlock()
    pending?.resume(with: result)
  }
}

private typealias _VTMECreate = @convention(c) (
  CFAllocator?, CFDictionary?, UInt32, UInt32, UnsafeMutablePointer<UnsafeMutableRawPointer?>
) -> OSStatus
private typealias _VTMECopyAttributes = @convention(c) (
  UnsafeMutableRawPointer, UnsafeMutablePointer<Unmanaged<CFDictionary>?>
) -> OSStatus
private typealias _VTMEInvalidate = @convention(c) (UnsafeMutableRawPointer) -> Void
private typealias _VTMEOutputHandler = @convention(block) (OSStatus, UInt32, CFDictionary?, CVPixelBuffer?) -> Void
private typealias _VTMEEstimate = @convention(c) (
  UnsafeMutableRawPointer, CVPixelBuffer, CVPixelBuffer, UInt32, CFDictionary?, _VTMEOutputHandler
) -> OSStatus

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
public final class VTMotionEstimationSession: Sendable {
  // The raw values are the vector sizes, from a macOS 26.1 probe (X130): 16 and 4; 0 to 3 make no case.
  public enum BlockSize: Int, Sendable {
    case blockSize16x16 = 16
    case blockSize4x4 = 4
  }

  public struct FrameFlags: OptionSet, Sendable {
    public var rawValue: UInt32

    public init(rawValue: UInt32) {
      self.rawValue = rawValue
    }

    // kVTMotionEstimationFrameFlags_CurrentBufferWillBeNextReferenceBuffer
    public static var currentBufferWillBeNextReferenceBuffer: VTMotionEstimationSession.FrameFlags {
      return FrameFlags(rawValue: 1 << 0)
    }
  }

  public struct Motion: Sendable {
    public var _motionVector: CVReadOnlyPixelBuffer

    public var motionVector: CVReadOnlyPixelBuffer {
      return _motionVector
    }
  }

  nonisolated(unsafe) private let session: AnyObject
  public let label: String?
  private let blockSize: BlockSize
  public let useMultiPassSearch: Bool

  public init(
    width: UInt32, height: UInt32, motionVectorSize: VTMotionEstimationSession.BlockSize = .blockSize16x16,
    useMultiPassSearch: Bool = false, label: String? = nil
  ) throws {
    // macOS 26.1 throws kVTParameterErr for a 0x0 session (X130, which probed only 0x0); any zero side is rejected.
    guard width > 0, height > 0 else { throw _vtError(kVTParameterErr) }
    guard let create = _vtFunction("VTMotionEstimationSessionCreate", as: _VTMECreate.self) else {
      throw _vtError(kVTCouldNotCreateInstanceErr)
    }
    // VTMotionEstimationSessionProperties.h: the vector size option is a CFNumber, 4 or 16; 16 is the default.
    // A requested non-default option whose key VideoToolbox does not export fails the creation.
    var options: [String: Any] = [:]
    func set(_ name: String, _ value: Any, requested: Bool) throws {
      if let key = _vtConstant(name) {
        options[key as String] = value
      } else if requested {
        throw _vtError(kVTCouldNotCreateInstanceErr)
      }
    }
    try set("kVTMotionEstimationSessionCreationOption_MotionVectorSize", motionVectorSize.rawValue,
            requested: motionVectorSize != .blockSize16x16)
    try set("kVTMotionEstimationSessionCreationOption_UseMultiPassSearch", useMultiPassSearch,
            requested: useMultiPassSearch)
    if let label {
      try set("kVTMotionEstimationSessionCreationOption_Label", label, requested: true)
    }
    var created: UnsafeMutableRawPointer?
    let status = create(nil, options as CFDictionary, width, height, &created)
    self.session = try _vtTakeCreated(status, created)
    self.label = label
    self.blockSize = motionVectorSize
    self.useMultiPassSearch = useMultiPassSearch
  }

  public var motionVectorSize: VTMotionEstimationSession.BlockSize {
    get throws {
      return blockSize
    }
  }

  public var sourcePixelBufferAttributes: [String: any Sendable] {
    guard
      let copy = _vtFunction("VTMotionEstimationSessionCopySourcePixelBufferAttributes", as: _VTMECopyAttributes.self)
    else { return [:] }
    var attributes: Unmanaged<CFDictionary>?
    guard copy(_vtPointer(session), &attributes) == noErr,
      let dictionary = attributes?.takeRetainedValue() as? [String: Any]
    else { return [:] }
    // CF property list values are immutable; `any Sendable` has the same representation as Any.
    return dictionary.mapValues { unsafeBitCast($0, to: (any Sendable).self) }
  }

  public func motion(
    of currentImage: CVReadOnlyPixelBuffer, comparedTo referenceImage: CVReadOnlyPixelBuffer,
    flags: VTMotionEstimationSession.FrameFlags = .init(rawValue: 0)
  ) async throws -> VTMotionEstimationSession.Motion {
    guard let estimate = _vtFunction("VTMotionEstimationSessionEstimateMotionVectors", as: _VTMEEstimate.self) else {
      throw _vtError(kVTInvalidSessionErr)
    }
    let session = _vtPointer(self.session)
    return try await withCheckedThrowingContinuation { continuation in
      let once = _VTResumeOnce(continuation)
      let status = referenceImage.withUnsafeBuffer { reference in
        currentImage.withUnsafeBuffer { current in
          estimate(session, reference, current, flags.rawValue, nil) { status, _, _, vectors in
            if status == noErr, let vectors {
              once.resume(.success(Motion(_motionVector: CVReadOnlyPixelBuffer(unsafeBuffer: vectors))))
            } else {
              once.resume(.failure(_vtError(status == noErr ? OSStatus(kVTParameterErr) : status)))
            }
          }
        }
      }
      if status != noErr {
        once.resume(.failure(_vtError(status)))
      }
    }
  }

  deinit {
    _vtFunction("VTMotionEstimationSessionInvalidate", as: _VTMEInvalidate.self)?(_vtPointer(session))
  }
}

private typealias _VTHDRCreate = @convention(c) (
  CFAllocator?, Float, CFDictionary?, UnsafeMutablePointer<UnsafeMutableRawPointer?>
) -> OSStatus
private typealias _VTHDRAttach = @convention(c) (UnsafeMutableRawPointer, CVPixelBuffer, DarwinBoolean) -> OSStatus

@available(macOS 15.0, iOS 18.0, tvOS 18.0, visionOS 2.0, *)
@available(watchOS, unavailable)
public class VTHDRPerFrameMetadataGenerationSession {
  // The raw value is 1, from a macOS 26.1 probe (X130); 0 and 2 make no case.
  public enum HDRFormat: Int, Sendable {
    case dolbyVision = 1
  }

  private let session: AnyObject

  public init(framesPerSecond: Float, hdrFormats: [VTHDRPerFrameMetadataGenerationSession.HDRFormat]? = nil) throws {
    // macOS 26.1 throws kVTParameterErr for 0 and -1 frames per second (X130); NaN is rejected too.
    guard framesPerSecond > 0 else { throw _vtError(kVTParameterErr) }
    guard let create = _vtFunction("VTHDRPerFrameMetadataGenerationSessionCreate", as: _VTHDRCreate.self) else {
      throw _vtError(kVTCouldNotCreateInstanceErr)
    }
    var options: [String: Any]?
    if let hdrFormats {
      guard let key = _vtConstant("kVTHDRPerFrameMetadataGenerationOptionsKey_HDRFormats"),
        let dolbyVision = _vtConstant("kVTHDRPerFrameMetadataGenerationHDRFormatType_DolbyVision")
      else { throw _vtError(kVTCouldNotCreateInstanceErr) }
      options = [key as String: hdrFormats.map { format -> CFString in
        switch format {
        case .dolbyVision: return dolbyVision
        }
      }]
    }
    var created: UnsafeMutableRawPointer?
    let status = create(nil, framesPerSecond, options.map { $0 as CFDictionary }, &created)
    self.session = try _vtTakeCreated(status, created)
  }

  public func attachMetadata(to: CVPixelBuffer, sceneChange: Bool = false) throws {
    guard let attach = _vtFunction("VTHDRPerFrameMetadataGenerationSessionAttachMetadata", as: _VTHDRAttach.self)
    else { throw _vtError(kVTInvalidSessionErr) }
    let status = attach(_vtPointer(session), to, DarwinBoolean(sceneChange))
    if status != noErr {
      throw _vtError(status)
    }
  }
}

@available(*, unavailable)
extension VTHDRPerFrameMetadataGenerationSession: Sendable {}
