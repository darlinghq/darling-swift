// SPDX-License-Identifier: Apache-2.0
// libswiftVideoToolbox under Darling: the value types, the frame processor refinements, and the session APIs whose C
// functions Darling does not export (they fail with VideoToolbox error statuses). Marker: SWIFTOVL-VIDEOTOOLBOX-8D4B
import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox

var failures = 0
// A crash in the guest must not lose the lines already printed: stdout is a pipe there.
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func status(of error: Error) -> Int? {
    let ns = error as NSError
    // Darling's NSError header declares domain and code as methods.
    return ns.domain() == NSOSStatusErrorDomain ? ns.code() : nil
}

func exported(_ name: String) -> Bool {
    return dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil
}

// Value types
let flags = VTMotionEstimationSession.FrameFlags.currentBufferWillBeNextReferenceBuffer
check(flags.rawValue == 1, "FrameFlags.currentBufferWillBeNextReferenceBuffer is 1 << 0")
check(VTMotionEstimationSession.FrameFlags(rawValue: 3).contains(flags), "FrameFlags is an OptionSet")
check(VTMotionEstimationSession.FrameFlags().isEmpty, "FrameFlags() is empty")
// Known answers from macOS 26.1 (X130).
check(VTMotionEstimationSession.BlockSize.blockSize16x16.rawValue == 16
      && VTMotionEstimationSession.BlockSize.blockSize4x4.rawValue == 4, "BlockSize raw values are 16 and 4")
check((0...3).allSatisfy { VTMotionEstimationSession.BlockSize(rawValue: $0) == nil }, "BlockSize(rawValue:) 0...3 is nil")
check(VTHDRPerFrameMetadataGenerationSession.HDRFormat.dolbyVision.rawValue == 1
      && VTHDRPerFrameMetadataGenerationSession.HDRFormat(rawValue: 0) == nil
      && VTHDRPerFrameMetadataGenerationSession.HDRFormat(rawValue: 2) == nil, "HDRFormat.dolbyVision is 1, its only case")

for (width, height): (UInt32, UInt32) in [(0, 0), (64, 0), (0, 64)] {
    do {
        _ = try VTMotionEstimationSession(width: width, height: height)
        check(false, "VTMotionEstimationSession(width: \(width), height: \(height)) throws")
    } catch {
        check(status(of: error) == Int(kVTParameterErr),
              "VTMotionEstimationSession \(width)x\(height) throws kVTParameterErr: \(error)")
    }
}
for fps: Float in [0, -1] {
    do {
        _ = try VTHDRPerFrameMetadataGenerationSession(framesPerSecond: fps)
        check(false, "VTHDRPerFrameMetadataGenerationSession(framesPerSecond: \(fps)) throws")
    } catch {
        check(status(of: error) == Int(kVTParameterErr), "HDR session at \(fps) fps throws kVTParameterErr: \(error)")
    }
}

// Sessions over C functions Darling does not export
if exported("VTMotionEstimationSessionCreate") {
    print("skip: VideoToolbox exports VTMotionEstimationSessionCreate")
} else {
    do {
        _ = try VTMotionEstimationSession(width: 64, height: 64)
        check(false, "VTMotionEstimationSession init throws without the C session")
    } catch {
        check(status(of: error) == Int(kVTCouldNotCreateInstanceErr), "VTMotionEstimationSession init: \(error)")
    }
}
if exported("VTHDRPerFrameMetadataGenerationSessionCreate") {
    print("skip: VideoToolbox exports VTHDRPerFrameMetadataGenerationSessionCreate")
} else {
    do {
        _ = try VTHDRPerFrameMetadataGenerationSession(framesPerSecond: 30, hdrFormats: [.dolbyVision])
        check(false, "VTHDRPerFrameMetadataGenerationSession init throws without the C session")
    } catch {
        check(status(of: error) == Int(kVTCouldNotCreateInstanceErr), "VTHDRPerFrameMetadataGenerationSession init: \(error)")
    }
}

