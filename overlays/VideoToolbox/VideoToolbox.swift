// SPDX-License-Identifier: Apache-2.0
// The VideoToolbox Swift overlay, written for Darling from the public macOS 26 SDK (VideoToolbox.swiftinterface,
// libswiftVideoToolbox.tbd, the VideoToolbox headers) and Apple's public documentation. Not Apple code.
// Darling's VideoToolbox does not export the macOS 15 and 26 session APIs this overlay wraps (RAW processing, HDR
// metadata generation, motion estimation, extension properties), so they are looked up at run time: with the
// function present the overlay forwards to it, without it the call fails with a VideoToolbox error status.

@_exported import VideoToolbox // Clang module
@_weakLinked import CoreVideo
import CoreMedia
import Darwin
import Foundation

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, visionOS 1.0, *)
public protocol _VTInitTrampoline<T> {
  associatedtype T: AnyObject
  init(referencing: T)
}

// dlsym's RTLD_DEFAULT is a C macro ((void *)-2), not imported.
private let _vtDefaultHandle = UnsafeMutableRawPointer(bitPattern: -2)

internal func _vtFunction<F>(_ name: String, as type: F.Type) -> F? {
  guard let symbol = dlsym(_vtDefaultHandle, name) else { return nil }
  return unsafeBitCast(symbol, to: type)
}

internal func _vtConstant(_ name: String) -> CFString? {
  guard let symbol = dlsym(_vtDefaultHandle, name) else { return nil }
  return symbol.assumingMemoryBound(to: Unmanaged<CFString>?.self).pointee?.takeUnretainedValue()
}

// The session initializers throw an NSError in NSOSStatusErrorDomain carrying the OSStatus, as macOS 26.1 does (X130).
internal func _vtError(_ status: OSStatus) -> Error {
  return NSError(domain: NSOSStatusErrorDomain, code: Int(status), userInfo: nil)
}

internal func _vtError(_ status: Int) -> Error {
  return _vtError(OSStatus(status))
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, visionOS 1.0, *)
@available(watchOS, unavailable)
public func VTDecompressionSessionCreate(
  allocator: CFAllocator?, formatDescription videoFormatDescription: CMVideoFormatDescription,
  decoderSpecification videoDecoderSpecification: CFDictionary?,
  imageBufferAttributes destinationImageBufferAttributes: CFDictionary?,
  decompressionSessionOut: UnsafeMutablePointer<VTDecompressionSession?>
) -> OSStatus {
  // No output callback: frames are decoded through VTDecompressionSessionDecodeFrame(_:sampleBuffer:...).
  return VTDecompressionSessionCreate(
    allocator, videoFormatDescription, videoDecoderSpecification, destinationImageBufferAttributes, nil,
    decompressionSessionOut)
}

// The SDK's completion handler takes [CoreMedia.CMTaggedBuffer]?; Darling's CoreMedia overlay has no CMTaggedBuffer
// and Darling has no multi-image decoder, so the handler always gets nil there. [Never]? has the same calling
// convention (an Array is one reference), and the symbol carries the SDK's mangled name.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@_silgen_name("$s12VideoToolbox33VTDecompressionSessionDecodeFrame_12sampleBuffer5flags12infoFlagsOut17completionHandlers5Int32VSo0cD3Refa_So08CMSamplehP0aSo08VTDecodefK0VSpySo0r4InfoK0VGSgyAH_APSo08CVBufferP0aSgSay9CoreMedia08CMTaggedH0VGSgSo6CMTimeaA0_tYbctF")
public func VTDecompressionSessionDecodeFrame(
  _ session: VTDecompressionSession, sampleBuffer: CMSampleBuffer, flags decodeFlags: VTDecodeFrameFlags,
  infoFlagsOut: UnsafeMutablePointer<VTDecodeInfoFlags>?,
  completionHandler: @escaping @Sendable (
    _ status: OSStatus, _ infoFlags: VTDecodeInfoFlags, _ imageBuffer: CVImageBuffer?, _ taggedBuffers: [Never]?,
    _ presentationTimeStamp: CMTime, _ presentationDuration: CMTime
  ) -> Void
) -> OSStatus {
  return VTDecompressionSessionDecodeFrameWithOutputHandler(session, sampleBuffer, decodeFlags, infoFlagsOut) {
    status, infoFlags, imageBuffer, presentationTimeStamp, presentationDuration in
    completionHandler(status, infoFlags, imageBuffer, nil, presentationTimeStamp, presentationDuration)
  }
}

