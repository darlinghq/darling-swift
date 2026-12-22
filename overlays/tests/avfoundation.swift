// Copyright (C) 2026 Lubos Dolezel
//
// The AVFoundation Swift overlay: AVError and its userInfo accessors, the NSValue bridging of CMTime, CMTimeRange and
// CMTimeMapping, and AVCaptureVideoDataOutput.availableVideoPixelFormatTypes. Written against the public
// AVFoundation Swift API. Run with `darling shell`; it prints a line per check and ends with PASS or FAIL.
import AVFoundation
import CoreMedia
import CoreVideo
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    print("\(condition ? "ok" : "FAIL"): \(message)")
    if !condition { failures += 1 }
}

func same(_ a: CMTime?, _ b: CMTime) -> Bool {
    guard let a = a else { return false }
    return a.value == b.value && a.timescale == b.timescale && a.flags == b.flags && a.epoch == b.epoch
}
func same(_ a: CMTimeRange?, _ b: CMTimeRange) -> Bool {
    guard let a = a else { return false }
    return same(a.start, b.start) && same(a.duration, b.duration)
}
func same(_ a: CMTimeMapping?, _ b: CMTimeMapping) -> Bool {
    guard let a = a else { return false }
    return same(a.source, b.source) && same(a.target, b.target)
}

// AVError(.unknown): domain and code
check(AVError.errorDomain == AVFoundationErrorDomain, "AVError has the AVFoundation error domain")
check(AVError(.unknown).errorCode == -11800, "AVError(.unknown) has code -11800")
check(AVError(.unknown).code == .unknown, "AVError(.unknown) has the code .unknown")
let thrown: Error = NSError(domain: AVFoundationErrorDomain, code: -11800, userInfo: nil)
check((thrown as? AVError)?.code == .unknown, "an NSError of that domain and code is AVError.unknown")

// userInfo accessors, absent
let empty = AVError(.unknown)
check(empty.device == nil && empty.time == nil && empty.fileSize == nil && empty.processID == nil,
      "device, time, fileSize and processID are nil without userInfo")
check(empty.recordingSuccessfullyFinished == nil && empty.mediaType == nil && empty.mediaSubtypes == nil,
      "recordingSuccessfullyFinished, mediaType and mediaSubtypes are nil without userInfo")
check(empty.presentationTimeStamp == nil && empty.persistentTrackID == nil && empty.fileType == nil,
      "presentationTimeStamp, persistentTrackID and fileType are nil without userInfo")

// userInfo accessors, present
let time = CMTime(value: 3, timescale: 600, flags: .valid, epoch: 0)
let stamp = CMTime(value: 7, timescale: 30, flags: .valid, epoch: 0)
let device = AVCaptureDevice()
let full = AVError(.unknown, userInfo: [
    AVErrorDeviceKey: device,
    AVErrorTimeKey: NSValue(time: time),
    AVErrorFileSizeKey: NSNumber(value: 1 << 40 as Int64),
    AVErrorPIDKey: NSNumber(value: 42),
    AVErrorRecordingSuccessfullyFinishedKey: NSNumber(value: true),
    AVErrorMediaTypeKey: AVMediaType.video.rawValue,
    AVErrorMediaSubTypeKey: [NSNumber(value: 1), NSNumber(value: 2)],
    AVErrorPresentationTimeStampKey: NSValue(time: stamp),
    AVErrorPersistentTrackIDKey: NSNumber(value: 5 as Int32),
    AVErrorFileTypeKey: AVFileType.mp4.rawValue,
])
check(full.device === device, "device is the AVCaptureDevice in userInfo")
check(AVError(.unknown, userInfo: [AVErrorDeviceKey: "not a device"]).device == nil,
      "device is nil for a value that is not an AVCaptureDevice")
