// SPDX-License-Identifier: Apache-2.0
// libswiftCoreMediaIO under Darling. Darling's CoreMediaIO has no CMIOExtension classes, so the overlay's accessors
// run against stand-in Objective-C objects that answer the same selectors (the accessors only send messages). The
// CMIOExtensionStreamFormat initializer needs that class, so only its exported entry point is checked here.
// Marker: SWIFTOVL-COREMEDIAIO-7C3A
import CoreMediaIO
import Darwin
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func exported(_ name: String) -> Bool {
    return dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil
}

func same(_ a: CMTime?, _ b: CMTime) -> Bool {
    guard let a = a else { return false }
    return CMTimeCompare(a, b) == 0 && a.flags == b.flags && a.timescale == b.timescale && a.value == b.value
}

check(exported("_swift_FORCE_LOAD_$_swiftCoreMediaIO"), "force-load symbol exported")
check(exported("$sSo25CMIOExtensionStreamFormatC11CoreMediaIOE17formatDescription16maxFrameDuration03minjK005validJ9DurationsABSo08CMFormatH3Refa_So6CMTimeaAKSayAKGSgtcfc"),
      "CMIOExtensionStreamFormat initializing entry point exported")
check(exported("$sSo29CMIOExtensionStreamPropertiesC11CoreMediaIOE13frameDurationSo6CMTimeaSgvpMV"),
      "frameDuration property descriptor exported")

// Clients built with Swift 6.3 reach these properties through get and set even for inout access, so the modify
// coroutines are only checked for presence.
for (type, property) in [("29CMIOExtensionDevicePropertiesC", "9suspendedSbSg"),
                         ("29CMIOExtensionDevicePropertiesC", "13transportTypeSiSg"),
                         ("29CMIOExtensionStreamPropertiesC", "17activeFormatIndexSiSg"),
                         ("29CMIOExtensionStreamPropertiesC", "13frameDurationSo6CMTimeaSg"),
                         ("29CMIOExtensionStreamPropertiesC", "16maxFrameDurationSo6CMTimeaSg"),
                         ("29CMIOExtensionStreamPropertiesC", "19sinkBufferQueueSizeSiSg"),
                         ("29CMIOExtensionStreamPropertiesC", "29sinkBuffersRequiredForStartupSiSg"),
                         ("29CMIOExtensionStreamPropertiesC", "23sinkBufferUnderrunCountSiSg"),
                         ("29CMIOExtensionStreamPropertiesC", "13sinkEndOfDataSiSg")] {
    check(exported("$sSo\(type)11CoreMediaIOE\(property)vM"), "modify coroutine exported: \(property)")
}

@objc(DarlingCMIOTestDeviceProperties) final class FakeDeviceProperties: NSObject {
    @objc var suspended: NSNumber?
    @objc var transportType: NSNumber?
}

@objc(DarlingCMIOTestStreamProperties) final class FakeStreamProperties: NSObject {
    @objc var activeFormatIndex: NSNumber?
    @objc var frameDuration: NSDictionary?
    @objc var maxFrameDuration: NSDictionary?
    @objc var sinkBufferQueueSize: NSNumber?
    @objc var sinkBuffersRequiredForStartup: NSNumber?
    @objc var sinkBufferUnderrunCount: NSNumber?
    @objc var sinkEndOfData: NSNumber?
}

@objc(DarlingCMIOTestStreamFormat) final class FakeStreamFormat: NSObject {
    @objc var validFrameDurations: [NSDictionary]?
}

@inline(never)
func bump(_ value: inout Int?) {
    value = value.map { $0 + 1 }
}

let thirtieth = CMTimeMake(value: 1, timescale: 30)
let sixtieth = CMTimeMake(value: 1, timescale: 60)

@inline(never)
func deviceProperties() {
    let fake = FakeDeviceProperties()
    let device = unsafeBitCast(fake, to: CMIOExtensionDeviceProperties.self)
    check(device.suspended == nil && device.transportType == nil, "device: nil NSNumber reads as nil")
    device.suspended = true
    check(fake.suspended?.boolValue == true && device.suspended == true, "device: suspended true round trip")
    check(fake.suspended.map { CFGetTypeID($0) == CFBooleanGetTypeID() } == true, "device: suspended stores a CFBoolean (X129)")
    fake.suspended = NSNumber(value: 0)
    check(device.suspended == false, "device: suspended reads NSNumber 0 as false")
    device.transportType = 0x626C746E // 'bltn', kIOAudioDeviceTransportTypeBuiltIn
    check(fake.transportType?.intValue == 0x626C746E && device.transportType == 0x626C746E, "device: transportType round trip")
    var suspended: Bool? = true
    swap(&suspended, &device.suspended)
    check(suspended == false && device.suspended == true, "device: suspended inout")
    device.transportType = nil
    bump(&device.transportType)
    check(device.transportType == nil, "device: transportType inout keeps nil")
    device.suspended = nil
    device.transportType = nil
    check(fake.suspended == nil && fake.transportType == nil, "device: nil clears the Objective-C properties")
}

