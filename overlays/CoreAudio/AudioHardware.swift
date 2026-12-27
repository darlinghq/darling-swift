// Copyright (C) 2026 Darling contributors
//
// The Swift classes for the objects of the audio HAL (macOS 15). Each is a handle on an AudioObjectID, and each
// member is one property or function of the C HAL (AudioObjectGetPropertyData and so on); a status other than
// kAudioHardwareNoError is thrown as an AudioHardwareError.

import Dispatch
import Foundation
@_exported import CoreAudio // Clang module

/// An error status of the HAL.
@available(macOS 15.0, *)
public struct AudioHardwareError: LocalizedError, Sendable {
	public let error: OSStatus

	public init(_ err: OSStatus) {
		error = err
	}

	/// A description of the HAL's own error codes.
	///
	/// QUIRK: the description of any other status is empty, not nil, although the property is optional and documented
	/// as giving none. Evidence: black-box observation on macOS 26.7.3 (tier 2), 'prop' and -4 give "".
	/// Test: overlays/tests/coreaudio_hardware.swift ("a status that is not the HAL's").
	public var errorDescription: String? {
		switch Int(error) {
		case kAudioHardwareNoError: return "The operation succeeded."
		case kAudioHardwareNotRunningError: return "The audio hardware is not running."
		case kAudioHardwareUnspecifiedError: return "The audio hardware failed for an unspecified reason."
		case kAudioHardwareUnknownPropertyError: return "The audio object does not have the property."
		case kAudioHardwareBadPropertySizeError: return "The size of the property data is wrong."
		case kAudioHardwareIllegalOperationError: return "The operation is not allowed."
		case kAudioHardwareBadObjectError: return "There is no audio object with this ID."
		case kAudioHardwareBadDeviceError: return "There is no audio device with this ID."
		case kAudioHardwareBadStreamError: return "There is no audio stream with this ID."
		case kAudioHardwareUnsupportedOperationError: return "The audio object does not support the operation."
		case kAudioDeviceUnsupportedFormatError: return "The audio device does not support the format."
		case kAudioDevicePermissionsError: return "The process is not permitted to perform the operation."
		default: return ""
		}
	}
}

/// The raw values are those of kAudioStreamPropertyDirection.
@available(macOS 15.0, *)
public enum AudioHardwareDirection: UInt32 {
	case input = 1
	case output = 0
}

@available(macOS 15.0, *)
public protocol PropertyListenerDelegate {
	/// `properties` has at least one property that was registered; it may have others too.
	func propertiesChanged(properties: [AudioObjectPropertyAddress])
}

private let globalScope = kAudioObjectPropertyScopeGlobal
private let inputScope = kAudioObjectPropertyScopeInput
private let outputScope = kAudioObjectPropertyScopeOutput

@available(macOS 15.0, *)
private func check(_ status: OSStatus) throws {
	if status != kAudioHardwareNoError { throw AudioHardwareError(status) }
}

// MARK: - AudioHardwareObject

@available(macOS 15.0, *)
public class AudioHardwareObject: @unchecked Sendable {
	public final let id: AudioObjectID

	// The HAL finds a registration again by its block. Swift makes a new block each time it passes a closure to C, so the
	// block is kept as one and handed over through these types, which take it as it is.
	private typealias ListenerBlock = @convention(block) (UInt32, UnsafePointer<AudioObjectPropertyAddress>?) -> Void
	private typealias ListenerFunction =
		@convention(c) (AudioObjectID, UnsafePointer<AudioObjectPropertyAddress>?, DispatchQueue?, ListenerBlock?) -> OSStatus

	private struct Registration {
		let address: AudioObjectPropertyAddress
		let queue: DispatchQueue?
		let block: ListenerBlock

		func isFor(_ address: AudioObjectPropertyAddress, _ queue: DispatchQueue?) -> Bool {
			self.address.mSelector == address.mSelector && self.address.mScope == address.mScope
				&& self.address.mElement == address.mElement && self.queue === queue
		}
	}

	// Two locks: the HAL may call a listener, which reads the delegates, while it adds or removes another.
	private let delegatesLock = NSLock()
	private var lockedDelegates: [any PropertyListenerDelegate] = []
	private let registrationsLock = NSLock()
	private var registrations: [Registration] = []

