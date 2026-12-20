// SPDX-License-Identifier: Apache-2.0
// VTRAWProcessingSession's Swift API, written for Darling from the public macOS 26 SDK (VideoToolbox.swiftinterface,
// VTRAWProcessingSession.h, VTRAWProcessingProperties.h). Not Apple code. Darling does not export
// VTRAWProcessingSessionCreate yet, so creating a session throws kVTCouldNotFindExtensionErr. Turning the C
// parameter dictionaries into Parameter values is not implemented: processingParameters throws
// kVTPropertyNotSupportedErr and parameters() finishes without elements.

import CoreMedia
import Foundation
import Metal

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension VTRAWProcessingSession {
  public enum Parameter: Equatable, Sendable {
    case bool(VTRAWProcessingSession.Parameter.BooleanParameter)
    case int(VTRAWProcessingSession.Parameter.IntegerParameter)
    case float(VTRAWProcessingSession.Parameter.FloatParameter)
    case list(VTRAWProcessingSession.Parameter.ListParameter)
    case subgroup(details: VTRAWProcessingSession.Parameter.Details, elements: [VTRAWProcessingSession.Parameter])

    public struct Details: Equatable, Sendable {
      public let name: String
      public let description: String
      public let isEnabled: Bool

      public static func == (a: Details, b: Details) -> Bool {
        return a.name == b.name && a.description == b.description && a.isEnabled == b.isEnabled
      }
    }

    public struct Values<Value>: Equatable, Sendable where Value: Equatable, Value: Sendable {
      public let initial: Value
      public let current: Value
      public let neutral: Value?
      public let camera: Value?
      public let minimum: Value?
      public let maximum: Value?

      public static func == (a: Values<Value>, b: Values<Value>) -> Bool {
        return a.initial == b.initial && a.current == b.current && a.neutral == b.neutral && a.camera == b.camera
          && a.minimum == b.minimum && a.maximum == b.maximum
      }
    }

    public struct BooleanParameter: Equatable, Sendable {
      public let details: Details
      public let values: Values<Bool>
      public let key: String

      public static func == (a: BooleanParameter, b: BooleanParameter) -> Bool {
        return a.details == b.details && a.values == b.values && a.key == b.key
      }
    }

    public struct IntegerParameter: Equatable, Sendable {
      public let details: Details
      public let values: Values<Int>
      public let key: String

      public static func == (a: IntegerParameter, b: IntegerParameter) -> Bool {
        return a.details == b.details && a.values == b.values && a.key == b.key
      }
    }

    public struct FloatParameter: Equatable, Sendable {
      public let details: Details
      public let values: Values<Float>
      public let key: String

      public static func == (a: FloatParameter, b: FloatParameter) -> Bool {
        return a.details == b.details && a.values == b.values && a.key == b.key
      }
    }

    public struct ListParameter: Equatable, Sendable {
      public struct Element: Equatable, Sendable {
        public let id: Int
        public let details: Details

        public static func == (a: Element, b: Element) -> Bool {
          return a.id == b.id && a.details == b.details
        }
      }

      public let details: Details
      public let values: Values<Int>
      public let elements: [Element]
      public let key: String

      public static func == (a: ListParameter, b: ListParameter) -> Bool {
        return a.details == b.details && a.values == b.values && a.elements == b.elements && a.key == b.key
      }
    }

    public static func == (a: Parameter, b: Parameter) -> Bool {
      switch (a, b) {
      case let (.bool(x), .bool(y)): return x == y
      case let (.int(x), .int(y)): return x == y
      case let (.float(x), .float(y)): return x == y
      case let (.list(x), .list(y)): return x == y
      case let (.subgroup(xd, xe), .subgroup(yd, ye)): return xd == yd && xe == ye
      default: return false
      }
    }
  }
}

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
public protocol _VTRAWProcessingSessionInitTrampoline: _VTInitTrampoline where Self.T == VTRAWProcessingSession {}