// taggedBuffers is [CoreMedia.CMTaggedBuffer] in the SDK (see VTDecompressionSessionDecodeFrame above). Darling has
// no multi-image encoder, so every session behaves like a plain one does on macOS 26.1 (X130): the call returns noErr
// and outputHandler then reports -12782 (not named in VTErrors.h) with no sample buffer. infoFlagsOut gets
// kVTEncodeInfo_Asynchronous, since the handler runs later (X130 passed nil, so the macOS value is unknown). The handler
// runs on a global queue, not tied to the session: VTCompressionSessionCompleteFrames does not wait for it, while on
// macOS it had run before CompleteFrames returned.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@_silgen_name("$s12VideoToolbox41VTCompressionSessionEncodeMultiImageFrame_13taggedBuffers21presentationTimeStamp8duration15frameProperties12infoFlagsOut13outputHandlers5Int32VSo0cD3Refa_Say9CoreMedia14CMTaggedBufferVGSo6CMTimeaARSo012CFDictionaryW0aSgSpySo012VTEncodeInfoR0VGSgyAJ_AWSo014CMSampleBufferW0aSgtYbctF")
public func VTCompressionSessionEncodeMultiImageFrame(
  _ session: VTCompressionSession, taggedBuffers: [Never], presentationTimeStamp: CMTime, duration: CMTime,
  frameProperties: CFDictionary?, infoFlagsOut: UnsafeMutablePointer<VTEncodeInfoFlags>?,
  outputHandler: @escaping @Sendable (OSStatus, VTEncodeInfoFlags, CMSampleBuffer?) -> Void
) -> OSStatus {
  infoFlagsOut?.pointee = .asynchronous
  DispatchQueue.global().async { outputHandler(_vtMultiImageRejected, [], nil) }
  return noErr
}

private let _vtMultiImageRejected: OSStatus = -12782

private typealias _VTCopyExtensionProperties = @convention(c) (
  CMFormatDescription, UnsafeMutablePointer<Unmanaged<CFDictionary>?>
) -> OSStatus

private func _vtExtensionProperties(_ function: String, _ formatDesc: CMFormatDescription) throws
  -> [VTExtensionPropertiesKey: Any]
{
  guard let copy = _vtFunction(function, as: _VTCopyExtensionProperties.self) else {
    throw _vtError(kVTCouldNotFindExtensionErr)
  }
  var properties: Unmanaged<CFDictionary>?
  let status = copy(formatDesc, &properties)
  guard status == noErr, let dictionary = properties?.takeRetainedValue() as? [String: Any] else {
    throw _vtError(status == noErr ? OSStatus(kVTParameterErr) : status)
  }
  var result: [VTExtensionPropertiesKey: Any] = [:]
  for (key, value) in dictionary {
    result[VTExtensionPropertiesKey(rawValue: key as CFString)] = value
  }
  return result
}

@available(macOS 15.0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public func VTVideoDecoderExtensionProperties(_ formatDesc: CMFormatDescription) throws
  -> [VTExtensionPropertiesKey: Any]
{
  return try _vtExtensionProperties("VTCopyVideoDecoderExtensionProperties", formatDesc)
}

@available(macOS 15.0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public func VTRAWProcessorExtensionProperties(_ formatDesc: CMFormatDescription) throws
  -> [VTExtensionPropertiesKey: Any]
{
  return try _vtExtensionProperties("VTCopyRAWProcessorExtensionProperties", formatDesc)
}