	public init(id: AudioObjectID) {
		self.id = id
	}

	private func locked<T>(_ lock: NSLock, _ body: () throws -> T) rethrows -> T {
		lock.lock()
		defer { lock.unlock() }
		return try body()
	}

	/// Called when a property that addListener(forProperties:dispatchQueue:) registered changes.
	public var delegates: [any PropertyListenerDelegate] {
		get { locked(delegatesLock) { lockedDelegates } }
		set { locked(delegatesLock) { lockedDelegates = newValue } }
	}

	/// The registration keeps the object alive until it is removed. A property that is already registered with the
	/// same queue is not registered again.
	public func addListener(forProperties properties: [AudioObjectPropertyAddress], dispatchQueue: DispatchQueue? = nil) throws {
		let add: ListenerFunction = AudioObjectAddPropertyListenerBlock
		try locked(registrationsLock) {
			for var address in properties where !registrations.contains(where: { $0.isFor(address, dispatchQueue) }) {
				let block: ListenerBlock = { count, addresses in
					let properties = Array(UnsafeBufferPointer(start: addresses, count: Int(count)))
					for delegate in self.delegates { delegate.propertiesChanged(properties: properties) }
				}
				try check(add(id, &address, dispatchQueue, block))
				registrations.append(Registration(address: address, queue: dispatchQueue, block: block))
			}
		}
	}

	/// Removing what is not registered is not an error, as for AudioObjectRemovePropertyListenerBlock.
	public func removeListener(forProperties properties: [AudioObjectPropertyAddress], dispatchQueue: DispatchQueue? = nil) throws {
		let remove: ListenerFunction = AudioObjectRemovePropertyListenerBlock
		try locked(registrationsLock) {
			for var address in properties {
				guard let index = registrations.firstIndex(where: { $0.isFor(address, dispatchQueue) }) else { continue }
				try check(remove(id, &address, dispatchQueue, registrations[index].block))
				registrations.remove(at: index)
			}
		}
	}

	public func hasProperty(address: AudioObjectPropertyAddress) -> Bool {
		var address = address
		return AudioObjectHasProperty(id, &address)
	}

	public func isPropertySettable(address: AudioObjectPropertyAddress) throws -> Bool {
		var address = address
		var settable: DarwinBoolean = false
		try check(AudioObjectIsPropertySettable(id, &address, &settable))
		return settable.boolValue
	}

	public func propertyDataSize(address: AudioObjectPropertyAddress, qualifier: Data? = nil) throws -> Int {
		var address = address
		var size: UInt32 = 0
		let qualifier = qualifier ?? Data()
		try qualifier.withUnsafeBytes {
			try check(AudioObjectGetPropertyDataSize(id, &address, UInt32($0.count), $0.baseAddress, &size))
		}
		return Int(size)
	}

	public func propertyData(address: AudioObjectPropertyAddress, qualifier: Data? = nil) throws -> Data {
		var data = Data(count: try propertyDataSize(address: address, qualifier: qualifier))
		var address = address
		var size = UInt32(data.count)
		let qualifier = qualifier ?? Data()
		try qualifier.withUnsafeBytes { q in
			try data.withUnsafeMutableBytes {
				try check(AudioObjectGetPropertyData(id, &address, UInt32(q.count), q.baseAddress, &size, $0.baseAddress))
			}
		}
		return data.prefix(Int(size))
	}

	public func setPropertyData(address: AudioObjectPropertyAddress, qualifier: Data? = nil, data: Data) throws {
		var address = address
		let qualifier = qualifier ?? Data()
		try qualifier.withUnsafeBytes { q in
			try data.withUnsafeBytes {
				try check(AudioObjectSetPropertyData(id, &address, UInt32(q.count), q.baseAddress, UInt32($0.count), $0.baseAddress))
			}
		}
	}

	/// `data` is the value of the property after the change. The HAL has made the change when
	/// AudioObjectSetPropertyData returns, so there is nothing to wait for.
	public func setPropertyData(address: AudioObjectPropertyAddress, qualifier: Data? = nil, data: inout Data) async throws {
		try setPropertyData(address: address, qualifier: qualifier, data: data)
		data = try propertyData(address: address, qualifier: qualifier)
	}

