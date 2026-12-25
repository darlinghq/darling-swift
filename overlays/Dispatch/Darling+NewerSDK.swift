//===----------------------------------------------------------------------===//
//
// Additions for binaries built against newer macOS SDKs than the last open-source
// Dispatch overlay (Swift 5.4). Written for Darling from the public API surface.
//
//===----------------------------------------------------------------------===//

@_implementationOnly import _SwiftDispatchOverlayShims

private func clampedIntProduct(_ m1: Int, _ m2: UInt64) -> Int {
	assert(m2 > 0, "multiplier must be positive")
	let (result, overflow) = m1.multipliedReportingOverflow(by: Int(m2))
	if overflow {
		return m1 > 0 ? Int.max : Int.min
	}
	return result
}

// DispatchTime's distance/advanced moved out of the Combine scheduler support into the base overlay.
@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension DispatchTime {
	public func distance(to other: DispatchTime) -> DispatchTimeInterval {
		let lhs = other.uptimeNanoseconds
		let rhs = uptimeNanoseconds
		if lhs >= rhs {
			return DispatchTimeInterval.nanoseconds(Int(lhs - rhs))
		} else {
			return DispatchTimeInterval.nanoseconds(0 - Int(rhs - lhs))
		}
	}

	public func advanced(by n: DispatchTimeInterval) -> DispatchTime {
		return self + n
	}
}

// The names libdispatch 1542's headers give to Swift, for older headers. CMakeLists.txt defines the condition.
#if !DARLING_DISPATCH_SWIFT_NAMES
public typealias DispatchSerialQueue = OS_dispatch_queue_serial
public typealias _DispatchSerialExecutorQueue = OS_dispatch_queue_serial_executor
public typealias DispatchConcurrentQueue = OS_dispatch_queue_concurrent
public typealias DispatchWorkloop = OS_dispatch_workloop

@available(macOS 10.14, iOS 12.0, tvOS 12.0, watchOS 5.0, *)
private func __dispatch_workloop_set_autorelease_frequency(_ workloop: DispatchWorkloop, _ frequency: __dispatch_autorelease_frequency_t) {
	dispatch_workloop_set_autorelease_frequency(workloop, frequency)
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
private func __dispatch_workloop_set_os_workgroup(_ workloop: DispatchWorkloop, _ workgroup: WorkGroup) {
	dispatch_workloop_set_os_workgroup(workloop, workgroup)
}
#endif

// DispatchSerialQueue (macOS 14 SDK).
@available(macOS 10.10, iOS 8.0, *)
extension DispatchSerialQueue {
	public struct Attributes : OptionSet {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }

		@available(macOS 10.12, iOS 10.0, tvOS 10.0, watchOS 3.0, *)
		public static let initiallyInactive = Attributes(rawValue: 1<<2)

		fileprivate func _attr() -> __OS_dispatch_queue_attr? {
			var attr: __OS_dispatch_queue_attr? = nil
			if #available(macOS 10.12, iOS 10.0, tvOS 10.0, watchOS 3.0, *) {
				if self.contains(.initiallyInactive) {
					attr = __dispatch_queue_attr_make_initially_inactive(attr)
				}
			}
			return attr
		}
	}

	public convenience init(
		label: String,
		qos: DispatchQoS = .unspecified,
		attributes: Attributes = [],
		autoreleaseFrequency: DispatchQueue.AutoreleaseFrequency = .workItem,
		target: DispatchQueue? = nil)
	{
		var attr = attributes._attr()
		if autoreleaseFrequency != .inherit {
			attr = autoreleaseFrequency._attr(attr: attr)
		}
		if qos != .unspecified {
			attr = __dispatch_queue_attr_make_with_qos_class(attr, qos.qosClass.rawValue, Int32(qos.relativePriority))
		}
		self.init(__label: label, attr: attr, queue: target)
	}
}

// DispatchSerialQueue as a Swift concurrency executor (macOS 14 SDK).
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension _DispatchSerialExecutorQueue: @unchecked Sendable, SerialExecutor {
	public func enqueue(_ job: consuming ExecutorJob) {
		let job = UnownedJob(job)
		let executor = asUnownedSerialExecutor()
		self.async {
			job.runSynchronously(on: executor)
		}
	}

	public func asUnownedSerialExecutor() -> UnownedSerialExecutor {
		return UnownedSerialExecutor(ordinary: self)
	}
}

