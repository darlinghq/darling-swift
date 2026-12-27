// Copyright (C) 2026 Darling contributors
//
// The AudioHardware classes of the CoreAudio Swift overlay against the C HAL they stand for. Needs a default output
// device, starts no IO and changes nothing but one setting of this process.
//
// It passes on macOS 26.7.3 without arguments. With the argument "darling" it also checks what must not be tried on a
// Mac or fails there: makeAggregateDevice would create a device, and removeListener does not stop the calls on 26.7.3,
// although it is documented to.
import CoreAudio
import Dispatch
import Foundation

func check(_ condition: @autoclosure () throws -> Bool, _ message: String) {
    do {
        if try !condition() { fatalError(message) }
    } catch { fatalError("\(message): \(error)") }
}
func status(_ body: () throws -> Void) -> OSStatus {
    do { try body() } catch { return (error as? AudioHardwareError)?.error ?? -1 }
    return 0
}
func address(_ selector: Int, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: AudioObjectPropertySelector(selector), mScope: scope, mElement: 0)
}
/// The C HAL's status for the property.
func halStatus(_ id: AudioObjectID, _ selector: Int) -> OSStatus {
    var address = address(selector), value: UInt32 = 0, size: UInt32 = 4
    return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value)
}
/// The property as the C HAL gives it.
func hal(_ id: AudioObjectID, _ selector: Int, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> UInt32 {
    var address = address(selector, scope), value: UInt32 = 0, size: UInt32 = 4
    check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == 0, "the C HAL has property \(selector)")
    return value
}
let darling = CommandLine.arguments.contains("darling")

// AudioHardwareDirection and AudioHardwareError
check(AudioHardwareDirection.input != .output, "directions differ")
check(AudioHardwareDirection.input.rawValue == 1 && AudioHardwareDirection.output.rawValue == 0, "raw values")
check(AudioHardwareDirection(rawValue: 2) == nil, "there are two directions")
let badObject = AudioHardwareError(OSStatus(kAudioHardwareBadObjectError))
check(badObject.error == 0x216F626A && badObject.errorDescription?.isEmpty == false, "an error of the HAL is described")
check(badObject.localizedDescription == badObject.errorDescription, "and localized")
check(AudioHardwareError(-4).errorDescription == "", "a status that is not the HAL's")

// AudioHardwareSystem
let system = AudioHardwareSystem.shared
check(system === AudioHardwareSystem.shared && system.id == 1, "shared is one object, the system object")
check(try system.classID == 0x61737973, "the class of the system object")
// Darling's HAL does not have the property.
let ownerStatus = halStatus(1, kAudioObjectPropertyOwner)
check(status { _ = try system.owner } == ownerStatus, "owner fails as the HAL does")
if ownerStatus == 0 { check(try system.owner == nil, "the system object has no owner") }
check(try system.defaultOutputDevice?.id == hal(1, kAudioHardwarePropertyDefaultOutputDevice), "defaultOutputDevice")
let defaultInput = hal(1, kAudioHardwarePropertyDefaultInputDevice)
check(try system.defaultInputDevice?.id == (defaultInput == 0 ? nil : defaultInput), "defaultInputDevice")
let device = try system.defaultOutputDevice!
check(try system.devices.contains { $0.id == device.id }, "the default device is in the list")
check(try system.device(forUID: "no device has this UID") == nil, "an unknown UID")
check(try system.device(forUID: device.uid)?.id == device.id, "a device by its UID")

// AudioHardwareClock and AudioHardwareDevice
check(try !device.uid.isEmpty && !device.name.isEmpty, "uid and name")
check(try device.isAlive, "the default device is alive")
check(try device.classID == hal(device.id, kAudioObjectPropertyClass), "classID")
check(try device.transportType == hal(device.id, kAudioDevicePropertyTransportType), "transportType")
let rate = try device.nominalSampleRate
check(try device.availableNominalSampleRates.contains { $0.mMinimum <= rate && rate <= $0.mMaximum }, "the rate is available")
check(try device.canBeDefaultOutputDevice, "canBeDefaultOutputDevice")
let range = try device.bufferFrameSizeRange
check(try range.mMinimum <= Double(device.bufferFrameSize) && Double(device.bufferFrameSize) <= range.mMaximum, "bufferFrameSize")
// Nor this one with PipeWire.
let hogStatus = halStatus(device.id, kAudioDevicePropertyHogMode)
check(status { _ = try device.hogModePID } == hogStatus, "hogModePID fails as the HAL does")
if hogStatus == 0 { check(try device.hogModePID == -1, "nobody has exclusive access") }

// AudioHardwareStream
let streams = try device.streams
check(!streams.isEmpty, "an output device has a stream")
let output = streams.first { (try? $0.direction) == .output }
check(output != nil, "one of them is an output stream")
if let input = try system.defaultInputDevice {
    check(try input.streams.contains { try $0.direction == .input }, "an input device has an input stream")
}
let format = try output!.virtualFormat
check(format.mFormatID == kAudioFormatLinearPCM && format.mSampleRate > 0, "virtualFormat")
check(try output!.isActive && output!.startingChannel == 1, "the first output stream")
let configuration = try device.outputStreamConfiguration
check(configuration.count == streams.filter { (try? $0.direction) == .output }.count, "one buffer for each output stream")
check(configuration[0].mNumberChannels == format.mChannelsPerFrame && configuration[0].mData == nil, "the channels of a buffer")

