// SPDX-License-Identifier: Apache-2.0
// libswiftVideoToolbox under Darling: the value types, the frame processor refinements, and the session APIs whose C
// functions Darling does not export (they fail with VideoToolbox error statuses). Marker: SWIFTOVL-VIDEOTOOLBOX-7C3A
import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox

var failures = 0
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
check(VTMotionEstimationSession.BlockSize(rawValue: VTMotionEstimationSession.BlockSize.blockSize4x4.rawValue)
      == .blockSize4x4, "BlockSize round-trips its raw value")
check(VTMotionEstimationSession.BlockSize(rawValue: 2) == nil, "BlockSize has two cases")
check(VTHDRPerFrameMetadataGenerationSession.HDRFormat(rawValue: 1) == nil, "HDRFormat has one case")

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
    if !exported("VTRAWProcessingSessionCreate") {
        do {
            _ = try VTRAWProcessingSession(formatDescription: format, outputPixelBufferAttributes: [:])
            check(false, "VTRAWProcessingSession init throws")
        } catch {
            check(status(of: error) == Int(kVTCouldNotFindExtensionErr), "VTRAWProcessingSession init: \(error)")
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

// Frame processor refinements (the classes are in Darling's VideoToolbox since the frame processor work)
if NSClassFromString("VTTemporalNoiseFilterConfiguration") == nil {
    print("skip: this VideoToolbox has no VTTemporalNoiseFilterConfiguration")
} else if let config = VTTemporalNoiseFilterConfiguration(frameWidth: 64, frameHeight: 64,
                                                          sourcePixelFormat: OSType(kCVPixelFormatType_32BGRA)) {
    check(config.supportedPixelFormats == config.__frameSupportedPixelFormats.map { $0.unsignedIntValue },
          "TNF supportedPixelFormats mirrors frameSupportedPixelFormats")
    check(VTTemporalNoiseFilterConfiguration.supportedSourcePixelFormats
          == VTTemporalNoiseFilterConfiguration.__supportedSourcePixelFormats.map { $0.unsignedIntValue },
          "TNF supportedSourcePixelFormats")
    check(config.nextFrameCount == config.__nextFrameCount, "nextFrameCount reads the optional requirement")

    func makeBuffer() -> CVPixelBuffer? {
        var created: Unmanaged<CVPixelBuffer>?
        guard CVPixelBufferCreate(nil, 64, 64, OSType(kCVPixelFormatType_32BGRA), nil, &created) == kCVReturnSuccess
        else { return nil }
        return created?.takeRetainedValue()
    }
    let buffer = makeBuffer()
    let output = makeBuffer()
    if let buffer, let output,
       let source = VTFrameProcessorFrame(buffer: buffer, presentationTimeStamp: .zero),
       let destination = VTFrameProcessorFrame(buffer: output, presentationTimeStamp: .zero),
       let parameters = VTTemporalNoiseFilterParameters(sourceFrame: source, nextFrames: [], previousFrames: [],
                                                        destinationFrame: destination, filterStrength: 0.5,
                                                        hasDiscontinuity: true) {
        check(parameters.destinationFrame === destination, "destinationFrame reads the optional requirement")
        let processor = VTFrameProcessor()
        if processor.responds(to: NSSelectorFromString("processWithParameters:frameOutputHandler:")) {
            print("skip: VTFrameProcessor implements frameOutputHandler")
        } else {
            let done = DispatchSemaphore(value: 0)
            nonisolated(unsafe) var thrown: Error?
            Task {
                do {
                    for try await _ in processor.process(parameters: parameters) {}
                } catch {
                    thrown = error
                }
                done.signal()
            }
            done.wait()
            let ns = thrown as NSError?
            check(ns?.domain() == VTFrameProcessorErrorDomain && ns?.code() == -19740,
                  "process(parameters:) fails without frameOutputHandler: \(String(describing: thrown))")
        }
    } else {
        check(false, "frame processor frames and parameters")
    }
} else {
    check(false, "VTTemporalNoiseFilterConfiguration(frameWidth:frameHeight:sourcePixelFormat:)")
}

print(failures == 0 ? "SWIFTOVL-VIDEOTOOLBOX-7C3A PASS" : "SWIFTOVL-VIDEOTOOLBOX-7C3A FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