@inline(never)
func streamProperties() {
    let fake = FakeStreamProperties()
    let stream = unsafeBitCast(fake, to: CMIOExtensionStreamProperties.self)
    check(stream.activeFormatIndex == nil && stream.frameDuration == nil && stream.maxFrameDuration == nil,
          "stream: nil values read as nil")
    stream.activeFormatIndex = 2
    bump(&stream.activeFormatIndex)
    check(fake.activeFormatIndex?.intValue == 3 && stream.activeFormatIndex == 3, "stream: activeFormatIndex set, then inout")
    stream.sinkBufferQueueSize = 8
    stream.sinkBuffersRequiredForStartup = 2
    stream.sinkBufferUnderrunCount = 5
    stream.sinkEndOfData = 1
    check(stream.sinkBufferQueueSize == 8 && fake.sinkBufferQueueSize?.intValue == 8, "stream: sinkBufferQueueSize")
    check(stream.sinkBuffersRequiredForStartup == 2 && fake.sinkBuffersRequiredForStartup?.intValue == 2,
          "stream: sinkBuffersRequiredForStartup")
    check(stream.sinkBufferUnderrunCount == 5 && fake.sinkBufferUnderrunCount?.intValue == 5, "stream: sinkBufferUnderrunCount")
    check(stream.sinkEndOfData == 1 && fake.sinkEndOfData?.intValue == 1, "stream: sinkEndOfData")

    stream.frameDuration = thirtieth
    stream.maxFrameDuration = sixtieth
    check(fake.frameDuration != nil && same(CMTimeMakeFromDictionary(fake.frameDuration! as CFDictionary), thirtieth),
          "stream: frameDuration stored as a CMTime dictionary")
    check(same(stream.frameDuration, thirtieth) && same(stream.maxFrameDuration, sixtieth),
          "stream: frame durations round trip")
    fake.frameDuration = CMTimeCopyAsDictionary(sixtieth, kCFAllocatorDefault)?.takeRetainedValue()
    check(same(stream.frameDuration, sixtieth), "stream: frameDuration reads a CMTimeCopyAsDictionary dictionary")
    fake.maxFrameDuration = CMTimeCopyAsDictionary(thirtieth, kCFAllocatorDefault)?.takeRetainedValue()
    check(same(stream.maxFrameDuration, thirtieth), "stream: maxFrameDuration reads a CMTimeCopyAsDictionary dictionary")
    fake.frameDuration = NSDictionary()
    check(stream.frameDuration.map { $0.flags.contains(.valid) } == false,
          "stream: a dictionary that is not a CMTime reads as an invalid CMTime")
    var maxDuration: CMTime? = sixtieth
    swap(&maxDuration, &stream.maxFrameDuration)
    check(same(maxDuration, thirtieth) && same(stream.maxFrameDuration, sixtieth), "stream: maxFrameDuration inout")
    stream.frameDuration = nil
    stream.sinkEndOfData = nil
    check(fake.frameDuration == nil && fake.sinkEndOfData == nil, "stream: nil clears the Objective-C properties")
}

@inline(never)
func streamFormat() {
    let fake = FakeStreamFormat()
    let format = unsafeBitCast(fake, to: CMIOExtensionStreamFormat.self)
    check(format.validFrameDurations == nil, "format: nil validFrameDurations")
    fake.validFrameDurations = [thirtieth, sixtieth].map { CMTimeCopyAsDictionary($0, kCFAllocatorDefault)!.takeRetainedValue() }
    let durations = format.validFrameDurations
    check(durations?.count == 2 && same(durations?[0], thirtieth) && same(durations?[1], sixtieth),
          "format: validFrameDurations converts each dictionary in order")
    fake.validFrameDurations = []
    check(format.validFrameDurations?.isEmpty == true, "format: empty validFrameDurations stays empty")
}

deviceProperties()
streamProperties()
streamFormat()

print("SWIFTOVL-COREMEDIAIO-7C3A", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