var format: CMFormatDescription?
check(CMVideoFormatDescriptionCreate(nil, CMVideoCodecType(kCMVideoCodecType_JPEG), 64, 64, nil, &format) == noErr && format != nil,
      "JPEG video format description")
if let format {
    if exported("VTCopyVideoDecoderExtensionProperties") {
        print("skip: VideoToolbox exports VTCopyVideoDecoderExtensionProperties")
    } else {
        do {
            _ = try VTVideoDecoderExtensionProperties(format)
            check(false, "VTVideoDecoderExtensionProperties throws")
        } catch {
            check(status(of: error) == Int(kVTCouldNotFindExtensionErr), "VTVideoDecoderExtensionProperties: \(error)")
        }
    }
    if !exported("VTCopyRAWProcessorExtensionProperties") {
        do {
            _ = try VTRAWProcessorExtensionProperties(format)
            check(false, "VTRAWProcessorExtensionProperties throws")
        } catch {
            check(status(of: error) == Int(kVTCouldNotFindExtensionErr), "VTRAWProcessorExtensionProperties: \(error)")
        }
    }
    if !exported("VTRAWProcessingSessionCreate") {
        do {
            _ = try VTRAWProcessingSession(formatDescription: format, outputPixelBufferAttributes: [:])
            check(false, "VTRAWProcessingSession init throws")
        } catch {
            check(status(of: error) == Int(kVTCouldNotCreateInstanceErr), "VTRAWProcessingSession init: \(error)")
        }
    }
    check((VTRAWProcessingSession.self as Any) is any _VTRAWProcessingSessionInitTrampoline.Type,
          "VTRAWProcessingSession conforms to _VTRAWProcessingSessionInitTrampoline")

    var session: VTDecompressionSession?
    let created = VTDecompressionSessionCreate(allocator: nil, formatDescription: format, decoderSpecification: nil,
                                               imageBufferAttributes: nil, decompressionSessionOut: &session)
    check((created == noErr) == (session != nil), "VTDecompressionSessionCreate(allocator:...) status \(created)")
    if let session { VTDecompressionSessionInvalidate(session) }
}

var compression: VTCompressionSession?
let made = VTCompressionSessionCreate(nil, 64, 64, CMVideoCodecType(kCMVideoCodecType_H264), nil, nil, nil, nil, nil,
                                      &compression)
if made == noErr, let compression {
    // Known answer from macOS 26.1 (X130): noErr, then the handler reports -12782 with no sample buffer.
    let handled = DispatchSemaphore(value: 0)
    nonisolated(unsafe) var handlerStatus: OSStatus?
    nonisolated(unsafe) var handlerBuffer: CMSampleBuffer?
    var infoFlags: VTEncodeInfoFlags = .frameDropped
    let encoded = VTCompressionSessionEncodeMultiImageFrame(
        compression, taggedBuffers: [], presentationTimeStamp: .zero, duration: kCMTimeInvalid, frameProperties: nil,
        infoFlagsOut: &infoFlags) { status, _, buffer in
            handlerStatus = status
            handlerBuffer = buffer
            handled.signal()
        }
    let answered = handled.wait(timeout: .now() + 5) == .success
    check(infoFlags == .asynchronous, "VTCompressionSessionEncodeMultiImageFrame sets infoFlagsOut to .asynchronous")
    check(encoded == noErr && answered && handlerStatus == -12782 && handlerBuffer == nil,
          "VTCompressionSessionEncodeMultiImageFrame returns noErr, the handler reports -12782 (\(encoded), \(String(describing: handlerStatus)))")
    VTCompressionSessionInvalidate(compression)
} else {
    print("skip: no H.264 compression session (\(made))")
}

// Frame processor refinements, through test classes with known values: Darling's own configuration classes report
// unsupported and return nil from their initializers.
final class FullConfiguration: NSObject, VTFrameProcessorConfiguration {
    static var isSupported: Bool { return true }
    var __frameSupportedPixelFormats: [NSNumber] { return [NSNumber(value: 0x42475241 as UInt32), NSNumber(value: 7 as UInt32)] }
    var sourcePixelBufferAttributes: [String: Any] { return [:] }
    var destinationPixelBufferAttributes: [String: Any] { return [:] }
    var __nextFrameCount: Int { return 2 }
    var __previousFrameCount: Int { return 1 }
    static var __maximumDimensions: CMVideoDimensions { return CMVideoDimensions(width: 640, height: 480) }
    static var __minimumDimensions: CMVideoDimensions { return CMVideoDimensions(width: 16, height: 8) }
}