check(same(full.time, time), "time from an NSValue")
check(full.fileSize == 1 << 40, "fileSize")
check(full.processID == 42, "processID")
check(full.recordingSuccessfullyFinished == true, "recordingSuccessfullyFinished")
check(full.mediaType == .video, "mediaType")
check(full.mediaSubtypes == [1, 2], "mediaSubtypes")
check(same(full.presentationTimeStamp, stamp), "presentationTimeStamp")
check(full.persistentTrackID == 5, "persistentTrackID")
check(full.fileType == .mp4, "fileType")
// Objective-C code stores NSString objects. In a Darling guest the runtime casts those to a typed name, but not a Swift
// String in an Any.
let fromObjC = AVError(.unknown, userInfo: [
    AVErrorMediaTypeKey: AVMediaType.video.rawValue as NSString,
    AVErrorFileTypeKey: AVFileType.mp4.rawValue as NSString,
])
check(fromObjC.mediaType == .video, "mediaType from an NSString")
check(fromObjC.fileType == .mp4, "fileType from an NSString")
let dictionary = CMTimeCopyAsDictionary(time, kCFAllocatorDefault)!.takeRetainedValue()
check(same(AVError(.unknown, userInfo: [AVErrorTimeKey: dictionary]).time, time), "time from a CMTime dictionary")

// NSValue round trips
let range = CMTimeRange(start: time, duration: stamp)
let mapping = CMTimeMapping(source: range, target: CMTimeRange(start: stamp, duration: time))
check(same(NSValue(time: time).timeValue, time), "NSValue(time:).timeValue")
check(same(NSValue(timeRange: range).timeRangeValue, range), "NSValue(timeRange:).timeRangeValue")
check(same(NSValue(timeMapping: mapping).timeMappingValue, mapping), "NSValue(timeMapping:).timeMappingValue")
check(same((time as NSValue) as? CMTime, time), "CMTime bridges to NSValue and back")
check(same((range as NSValue) as? CMTimeRange, range), "CMTimeRange bridges to NSValue and back")
check(same((mapping as NSValue) as? CMTimeMapping, mapping), "CMTimeMapping bridges to NSValue and back")
check((NSValue(time: time) as? CMTimeMapping) == nil, "a CMTime NSValue is not a CMTimeMapping")

// `as!` calls _forceBridgeFromObjectiveC; _unconditionallyBridgeFromObjectiveC is what the compiler calls for an
// Objective-C API that returns a nonnull NSValue, so it is called directly.
let boxedTime: NSValue = NSValue(time: time)
let boxedRange: NSValue = NSValue(timeRange: range)
let boxedMapping: NSValue = NSValue(timeMapping: mapping)
check(same((boxedTime as! CMTime), time), "NSValue as! CMTime")
check(same((boxedRange as! CMTimeRange), range), "NSValue as! CMTimeRange")
check(same((boxedMapping as! CMTimeMapping), mapping), "NSValue as! CMTimeMapping")
check(same(CMTime._unconditionallyBridgeFromObjectiveC(boxedTime), time), "CMTime unconditional bridge")
check(same(CMTimeRange._unconditionallyBridgeFromObjectiveC(boxedRange), range), "CMTimeRange unconditional bridge")
check(same(CMTimeMapping._unconditionallyBridgeFromObjectiveC(boxedMapping), mapping),
      "CMTimeMapping unconditional bridge")

// The obsoleted spellings cannot be named from Swift 5, so their getters are looked up by symbol name.
let overlay = dlopen("/usr/lib/swift/libswiftAVFoundation.dylib", RTLD_NOW)
check(overlay != nil, "libswiftAVFoundation loads")
for name in [
    "$sSo24AVCaptureVideoDataOutputC12AVFoundationE09availableB18CVPixelFormatTypesSayypGSgvg",
    "$sSC7AVErrorLeV12AVFoundationE6deviceSSSgvg",
    "$sSC7AVErrorLeV12AVFoundationE9mediaTypeSSSgvg",
] {
    check(overlay != nil && dlsym(overlay, name) != nil, name)
}

// availableVideoCVPixelFormatTypes, through the Swift name
let formats = AVCaptureVideoDataOutput().availableVideoPixelFormatTypes
let expected: [OSType] = [
    OSType(kCVPixelFormatType_32BGRA),
    OSType(kCVPixelFormatType_32RGBA),
    OSType(kCVPixelFormatType_32ARGB),
    OSType(kCVPixelFormatType_32ABGR),
    OSType(kCVPixelFormatType_24RGB),
    OSType(kCVPixelFormatType_24BGR),
    OSType(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange),
    OSType(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange),
    OSType(kCVPixelFormatType_420YpCbCr8Planar),
]
check(formats.count == expected.count && Set(formats) == Set(expected), "availableVideoPixelFormatTypes has the nine formats")

print(failures == 0 ? "PASS" : "FAIL: \(failures) checks")
exit(failures == 0 ? 0 : 1)