// Errors
let unknown = AudioHardwareAggregateDevice(id: 0x7ffffff0)
check(status { _ = try unknown.uid } == kAudioHardwareBadObjectError, "an unknown object: String")
check(status { _ = try unknown.isAlive } == kAudioHardwareBadObjectError, "an unknown object: Bool")
check(status { _ = try unknown.streams } == kAudioHardwareBadObjectError, "an unknown object: array")
check(status { _ = try AudioHardwareStream(id: 0x7ffffff0).direction } == kAudioHardwareBadObjectError, "an unknown stream")
check(status { _ = try device.usesVariableBufferFrameSizes } == kAudioHardwareUnknownPropertyError, "an unknown property")
check(try unknown.icon == nil, "the icon of an unknown object")

// Raw properties
let sleeping = address(kAudioHardwarePropertySleepingIsAllowed)
check(system.hasProperty(address: sleeping) && !system.hasProperty(address: address(0x7A7A7A7A)), "hasProperty")
check(try system.propertyDataSize(address: sleeping) == 4 && system.propertyData(address: sleeping).count == 4, "size and data")
check(status { _ = try system.propertyData(address: address(0x7A7A7A7A)) } == kAudioHardwareUnknownPropertyError, "no such property")
let uid = try device.uid as CFString
let translated = try system.propertyData(address: address(kAudioHardwarePropertyTranslateUIDToDevice),
                                         qualifier: withUnsafeBytes(of: Unmanaged.passUnretained(uid)) { Data($0) })
check(translated.withUnsafeBytes { $0.loadUnaligned(as: AudioObjectID.self) } == device.id, "the qualifier")
check(status { try system.setPropertyData(address: sleeping, data: Data([1])) } == kAudioHardwareBadPropertySizeError, "a wrong size")

// Listeners
final class Delegate: PropertyListenerDelegate, @unchecked Sendable {
    let called = DispatchSemaphore(value: 0)
    var onQueue = false
    func propertiesChanged(properties: [AudioObjectPropertyAddress]) {
        guard properties.contains(where: { $0.mSelector == sleeping.mSelector }) else { return }
        onQueue = DispatchQueue.getSpecific(key: key) != nil
        called.signal()
    }
    func wasCalled() -> Bool { called.wait(timeout: .now() + 2) == .success }
}
let key = DispatchSpecificKey<Bool>()
let queue = DispatchQueue(label: "listener")
queue.setSpecific(key: key, value: true)
func toggle() throws -> Bool {
    let new = try !system.allowsSleeping
    try system.setAllowsSleeping(new)
    return try system.allowsSleeping == new
}
let delegate = Delegate()
weak var released: AudioHardwareObject?
do {
    let object = AudioHardwareObject(id: 1)
    released = object
    object.delegates = [delegate]
    check(status { try object.addListener(forProperties: [sleeping], dispatchQueue: queue) } == 0, "addListener")
}
check(try toggle(), "setAllowsSleeping")
check(delegate.wasCalled() && delegate.onQueue, "the delegate is called on the queue, also when only the registration is left")
if darling {
    check(status { try released?.removeListener(forProperties: [sleeping], dispatchQueue: queue) } == 0, "removeListener")
    queue.sync {}
    check(released == nil, "the registration kept the object")
    check(try toggle() && !delegate.wasCalled(), "a removed listener is not called")
}
let direct = Delegate()
system.delegates = [direct]
check(status { for _ in 0..<2 { try system.addListener(forProperties: [sleeping]) } } == 0, "addListener without a queue")
check(try toggle() && direct.wasCalled() && !direct.onQueue, "the delegate is called directly")
check(direct.called.wait(timeout: .now() + 0.3) == .timedOut, "once, although the property was registered twice")
check(status { try AudioHardwareObject(id: 0x7ffffff0).addListener(forProperties: [sleeping]) } == kAudioHardwareBadObjectError, "an unknown object")
check(status { try AudioHardwareObject(id: 1).removeListener(forProperties: [sleeping]) } == 0, "nothing to remove")

if darling {
    // Aggregate devices: the classes say what the C HAL says.
    var id: AudioObjectID = 0
    let description: [String: Any] = ["uid": "org.darlinghq.test.aggregate", "name": "Test", "private": 1]
    let created = AudioHardwareCreateAggregateDevice(description as CFDictionary, &id)
    if created == 0 { _ = AudioHardwareDestroyAggregateDevice(id) }
    check(status { if let made = try system.makeAggregateDevice(description: description) { try system.destroyAggregateDevice(made) } } == created,
          "makeAggregateDevice")
    check(status { try system.destroyAggregateDevice(unknown) } == AudioHardwareDestroyAggregateDevice(unknown.id), "destroyAggregateDevice")
}

// The async setter leaves the new value in `data`.
Task { @Sendable in
    do {
        let new: UInt32 = try system.allowsSleeping ? 0 : 1
        var data = withUnsafeBytes(of: new) { Data($0) }
        try await system.setPropertyData(address: sleeping, data: &data)
        check(try data.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) } == new && system.allowsSleeping == (new == 1), "the async setter")
    } catch { fatalError("the async setter: \(error)") }
    print("coreaudio_hardware: OK")
    exit(0)
}
dispatchMain()
