// SPDX-License-Identifier: Apache-2.0
// The Swift refinements of the frame processor API (VTFrameProcessor*.h, NS_REFINED_FOR_SWIFT members), written for
// Darling from the public macOS 26 SDK interface and headers. Not Apple code.

@_weakLinked import CoreVideo
import CoreMedia
import Foundation

private func _pixelFormats(_ numbers: [NSNumber]) -> [OSType] {
  return numbers.map { $0.unsignedIntValue }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTFrameProcessorConfiguration {
  // The optional requirements read as nil when the configuration does not implement them.
  public var nextFrameCount: Int? {
    return self.__nextFrameCount
  }

  public var previousFrameCount: Int? {
    return self.__previousFrameCount
  }

  public static var maximumDimensions: CMVideoDimensions? {
    return self.__maximumDimensions
  }

  public static var minimumDimensions: CMVideoDimensions? {
    return self.__minimumDimensions
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTFrameProcessorParameters {
  public var destinationFrame: VTFrameProcessorFrame? {
    return self.__destinationFrame
  }

  public var destinationFrames: [VTFrameProcessorFrame]? {
    return self.__destinationFrames
  }
}

@available(macOS 26.0, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTTemporalNoiseFilterConfiguration {
  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }

  public class var supportedSourcePixelFormats: [OSType] {
    return _pixelFormats(self.__supportedSourcePixelFormats)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTLowLatencyFrameInterpolationConfiguration {
  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTLowLatencyFrameInterpolationParameters {
  public convenience init?(
    sourceFrame: VTFrameProcessorFrame, previousFrame: VTFrameProcessorFrame, interpolationPhase: [Float],
    destinationFrames: [VTFrameProcessorFrame]
  ) {
    self.init(
      __sourceFrame: sourceFrame, previousFrame: previousFrame,
      interpolationPhase: interpolationPhase.map { NSNumber(value: $0) }, destinationFrames: destinationFrames)
  }

  public var interpolationPhase: [Float] {
    return self.__interpolationPhase.map { $0.floatValue }
  }
}

@available(macOS 15.4, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTFrameRateConversionConfiguration {
  @available(iOS, unavailable)
  @available(macOS, introduced: 15.4, deprecated: 15.4, message: "use supportedPixelFormats: [OSType] instead")
  public var frameSupportedPixelFormats: [NSNumber] {
    return self.__frameSupportedPixelFormats
  }

  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 15.4, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTFrameRateConversionParameters {
  public convenience init?(
    sourceFrame: VTFrameProcessorFrame, nextFrame: VTFrameProcessorFrame, opticalFlow: VTFrameProcessorOpticalFlow?,
    interpolationPhase: [Float], submissionMode: VTFrameRateConversionParameters.SubmissionMode,
    destinationFrames: [VTFrameProcessorFrame]
  ) {
    self.init(
      __sourceFrame: sourceFrame, nextFrame: nextFrame, opticalFlow: opticalFlow,
      interpolationPhase: interpolationPhase.map { NSNumber(value: $0) }, submissionMode: submissionMode,
      destinationFrames: destinationFrames)
  }

  public var interpolationPhase: [Float] {
    return self.__interpolationPhase.map { $0.floatValue }
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTLowLatencySuperResolutionScalerConfiguration {
  public class func supportedScaleFactors(frameWidth: Int, frameHeight: Int) -> [Float] {
    return self.__supportedScaleFactors(forFrameWidth: frameWidth, frameHeight: frameHeight).map { $0.floatValue }
  }

  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 26.0, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTSuperResolutionScalerConfiguration {
  public class var supportedScaleFactors: [Int] {
    return self.__supportedScaleFactors.map { $0.integerValue }
  }

  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 15.4, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTOpticalFlowConfiguration {
  @available(iOS, unavailable)
  @available(macOS, introduced: 15.4, deprecated: 15.4, message: "use supportedPixelFormats: [OSType] instead")
  public var frameSupportedPixelFormats: [NSNumber] {
    return self.__frameSupportedPixelFormats
  }

  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 15.4, iOS 26.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
extension VTMotionBlurConfiguration {
  @available(iOS, unavailable)
  @available(macOS, introduced: 15.4, deprecated: 15.4, message: "use supportedPixelFormats: [OSType] instead")
  public var frameSupportedPixelFormats: [NSNumber] {
    return self.__frameSupportedPixelFormats
  }

  public var supportedPixelFormats: [OSType] {
    return _pixelFormats(self.__frameSupportedPixelFormats)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTFrameProcessorFrame {
  public struct ReadOnlyFrame: Sendable {
    public var frame: CVReadOnlyPixelBuffer
    public var timeStamp: CMTime

    public init(frame: CVReadOnlyPixelBuffer, timeStamp: CMTime) {
      self.frame = frame
      self.timeStamp = timeStamp
    }
  }
}

private let _frameOutputSelector = NSSelectorFromString("processWithParameters:frameOutputHandler:")

// VTFrameProcessorProcessingError in the SDK's VTFrameProcessorErrors.h; Darling's header declares no codes.
private let _vtFrameProcessorProcessingError = -19740

@available(macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0, *)
@available(watchOS, unavailable)
extension VTFrameProcessor {
  // GUESS: each frameOutputHandler call is taken to describe the destination frame whose presentation time stamp it
  // reports (the only frame when the parameters have a single destination); asked as a Mac probe.
  public func process(parameters: any VTFrameProcessorParameters)
    -> some AsyncSequence<VTFrameProcessorFrame.ReadOnlyFrame, any Error>
  {
    typealias Stream = AsyncThrowingStream<VTFrameProcessorFrame.ReadOnlyFrame, any Error>
    return Stream(bufferingPolicy: .unbounded) { (continuation: Stream.Continuation) in
      guard #_hasSymbol(CVReadOnlyPixelBuffer.init(unsafeBuffer:)), self.responds(to: _frameOutputSelector) else {
        continuation.finish(
          throwing: NSError(domain: VTFrameProcessorErrorDomain, code: _vtFrameProcessorProcessingError))
        return
      }
      self.__process(with: parameters) { processed, timeStamp, isLast, error in
        if let error {
          continuation.finish(throwing: error)
          return
        }
        let candidates = processed.destinationFrames ?? processed.destinationFrame.map { [$0] } ?? []
        let matched = candidates.first { CMTimeCompare($0.presentationTimeStamp, timeStamp) == 0 }
          ?? (candidates.count == 1 ? candidates[0] : nil)
        guard let match = matched else {
          // VTFrameProcessorInvalidParameterError: the output names no destination frame of the parameters.
          continuation.finish(throwing: NSError(domain: VTFrameProcessorErrorDomain, code: -19741))
          return
        }
        continuation.yield(.init(frame: CVReadOnlyPixelBuffer(unsafeBuffer: match.buffer), timeStamp: timeStamp))
        if isLast {
          continuation.finish()
        }
      }
    }
  }
}