private typealias _VTRAWCreate = @convention(c) (
  CFAllocator?, CMFormatDescription, CFDictionary?, CFDictionary?,
  UnsafeMutablePointer<Unmanaged<VTRAWProcessingSession>?>
) -> OSStatus
private typealias _VTRAWOutputHandler = @convention(block) (OSStatus, CVPixelBuffer?) -> Void
private typealias _VTRAWProcessFrame = @convention(c) (
  VTRAWProcessingSession, CVPixelBuffer, CFDictionary?, _VTRAWOutputHandler
) -> OSStatus
private typealias _VTRAWSetParameters = @convention(c) (VTRAWProcessingSession, CFDictionary) -> OSStatus

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension _VTRAWProcessingSessionInitTrampoline {
  public init(formatDescription: CMFormatDescription, outputPixelBufferAttributes: [String: any Sendable]) throws {
    guard let create = _vtFunction("VTRAWProcessingSessionCreate", as: _VTRAWCreate.self) else {
      throw _vtError(kVTCouldNotFindExtensionErr)
    }
    var created: Unmanaged<VTRAWProcessingSession>?
    let status = create(nil, formatDescription, outputPixelBufferAttributes as CFDictionary, nil, &created)
    guard status == noErr, let created else {
      throw _vtError(status == noErr ? OSStatus(kVTCouldNotCreateInstanceErr) : status)
    }
    self.init(referencing: created.takeRetainedValue())
  }
}

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension VTRAWProcessingSession: _VTRAWProcessingSessionInitTrampoline {
  public typealias T = VTRAWProcessingSession
}

// Witness for init(referencing:): a CF type has no designated initializer to declare in an extension. Emitted into
// clients, as macOS exports no symbol for it.
@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension _VTInitTrampoline where Self == VTRAWProcessingSession {
  @_alwaysEmitIntoClient
  public init(referencing session: VTRAWProcessingSession) {
    self = session
  }
}

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension VTRAWProcessingSession: @unchecked Sendable {
  public var processingParameters: [VTRAWProcessingSession.Parameter] {
    get throws {
      throw _vtError(kVTPropertyNotSupportedErr)
    }
  }

  public func parameters() -> any AsyncSequence<[VTRAWProcessingSession.Parameter], Never> {
    return AsyncStream<[VTRAWProcessingSession.Parameter]> { $0.finish() }
  }

  public func updateParameter(values: [String: Any]) throws {
    guard let set = _vtFunction("VTRAWProcessingSessionSetProcessingParameters", as: _VTRAWSetParameters.self) else {
      throw _vtError(kVTInvalidSessionErr)
    }
    let status = set(self, values as CFDictionary)
    if status != noErr {
      throw _vtError(status)
    }
  }
}

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension VTRAWProcessingSession {
  public func process(frame: CVPixelBuffer) async throws -> CVPixelBuffer {
    guard let processFrame = _vtFunction("VTRAWProcessingSessionProcessFrame", as: _VTRAWProcessFrame.self) else {
      throw _vtError(kVTInvalidSessionErr)
    }
    return try await withCheckedThrowingContinuation { continuation in
      let lock = NSLock()
      nonisolated(unsafe) var pending: CheckedContinuation<CVPixelBuffer, any Error>? = continuation
      let resume = { (result: Result<CVPixelBuffer, any Error>) in
        lock.lock()
        let target = pending
        pending = nil
        lock.unlock()
        target?.resume(with: result)
      }
      let status = processFrame(self, frame, nil) { status, processed in
        if status == noErr, let processed {
          resume(.success(processed))
        } else {
          resume(.failure(_vtError(status == noErr ? OSStatus(kVTParameterErr) : status)))
        }
      }
      if status != noErr {
        resume(.failure(_vtError(status)))
      }
    }
  }
}

@available(macOS 15.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(iOS, unavailable)
@available(visionOS, unavailable)
extension VTRAWProcessingSession {
  // kVTRAWProcessingPropertyKey_MetalDeviceRegistryID holds the device's registryID (uint64).
  public var metalDevice: (any MTLDevice)? {
    get {
      guard let key = _vtConstant("kVTRAWProcessingPropertyKey_MetalDeviceRegistryID") else { return nil }
      var value: Unmanaged<CFTypeRef>?
      let status = withUnsafeMutablePointer(to: &value) { VTSessionCopyProperty(self, key, nil, $0) }
      guard status == noErr, let registryID = (value?.takeRetainedValue() as? NSNumber)?.unsignedLongLongValue else {
        return nil
      }
      return MTLCopyAllDevices().first { $0.registryID == registryID }
    }
    set(newValue) {
      guard let key = _vtConstant("kVTRAWProcessingPropertyKey_MetalDeviceRegistryID") else { return }
      _ = VTSessionSetProperty(self, key, newValue.map { NSNumber(value: $0.registryID) })
    }
  }
}