final class MinimalConfiguration: NSObject, VTFrameProcessorConfiguration {
    static var isSupported: Bool { return false }
    var __frameSupportedPixelFormats: [NSNumber] { return [] }
    var sourcePixelBufferAttributes: [String: Any] { return [:] }
    var destinationPixelBufferAttributes: [String: Any] { return [:] }
}

final class ArrayParameters: NSObject, VTFrameProcessorParameters {
    let sourceFrame: VTFrameProcessorFrame
    let __destinationFrames: [VTFrameProcessorFrame]
    init(_ source: VTFrameProcessorFrame, _ destinations: [VTFrameProcessorFrame]) {
        sourceFrame = source
        __destinationFrames = destinations
    }
}

final class SingleParameters: NSObject, VTFrameProcessorParameters {
    let sourceFrame: VTFrameProcessorFrame
    let __destinationFrame: VTFrameProcessorFrame
    init(_ source: VTFrameProcessorFrame, _ destination: VTFrameProcessorFrame) {
        sourceFrame = source
        __destinationFrame = destination
    }
}

let full = FullConfiguration()
let minimal = MinimalConfiguration()
check(full.nextFrameCount == 2 && full.previousFrameCount == 1, "nextFrameCount/previousFrameCount read the optional requirements")
check(minimal.nextFrameCount == nil && minimal.previousFrameCount == nil, "unimplemented frame counts are nil")
check(FullConfiguration.maximumDimensions?.width == 640 && FullConfiguration.minimumDimensions?.height == 8,
      "maximumDimensions/minimumDimensions read the optional class requirements")
check(MinimalConfiguration.maximumDimensions == nil && MinimalConfiguration.minimumDimensions == nil,
      "unimplemented dimensions are nil")

if NSClassFromString("VTTemporalNoiseFilterConfiguration") == nil {
    print("skip: this VideoToolbox has no VTTemporalNoiseFilterConfiguration")
} else if !VTTemporalNoiseFilterConfiguration.isSupported {
    check(VTTemporalNoiseFilterConfiguration(frameWidth: 64, frameHeight: 64,
                                             sourcePixelFormat: OSType(kCVPixelFormatType_32BGRA)) == nil,
          "an unsupported temporal noise filter has no configuration")
} else if let config = VTTemporalNoiseFilterConfiguration(frameWidth: 64, frameHeight: 64,
                                                          sourcePixelFormat: OSType(kCVPixelFormatType_32BGRA)) {
    check(config.supportedPixelFormats == config.__frameSupportedPixelFormats.map { $0.unsignedIntValue },
          "TNF supportedPixelFormats mirrors frameSupportedPixelFormats")
}

func makeBuffer() -> CVPixelBuffer? {
    var created: Unmanaged<CVPixelBuffer>?
    guard CVPixelBufferCreate(nil, 64, 64, OSType(kCVPixelFormatType_32BGRA), nil, &created) == kCVReturnSuccess
    else { return nil }
    return created?.takeRetainedValue()
}