	public var baseClassID: AudioClassID { get throws { try uint32(kAudioObjectPropertyBaseClass) } }
	public var classID: AudioClassID { get throws { try uint32(kAudioObjectPropertyClass) } }
	public var owner: AudioHardwareObject? { get throws { try object(kAudioObjectPropertyOwner, AudioHardwareObject.init) } }
	public var ownedObjects: [AudioHardwareObject] { get throws { try objects(kAudioObjectPropertyOwnedObjects, AudioHardwareObject.init) } }
	public var creatorBundleID: String { get throws { try string(kAudioObjectPropertyCreator) } }
	public var name: String { get throws { try string(kAudioObjectPropertyName) } }
	public var modelName: String { get throws { try string(kAudioObjectPropertyModelName) } }
	public var manufacturer: String { get throws { try string(kAudioObjectPropertyManufacturer) } }
	public var serialNumber: String { get throws { try string(kAudioObjectPropertySerialNumber) } }
	public var firmwareVersion: String { get throws { try string(kAudioObjectPropertyFirmwareVersion) } }
	public var isIdentifying: Bool { get throws { try bool(kAudioObjectPropertyIdentify) } }

	public func setCreatorBundleID(_ ID: String) throws { try set(kAudioObjectPropertyCreator, to: ID as CFString) }
	public func setName(_ name: String) throws { try set(kAudioObjectPropertyName, to: name as CFString) }
	public func setIsIdentifying(_ isIdentifying: Bool) throws { try set(kAudioObjectPropertyIdentify, to: isIdentifying) }
}

// The properties by the type of their data. The selectors and scopes are the C HAL's constants.
@available(macOS 15.0, *)
extension AudioHardwareObject {
	fileprivate func address(_ selector: Int, _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
		AudioObjectPropertyAddress(mSelector: AudioObjectPropertySelector(selector), mScope: scope, mElement: kAudioObjectPropertyElementMain)
	}

	/// Reads one T, a plain C type, into `value`, which keeps what the HAL does not write.
	fileprivate func read<T>(_ selector: Int, _ scope: AudioObjectPropertyScope, qualifier: CFString? = nil, into value: inout T) throws {
		var address = address(selector, scope)
		var size = UInt32(MemoryLayout<T>.size)
		try withUnsafeMutablePointer(to: &value) { value in
			guard let qualifier else {
				return try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, value))
			}
			try withExtendedLifetime(qualifier) {
				var reference = Unmanaged.passUnretained(qualifier)
				try check(AudioObjectGetPropertyData(id, &address, UInt32(MemoryLayout.size(ofValue: reference)), &reference, &size, value))
			}
		}
	}

	fileprivate func uint32(_ selector: Int, _ scope: AudioObjectPropertyScope = globalScope, qualifier: CFString? = nil) throws -> UInt32 {
		var value: UInt32 = 0
		try read(selector, scope, qualifier: qualifier, into: &value)
		return value
	}

	fileprivate func bool(_ selector: Int, _ scope: AudioObjectPropertyScope = globalScope) throws -> Bool {
		try uint32(selector, scope) != 0
	}

	fileprivate func double(_ selector: Int) throws -> Double {
		var value = 0.0
		try read(selector, globalScope, into: &value)
		return value
	}

	/// Another object, nil if the HAL answers kAudioObjectUnknown.
	fileprivate func object<T>(_ selector: Int, forUID uid: String? = nil, _ make: (AudioObjectID) -> T) throws -> T? {
		let id = try uint32(selector, qualifier: uid as CFString?)
		return id == kAudioObjectUnknown ? nil : make(id)
	}

	/// The objects whose IDs the property lists.
	fileprivate func objects<T>(_ selector: Int, _ make: (AudioObjectID) -> T) throws -> [T] {
		try array(selector, of: AudioObjectID.self).map(make)
	}

	/// A CF object that the HAL hands over to the caller.
	fileprivate func reference<T: AnyObject>(_ selector: Int, as type: T.Type) throws -> T? {
		var value: Unmanaged<T>?
		try read(selector, globalScope, into: &value)
		return value?.takeRetainedValue()
	}

	fileprivate func string(_ selector: Int) throws -> String {
		guard let string = try reference(selector, as: CFString.self) else { throw AudioHardwareError(OSStatus(kAudioHardwareUnspecifiedError)) }
		return string as String
	}

	fileprivate func array<T>(_ selector: Int, _ scope: AudioObjectPropertyScope = globalScope, of type: T.Type) throws -> [T] {
		var address = address(selector, scope)
		var size: UInt32 = 0
		try check(AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size))
		return try Array(unsafeUninitializedCapacity: Int(size) / MemoryLayout<T>.stride) { buffer, count in
			guard let data = buffer.baseAddress, buffer.count > 0 else { return }
			try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, data))
			count = Int(size) / MemoryLayout<T>.stride
		}
	}

	fileprivate func set<T>(_ selector: Int, _ scope: AudioObjectPropertyScope = globalScope, to value: T) throws {
		var address = address(selector, scope)
		try withUnsafeBytes(of: value) {
			try check(AudioObjectSetPropertyData(id, &address, 0, nil, UInt32($0.count), $0.baseAddress))
		}
	}

	fileprivate func set(_ selector: Int, _ scope: AudioObjectPropertyScope = globalScope, to value: Bool) throws {
		try set(selector, scope, to: UInt32(value ? 1 : 0))
	}

	fileprivate func set(_ selector: Int, to value: AnyObject) throws {
		try withExtendedLifetime(value) { try set(selector, to: Unmanaged.passUnretained(value)) }
	}
}