// The non-Sendable submission entry points of the macOS 14 SDK. Same behaviour as async/asyncAfter; the block is not
// required to be @Sendable.
extension DispatchQueue {
	@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
	public func asyncUnsafe(
		group: DispatchGroup? = nil,
		qos: DispatchQoS = .unspecified,
		flags: DispatchWorkItemFlags = [],
		execute work: @escaping @convention(block) () -> Void)
	{
		async(group: group, qos: qos, flags: flags, execute: work)
	}

	@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
	public func asyncAfterUnsafe(
		deadline: DispatchTime,
		qos: DispatchQoS = .unspecified,
		flags: DispatchWorkItemFlags = [],
		execute work: @escaping @convention(block) () -> Void)
	{
		asyncAfter(deadline: deadline, qos: qos, flags: flags, execute: work)
	}

	@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
	public func asyncAfterUnsafe(
		wallDeadline: DispatchWallTime,
		qos: DispatchQoS = .unspecified,
		flags: DispatchWorkItemFlags = [],
		execute work: @escaping @convention(block) () -> Void)
	{
		asyncAfter(wallDeadline: wallDeadline, qos: qos, flags: flags, execute: work)
	}
}

// DispatchQueue as a Swift concurrency task executor (macOS 15.4 SDK).
@available(macOS 15.4, iOS 18.4, tvOS 18.4, watchOS 11.4, *)
extension DispatchQueue: TaskExecutor {
	public func enqueue(_ job: UnownedJob) {
		let executor = asUnownedTaskExecutor()
		self.async {
			job.runSynchronously(on: executor)
		}
	}

	public func asUnownedTaskExecutor() -> UnownedTaskExecutor {
		return UnownedTaskExecutor(ordinary: self)
	}
}

// description (macOS 15): observed on macOS 26.7.3 (probe in the review of this change, public API only): a value that is
// exactly .normal, .warning or .critical prints its name; every other value (empty, a combination, .all, an unknown bit) prints
// its raw value in decimal.
// Test: overlays/tests/combine_schedulers.swift (memory pressure description).
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *)
extension DispatchSource.MemoryPressureEvent: CustomStringConvertible {
	public var description: String {
		switch self {
		case .normal: return "normal"
		case .warning: return "warning"
		case .critical: return "critical"
		default: return String(rawValue)
		}
	}
}

// DispatchConcurrentQueue (macOS 14 SDK).
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension DispatchConcurrentQueue {
	public struct Attributes : OptionSet, Sendable {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }

		public static let initiallyInactive = Attributes(rawValue: 1<<2)
	}

	public convenience init(
		label: String,
		qos: DispatchQoS = .unspecified,
		attributes: Attributes = [],
		autoreleaseFrequency: DispatchQueue.AutoreleaseFrequency = .workItem,
		target: DispatchQueue? = nil)
	{
		var attr: __OS_dispatch_queue_attr? = _swift_dispatch_queue_concurrent()
		if attributes.contains(.initiallyInactive) {
			attr = __dispatch_queue_attr_make_initially_inactive(attr)
		}
		if autoreleaseFrequency != .inherit {
			attr = autoreleaseFrequency._attr(attr: attr)
		}
		if qos != .unspecified {
			attr = __dispatch_queue_attr_make_with_qos_class(attr, qos.qosClass.rawValue, Int32(qos.relativePriority))
		}
		self.init(__label: label, attr: attr, queue: target)
	}
}

// DispatchWorkloop (macOS 14 SDK). The SDK's Attributes has no members.
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension DispatchWorkloop {
	public struct Attributes : OptionSet, Sendable {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }
	}

	public convenience init(
		label: String,
		attributes: Attributes = [],
		autoreleaseFrequency: DispatchQueue.AutoreleaseFrequency = .workItem,
		osWorkgroup: WorkGroup? = nil)
	{
		// The setters below abort on an active workloop, so it is created inactive and activated at the end.
		self.init(__inactiveLabel: label)
		if autoreleaseFrequency != .inherit {
			__dispatch_workloop_set_autorelease_frequency(self, autoreleaseFrequency._rawValue)
		}
		if let workgroup = osWorkgroup {
			__dispatch_workloop_set_os_workgroup(self, workgroup)
		}
		activate()
	}
}

// DISPATCH_MEMORYPRESSURE_PROC_LIMIT_WARN and _CRITICAL (libdispatch private/source_private.h; xnu bsd/sys/event.h).
extension DispatchSource.MemoryPressureEvent {
	public static let procLimitWarn = DispatchSource.MemoryPressureEvent(rawValue: 0x10)
	public static let procLimitCritical = DispatchSource.MemoryPressureEvent(rawValue: 0x20)
}