if NSClassFromString("VTFrameProcessorFrame") == nil || NSClassFromString("VTFrameProcessor") == nil {
    print("skip: this VideoToolbox has no frame processor classes")
} else if let input = makeBuffer(), let output = makeBuffer(),
          let source = VTFrameProcessorFrame(buffer: input, presentationTimeStamp: .zero),
          let destination = VTFrameProcessorFrame(buffer: output, presentationTimeStamp: CMTime(value: 1, timescale: 30)) {
    let array = ArrayParameters(source, [destination])
    let single = SingleParameters(source, destination)
    check(array.destinationFrames?.first === destination && array.destinationFrame == nil,
          "destinationFrames reads the optional requirement, destinationFrame is nil when not implemented")
    check(single.destinationFrame === destination && single.destinationFrames == nil,
          "destinationFrame reads the optional requirement, destinationFrames is nil when not implemented")

    let processor = VTFrameProcessor()
    if processor.responds(to: NSSelectorFromString("processWithParameters:frameOutputHandler:")) {
        print("skip: VTFrameProcessor implements frameOutputHandler")
    } else {
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var thrown: Error?
        nonisolated(unsafe) var yielded = 0
        Task {
            do {
                for try await _ in processor.process(parameters: array) { yielded += 1 }
            } catch {
                thrown = error
            }
            done.signal()
        }
        done.wait()
        let ns = thrown as NSError?
        check(yielded == 0 && ns?.domain() == VTFrameProcessorErrorDomain && ns?.code() == -19740,
              "process(parameters:) fails without frameOutputHandler: \(String(describing: thrown))")
    }
} else {
    check(false, "frame processor frames from pixel buffers")
}

// The initializing entry points (`fc`) of the parameter classes' convenience initializers, called on a stand-in
// receiver (Darling has neither class). They take the allocated object as the swiftself context and consume it. The
// bitcast closure copies its context (one retain, released when the closure dies) and the entry point releases the
// receiver once, so the receiver gets exactly one passRetained: a second one leaks it.
final class FakeParameters {
    let succeed: Bool
    var source: AnyObject?, other: AnyObject?, flow: AnyObject?, phase: [Float] = [], mode = 0, frames: [AnyObject] = []
    init(succeed: Bool) { self.succeed = succeed }

    func record(_ source: AnyObject, _ other: AnyObject, _ phase: NSArray, _ frames: NSArray) -> Bool {
        self.source = source
        self.other = other
        self.phase = phase.map { ($0 as! NSNumber).floatValue }
        self.frames = frames.map { $0 as AnyObject }
        return succeed
    }
}

// The fake initializers are plain C functions, not @objc Swift methods: Swift does not give a method named init...
// the init family's conventions, so its thunk keeps self (the entry point's retain leaks) and autoreleases the
// result. A real Objective-C init consumes the receiver and returns it (or nil) at +1, which these do by hand.
let fakeRateInit: @convention(c) (UnsafeRawPointer, Selector, AnyObject, AnyObject, AnyObject?, NSArray, Int, NSArray)
    -> UnsafeMutableRawPointer? = { raw, _, source, next, flow, phase, mode, frames in
    let me = Unmanaged<FakeParameters>.fromOpaque(raw).takeRetainedValue()
    me.mode = mode
    me.flow = flow
    return me.record(source, next, phase, frames) ? Unmanaged.passRetained(me).toOpaque() : nil
}
let fakeInterpolationInit: @convention(c) (UnsafeRawPointer, Selector, AnyObject, AnyObject, NSArray, NSArray)
    -> UnsafeMutableRawPointer? = { raw, _, source, previous, phase, frames in
    let me = Unmanaged<FakeParameters>.fromOpaque(raw).takeRetainedValue()
    return me.record(source, previous, phase, frames) ? Unmanaged.passRetained(me).toOpaque() : nil
}
precondition(class_addMethod(
    FakeParameters.self, NSSelectorFromString("initWithSourceFrame:nextFrame:opticalFlow:interpolationPhase:submissionMode:destinationFrames:"),
    unsafeBitCast(fakeRateInit, to: IMP.self), "@@:@@@@q@"))
precondition(class_addMethod(
    FakeParameters.self, NSSelectorFromString("initWithSourceFrame:previousFrame:interpolationPhase:destinationFrames:"),
    unsafeBitCast(fakeInterpolationInit, to: IMP.self), "@@:@@@@"))

func rc(_ step: String, _ object: AnyObject) {
    print("rc \(step): \(_getRetainCount(object))")
}

func entryPoint<F>(_ name: String, _ receiver: FakeParameters, as type: F.Type) -> F? {
    guard let function = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
    rc("before passRetained", receiver)
    let context = Unmanaged.passRetained(receiver).toOpaque()
    rc("after passRetained", receiver)
    return unsafeBitCast((function, context), to: type)
}