// MARK: - AudioHardwareClock

@available(macOS 15.0, *)
public class AudioHardwareClock: AudioHardwareObject, @unchecked Sendable {
	public override init(id: AudioObjectID) { super.init(id: id) }

	public var uid: String { get throws { try string(kAudioDevicePropertyDeviceUID) } }
	public var transportType: UInt32 { get throws { try uint32(kAudioDevicePropertyTransportType) } }
	public var clockDomain: UInt32 { get throws { try uint32(kAudioDevicePropertyClockDomain) } }
	public var isAlive: Bool { get throws { try bool(kAudioDevicePropertyDeviceIsAlive) } }
	public var isRunning: Bool { get throws { try bool(kAudioDevicePropertyDeviceIsRunning) } }
	public var inputLatency: Int { get throws { Int(try uint32(kAudioDevicePropertyLatency, inputScope)) } }
	public var outputLatency: Int { get throws { Int(try uint32(kAudioDevicePropertyLatency, outputScope)) } }
	public var nominalSampleRate: Double { get throws { try double(kAudioDevicePropertyNominalSampleRate) } }
	public var availableNominalSampleRates: [AudioValueRange] { get throws { try array(kAudioDevicePropertyAvailableNominalSampleRates, of: AudioValueRange.self) } }

	public func setNominalSampleRate(_ sampleRate: Double) throws { try set(kAudioDevicePropertyNominalSampleRate, to: sampleRate) }
}

// MARK: - AudioHardwareDevice

// These two are not in Darling's CoreAudio headers.
private let processMute = 0x6170706D // kAudioDevicePropertyProcessMute, 'appm'
private let processInputMute = 0x706D696E // kAudioHardwarePropertyProcessInputMute, 'pmin'

@available(macOS 15.0, *)
public class AudioHardwareDevice: AudioHardwareClock, @unchecked Sendable {
	public override init(id: AudioObjectID) { super.init(id: id) }

	public var streams: [AudioHardwareStream] { get throws { try objects(kAudioDevicePropertyStreams, AudioHardwareStream.init) } }
	public var modelUID: String { get throws { try string(kAudioDevicePropertyModelUID) } }
	public var configurationApplication: String { get throws { try string(kAudioDevicePropertyConfigurationApplication) } }

	/// QUIRK: nil instead of an error if the icon cannot be read, whatever the error is. Not documented.
	/// Evidence: black-box observation on macOS 26.7.3 (tier 2), a device without the property and an ID that is no
	/// object both give nil. Test: overlays/tests/coreaudio_hardware.swift ("the icon of an unknown object").
	public var icon: URL? { get throws { try? reference(kAudioDevicePropertyIcon, as: CFURL.self) as URL? } }

	public var relatedDevices: [AudioHardwareDevice] { get throws { try objects(kAudioDevicePropertyRelatedDevices, AudioHardwareDevice.init) } }