// Wrapped in structs: a function value that goes through unsafeBitCast or a generic parameter is reabstracted
// (arguments by address, indirect result), which is not the entry point's own calling convention.
struct RateEntryPoint {
    let call: (__owned AnyObject, __owned AnyObject, __owned AnyObject?, __owned [Float], Int, __owned [AnyObject])
        -> AnyObject?
}
struct InterpolationEntryPoint {
    let call: (__owned AnyObject, __owned AnyObject, __owned [Float], __owned [AnyObject]) -> AnyObject?
}
let rateName = "$sSo31VTFrameRateConversionParametersC12VideoToolboxE11sourceFrame04nextH011opticalFlow18interpolationPhase14submissionMode17destinationFramesABSgSo0a9ProcessorH0C_ALSo0ar7OpticalK0CSgSaySfGSo0abcd10SubmissionO0VSayALGtcfc"
let interpolationName = "$sSo40VTLowLatencyFrameInterpolationParametersC12VideoToolboxE06sourceC008previousC018interpolationPhase17destinationFramesABSgSo016VTFrameProcessorC0C_AJSaySfGSayAJGtcfc"
let frameA = NSObject(), frameB = NSObject(), frameC = NSObject(), frameD = NSObject(), flowE = NSObject()
// Each receiver is scoped and watched weakly: it must be gone after the call, so a leaked retain fails the check
// (an over-release crashes inside the scope).
for (succeed, flow) in [(true, nil), (false, nil), (true, flowE as AnyObject?)] {
    weak var watched: FakeParameters?
    do {
        let rate = FakeParameters(succeed: succeed)
        watched = rate
        rc("rate alloc", rate)
        if let call = entryPoint(rateName, rate, as: RateEntryPoint.self) {
            rc("rate closure built", rate)
            let made = call.call(frameA, frameB, flow, [0.25, 0.5], 2, [frameC, frameD])
            rc("rate after call", rate)
            check((succeed ? made === rate : made == nil) && rate.source === frameA && rate.other === frameB
                  && rate.flow === flow && rate.phase == [0.25, 0.5] && rate.mode == 2 && rate.frames.count == 2
                  && rate.frames[0] === frameC && rate.frames[1] === frameD,
                  "VTFrameRateConversionParameters fc (succeed: \(succeed), flow: \(flow != nil))")
        } else {
            check(false, "VTFrameRateConversionParameters fc exported")
        }
    }
    if let w = watched { rc("rate before weak check", w) }
    autoreleasepool {}
    if let w = watched { rc("rate after autoreleasepool drain", w) }
    check(watched == nil, "VTFrameRateConversionParameters fc releases its receiver (succeed: \(succeed))")
    do {
        let interpolation = FakeParameters(succeed: succeed)
        watched = interpolation
        rc("interpolation alloc", interpolation)
        if let call = entryPoint(interpolationName, interpolation, as: InterpolationEntryPoint.self) {
            rc("interpolation closure built", interpolation)
            let made = call.call(frameA, frameB, [0.5], [frameC])
            rc("interpolation after call", interpolation)
            check((succeed ? made === interpolation : made == nil) && interpolation.source === frameA
                  && interpolation.other === frameB && interpolation.phase == [0.5]
                  && interpolation.frames.count == 1 && interpolation.frames[0] === frameC,
                  "VTLowLatencyFrameInterpolationParameters fc (succeed: \(succeed))")
        } else {
            check(false, "VTLowLatencyFrameInterpolationParameters fc exported")
        }
    }
    if let w = watched { rc("interpolation before weak check", w) }
    autoreleasepool {}
    if let w = watched { rc("interpolation after autoreleasepool drain", w) }
    check(watched == nil, "VTLowLatencyFrameInterpolationParameters fc releases its receiver (succeed: \(succeed))")
}

print(failures == 0 ? "SWIFTOVL-VIDEOTOOLBOX-8D4B PASS" : "SWIFTOVL-VIDEOTOOLBOX-8D4B FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