	public var isHidden: Bool { get throws { try bool(kAudioDevicePropertyIsHidden) } }
	public var isRunningInAProcess: Bool { get throws { try bool(kAudioDevicePropertyDeviceIsRunningSomewhere) } }
	public var canBeDefaultInputDevice: Bool { get throws { try bool(kAudioDevicePropertyDeviceCanBeDefaultDevice, inputScope) } }
	public var canBeDefaultOutputDevice: Bool { get throws { try bool(kAudioDevicePropertyDeviceCanBeDefaultDevice, outputScope) } }
	public var canBeDefaultSoundEffectsDevice: Bool { get throws { try bool(kAudioDevicePropertyDeviceCanBeDefaultSystemDevice, outputScope) } }
	public var actualSampleRate: Double { get throws { try double(kAudioDevicePropertyActualSampleRate) } }
	public var bufferFrameSize: Int { get throws { Int(try uint32(kAudioDevicePropertyBufferFrameSize)) } }
	public var bufferFrameSizeRange: AudioValueRange {
		get throws {
			var range = AudioValueRange()
			try read(kAudioDevicePropertyBufferFrameSizeRange, globalScope, into: &range)
			return range
		}
	}
	public var usesVariableBufferFrameSizes: Bool { get throws { try bool(kAudioDevicePropertyUsesVariableBufferFrameSizes) } }
	public var largestVariableBufferFrameSize: Int { get throws { Int(try uint32(kAudioDevicePropertyUsesVariableBufferFrameSizes)) } }
	public var ioCycleUsage: Float {
		get throws {
			var usage: Float = 0
			try read(kAudioDevicePropertyIOCycleUsage, globalScope, into: &usage)
			return usage
		}
	}
	public var inputSafetyOffset: Int { get throws { Int(try uint32(kAudioDevicePropertySafetyOffset, inputScope)) } }
	public var outputSafetyOffset: Int { get throws { Int(try uint32(kAudioDevicePropertySafetyOffset, outputScope)) } }
	public var inputStreamConfiguration: [AudioBuffer] { get throws { try streamConfiguration(inputScope) } }
	public var outputStreamConfiguration: [AudioBuffer] { get throws { try streamConfiguration(outputScope) } }
	public var preferredInputChannelsForStereo: [UInt32] { get throws { try array(kAudioDevicePropertyPreferredChannelsForStereo, inputScope, of: UInt32.self) } }
	public var preferredOutputChannelsForStereo: [UInt32] { get throws { try array(kAudioDevicePropertyPreferredChannelsForStereo, outputScope, of: UInt32.self) } }
	public var isProcessInputMuted: Bool { get throws { try bool(processMute, inputScope) } }
	public var isProcessOutputMuted: Bool { get throws { try bool(processMute, outputScope) } }
	public var hogModePID: pid_t { get throws { pid_t(bitPattern: try uint32(kAudioDevicePropertyHogMode)) } }
	public var currentTime: AudioTimeStamp {
		get throws {
			var time = AudioTimeStamp()
			try check(AudioDeviceGetCurrentTime(id, &time))
			return time
		}
	}

	private func streamConfiguration(_ scope: AudioObjectPropertyScope) throws -> [AudioBuffer] {
		let data = try propertyData(address: address(kAudioDevicePropertyStreamConfiguration, scope))
		return data.withUnsafeBytes { bytes in
			let first = MemoryLayout<AudioBufferList>.offset(of: \.mBuffers)!
			let count = bytes.count < first ? 0 : Int(bytes.loadUnaligned(as: UInt32.self))
			return (0..<count).map { bytes.loadUnaligned(fromByteOffset: first + $0 * MemoryLayout<AudioBuffer>.stride, as: AudioBuffer.self) }
		}
	}

	public func setBufferFrameSize(_ size: Int) throws { try set(kAudioDevicePropertyBufferFrameSize, to: UInt32(clamping: size)) }
	public func setIOCycleUsage(_ usage: Float) throws { try set(kAudioDevicePropertyIOCycleUsage, to: usage) }
	public func setIsProcessInputMuted(_ muted: Bool) throws { try set(processMute, inputScope, to: muted) }
	public func setIsProcessOutputMuted(_ muted: Bool) throws { try set(processMute, outputScope, to: muted) }
	public func setPreferredInputChannelsForStereo(_ channels: [UInt32]) throws {
		try setPropertyData(address: address(kAudioDevicePropertyPreferredChannelsForStereo, inputScope),
		                    data: channels.withUnsafeBytes { Data($0) })
	}
	public func setPreferredOutputChannelsForStereo(_ channels: [UInt32]) throws {
		try setPropertyData(address: address(kAudioDevicePropertyPreferredChannelsForStereo, outputScope),
		                    data: channels.withUnsafeBytes { Data($0) })
	}

	/// Takes or gives up exclusive access and returns the ID of the process that has it afterwards.
	public func toggleHogMode() throws -> pid_t {
		try set(kAudioDevicePropertyHogMode, to: try hogModePID == getpid() ? -1 : getpid())
		return try hogModePID
	}

	public func start(IOProcID: AudioDeviceIOProcID? = nil) throws { try check(AudioDeviceStart(id, IOProcID)) }

	public func start(at time: AudioTimeStamp, flags: UInt32 = 0, IOProcID: AudioDeviceIOProcID? = nil) throws -> AudioTimeStamp? {
		var time = time
		try check(AudioDeviceStartAtTime(id, IOProcID, &time, flags))
		return time
	}

	public func stop(IOProcID: AudioDeviceIOProcID? = nil) throws { try check(AudioDeviceStop(id, IOProcID)) }

	public func translateTime(_ timestamp: AudioTimeStamp) throws -> AudioTimeStamp {
		var from = timestamp
		var to = AudioTimeStamp()
		// The flags say which representations are wanted.
		to.mFlags = AudioTimeStampFlags(kAudioTimeStampSampleTimeValid | kAudioTimeStampHostTimeValid)
		try check(AudioDeviceTranslateTime(id, &from, &to))
		return to
	}

	public func nearestStartTime(atTime timestamp: AudioTimeStamp, withFlags flags: UInt32 = 0) throws -> AudioTimeStamp {
		var time = timestamp
		try check(AudioDeviceGetNearestStartTime(id, &time, flags))
		return time
	}
}

// MARK: - AudioHardwareAggregateDevice

@available(macOS 15.0, *)
public class AudioHardwareAggregateDevice: AudioHardwareDevice, @unchecked Sendable {
	public override init(id: AudioObjectID) { super.init(id: id) }
}

// MARK: - AudioHardwareStream

@available(macOS 15.0, *)
public class AudioHardwareStream: AudioHardwareObject, @unchecked Sendable {
	public override init(id: AudioObjectID) { super.init(id: id) }

	public var direction: AudioHardwareDirection { get throws { try uint32(kAudioStreamPropertyDirection) == AudioHardwareDirection.output.rawValue ? .output : .input } }
	public var isActive: Bool { get throws { try bool(kAudioStreamPropertyIsActive) } }
	public var terminalType: UInt32 { get throws { try uint32(kAudioStreamPropertyTerminalType) } }
	public var startingChannel: Int { get throws { Int(try uint32(kAudioStreamPropertyStartingChannel)) } }
	public var latency: Int { get throws { Int(try uint32(kAudioStreamPropertyLatency)) } }
	public var virtualFormat: AudioStreamBasicDescription { get throws { try format(kAudioStreamPropertyVirtualFormat) } }
	public var physicalFormat: AudioStreamBasicDescription { get throws { try format(kAudioStreamPropertyPhysicalFormat) } }
	public var availableVirtualFormats: [AudioStreamRangedDescription] { get throws { try array(kAudioStreamPropertyAvailableVirtualFormats, of: AudioStreamRangedDescription.self) } }
	public var availablePhysicalFormats: [AudioStreamRangedDescription] { get throws { try array(kAudioStreamPropertyAvailablePhysicalFormats, of: AudioStreamRangedDescription.self) } }

	private func format(_ selector: Int) throws -> AudioStreamBasicDescription {
		var format = AudioStreamBasicDescription()
		try read(selector, globalScope, into: &format)
		return format
	}

	public func setIsActive(_ active: Bool) throws { try set(kAudioStreamPropertyIsActive, to: active) }
	public func setVirtualFormat(_ format: AudioStreamBasicDescription) throws { try set(kAudioStreamPropertyVirtualFormat, to: format) }
	public func setPhysicalFormat(_ format: AudioStreamBasicDescription) throws { try set(kAudioStreamPropertyPhysicalFormat, to: format) }
}

// MARK: - AudioHardwareSystem

@available(macOS 15.0, *)
public class AudioHardwareSystem: AudioHardwareObject, @unchecked Sendable {
	public static let shared = AudioHardwareSystem(id: AudioObjectID(kAudioObjectSystemObject))

	public override init(id: AudioObjectID) { super.init(id: id) }

	public var defaultInputDevice: AudioHardwareDevice? { get throws { try object(kAudioHardwarePropertyDefaultInputDevice, AudioHardwareDevice.init) } }
	public var defaultOutputDevice: AudioHardwareDevice? { get throws { try object(kAudioHardwarePropertyDefaultOutputDevice, AudioHardwareDevice.init) } }
	public var defaultSoundEffectsDevice: AudioHardwareDevice? { get throws { try object(kAudioHardwarePropertyDefaultSystemOutputDevice, AudioHardwareDevice.init) } }
	public var devices: [AudioHardwareDevice] { get throws { try objects(kAudioHardwarePropertyDevices, AudioHardwareDevice.init) } }
	public var clocks: [AudioHardwareClock] { get throws { try objects(kAudioHardwarePropertyClockDeviceList, AudioHardwareClock.init) } }
	public var allowsHogMode: Bool { get throws { try bool(kAudioHardwarePropertyHogModeIsAllowed) } }
	public var allowsSleeping: Bool { get throws { try bool(kAudioHardwarePropertySleepingIsAllowed) } }
	public var allowsUnloading: Bool { get throws { try bool(kAudioHardwarePropertyUnloadingIsAllowed) } }
	public var shouldMixStereoToMono: Bool { get throws { try bool(kAudioHardwarePropertyMixStereoToMono) } }
	public var isInitializingOrExiting: Bool { get throws { try bool(kAudioHardwarePropertyIsInitingOrExiting) } }
	public var isProcessInputMuted: Bool { get throws { try bool(processInputMute) } }

	public func setDefaultInputDevice(_ device: AudioHardwareDevice) throws { try set(kAudioHardwarePropertyDefaultInputDevice, to: device.id) }
	public func setDefaultOutputDevice(_ device: AudioHardwareDevice) throws { try set(kAudioHardwarePropertyDefaultOutputDevice, to: device.id) }
	public func setDefaultSoundEffectsDevice(_ device: AudioHardwareDevice) throws { try set(kAudioHardwarePropertyDefaultSystemOutputDevice, to: device.id) }
	public func setAllowsHogMode(_ allowed: Bool) throws { try set(kAudioHardwarePropertyHogModeIsAllowed, to: allowed) }
	public func setAllowsSleeping(_ allowed: Bool) throws { try set(kAudioHardwarePropertySleepingIsAllowed, to: allowed) }
	public func setAllowsUnloading(_ allowed: Bool) throws { try set(kAudioHardwarePropertyUnloadingIsAllowed, to: allowed) }
	public func setShouldMixStereoToMono(_ doMix: Bool) throws { try set(kAudioHardwarePropertyMixStereoToMono, to: doMix) }
	public func setIsProcessInputMuted(_ muted: Bool) throws { try set(processInputMute, to: muted) }

	public func device(forUID UID: String) throws -> AudioHardwareDevice? {
		try object(kAudioHardwarePropertyTranslateUIDToDevice, forUID: UID, AudioHardwareDevice.init)
	}

	public func clock(forUID UID: String) throws -> AudioHardwareClock? {
		try object(kAudioHardwarePropertyTranslateUIDToClockDevice, forUID: UID, AudioHardwareClock.init)
	}

	/// `description` has the keys of AudioHardwareCreateAggregateDevice.
	public func makeAggregateDevice(description: [String: Any]) throws -> AudioHardwareAggregateDevice? {
		var device = AudioObjectID(kAudioObjectUnknown)
		try check(AudioHardwareCreateAggregateDevice(description as CFDictionary, &device))
		return device == kAudioObjectUnknown ? nil : AudioHardwareAggregateDevice(id: device)
	}

	public func destroyAggregateDevice(_ device: AudioHardwareAggregateDevice) throws {
		try check(AudioHardwareDestroyAggregateDevice(device.id))
	}

	public func unload() throws { try check(AudioHardwareUnload()) }
}
