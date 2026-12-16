//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2018 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

import Foundation
import _SwiftNetworkOverlayShims

/// An NWInterface object represents an instance of a network interface of a specific
/// type, such as a Wi-Fi or Cellular interface.
@available(macOS 10.14, iOS 12.0, watchOS 5.0, tvOS 12.0, *)
public struct NWInterface : Hashable, CustomDebugStringConvertible, Sendable {

	public var debugDescription: String {
		return self.name
	}

	public static func ==(lhs: NWInterface, rhs: NWInterface) -> Bool {
		return lhs.index == rhs.index && lhs.name == rhs.name
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(self.index)
		hasher.combine(self.name)
	}

	/// Interface types represent the underlying media for a network link
	public enum InterfaceType: Sendable {
		/// A virtual or otherwise unknown interface type
		case other
		/// A Wi-Fi link
		case wifi
		/// A Cellular link
		case cellular
		/// A Wired Ethernet link
		case wiredEthernet
		/// The Loopback Interface
		case loopback

		internal var nw : nw_interface_type_t {
			switch self {
			case .wifi:
				return Network.nw_interface_type_wifi
			case .cellular:
				return Network.nw_interface_type_cellular
			case .wiredEthernet:
				return Network.nw_interface_type_wired
			case .loopback:
				return Network.nw_interface_type_loopback
			case .other:
				return Network.nw_interface_type_other
			}
		}

		internal init(_ nw: nw_interface_type_t) {
			switch nw {
			case Network.nw_interface_type_wifi:
				self = .wifi
			case Network.nw_interface_type_cellular:
				self = .cellular
			case Network.nw_interface_type_wired:
				self = .wiredEthernet
			case Network.nw_interface_type_loopback:
				self = .loopback
			default:
				self = .other
			}
		}
	}

	/// The interface type.
	public let type: InterfaceType

	/// The name of the interface, such as "en0"
	public let name: String

	/// The kernel index of the interface
	public let index: Int

	/// nil for an interface synthesised without libnetwork (see init(name:type:index:)).
	@usableFromInline internal let nw: nw_interface_t?

	internal init(name: String, type: InterfaceType, index: Int) {
		self.nw = nil
		self.type = type
		self.name = name
		self.index = index
	}

	/// The radio type of the interface's link. Interfaces whose link is not a
	/// radio (wired, loopback) have no radio type.
	@available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *)
	public enum RadioType: Equatable, Hashable, Sendable {
		/// The 802.11 standard a Wi-Fi link uses
		public enum WiFi: Equatable, Hashable, Sendable {
			case b
			case a
			case g
			case n
			case ac
			case ax
		}

		/// The radio access technology a cellular link uses
		public enum Cellular: Equatable, Hashable, Sendable {
			/// The variant of New Radio (5G) a cellular link uses
			public enum NewRadio5GVariant: Equatable, Hashable, Sendable {
				case sub6GHz
				case mmWave
			}

			case lte
			case dualConnectivity5G(NewRadio5GVariant)
			case standalone5G(NewRadio5GVariant)
			case wcdma
			case gsm
			case cdma
			case evdo
		}

		case wifi(WiFi)
		case cell(Cellular)
	}

	/// The radio type of the interface, or nil when its link is not a radio or
	/// the radio standard could not be determined.
	///
	/// The system framework exports this accessor in its ABI but does not declare
	/// it in its public interface; it therefore stays internal here while
	/// remaining usable from code the compiler inlines into clients.
	@available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *)
	@usableFromInline
	internal var radioType: RadioType? {
		guard let nw = self.nw else {
			return nil
		}
		switch nw_interface_get_radio_type(nw) {
		case Network.nw_interface_radio_type_wifi_b:
			return .wifi(.b)
		case Network.nw_interface_radio_type_wifi_a:
			return .wifi(.a)
		case Network.nw_interface_radio_type_wifi_g:
			return .wifi(.g)
		case Network.nw_interface_radio_type_wifi_n:
			return .wifi(.n)
		case Network.nw_interface_radio_type_wifi_ac:
			return .wifi(.ac)
		case Network.nw_interface_radio_type_wifi_ax:
			return .wifi(.ax)
		case Network.nw_interface_radio_type_cell_lte:
			return .cell(.lte)
		case Network.nw_interface_radio_type_cell_endc_sub6:
			return .cell(.dualConnectivity5G(.sub6GHz))
		case Network.nw_interface_radio_type_cell_endc_mmw:
			return .cell(.dualConnectivity5G(.mmWave))
		case Network.nw_interface_radio_type_cell_nr_sa_sub6:
			return .cell(.standalone5G(.sub6GHz))
		case Network.nw_interface_radio_type_cell_nr_sa_mmw:
			return .cell(.standalone5G(.mmWave))
		case Network.nw_interface_radio_type_cell_wcdma:
			return .cell(.wcdma)
		case Network.nw_interface_radio_type_cell_gsm:
			return .cell(.gsm)
		case Network.nw_interface_radio_type_cell_cdma:
			return .cell(.cdma)
		case Network.nw_interface_radio_type_cell_evdo:
			return .cell(.evdo)
		default:
			return nil
		}
	}


	internal init(_ nw: nw_interface_t) {
		self.nw = nw
		self.type = NWInterface.InterfaceType(nw_interface_get_type(nw))
		self.name = String(cString: nw_interface_get_name(nw))
		self.index = Int(nw_interface_get_index(nw))
	}

	internal init?(_ index: Int) {
		guard let nw = nw_interface_create_with_index(UInt32(index)) else {
			return nil
		}
		self.init(nw)
	}

	internal init?(_ name: String) {
		guard let nw = nw_interface_create_with_name(name) else {
			return nil
		}
		self.init(nw)
	}
}

/// An NWPath object represents a snapshot of network path state. This state
/// represents the known information about the local interface and routes that may
/// be used to send and receive data. If the network path for a connection changes
/// due to interface characteristics, addresses, or other attributes, a new NWPath
/// object will be generated. Note that the differences in the path attributes may not
/// be visible through public accessors, and these changes should be treated merely
/// as an indication that something about the network has changed.
@available(macOS 10.14, iOS 12.0, watchOS 5.0, tvOS 12.0, *)
public struct NWPath : Equatable, CustomDebugStringConvertible, Sendable {

	public var debugDescription: String {
		return String(describing: self.nw)
	}

	/// An NWPath status indicates if there is a usable route available upon which to send and receive data.
	public enum Status: Sendable {
		/// The path has a usable route upon which to send and receive data
		case satisfied
		/// The path does not have a usable route. This may be due to a network interface being down, or due to system policy.
		case unsatisfied
		/// The path does not currently have a usable route, but a connection attempt will trigger network attachment.
		case requiresConnection
	}

	public let status: NWPath.Status

	/// A list of all interfaces currently available to this path
	public let availableInterfaces: [NWInterface]

	/// Checks if the path uses an NWInterface that is considered to be expensive
	///
	/// Cellular interfaces are considered expensive. WiFi hotspots from an iOS device are considered expensive. Other
	/// interfaces may appear as expensive in the future.
	public let isExpensive : Bool
	public let supportsIPv4 : Bool
	public let supportsIPv6 : Bool
	public let supportsDNS : Bool

	/// Whether the path is considered constrained. A constrained path is one
	/// that the system considers to be bandwidth-limited, such as a Low Data
	/// Mode cellular link.
	@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
	public var isConstrained : Bool {
		if let path = self.nw {
			return nw_path_is_constrained(path)
		}
		return false
	}

	/// Whether the path is considered ultra-constrained, a stricter form of
	/// constrained used for links that carry very little data.
	@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
	public var isUltraConstrained : Bool {
		if let path = self.nw {
			return nw_path_is_ultra_constrained(path)
		}
		return false
	}

	/// The reason a path is unsatisfied.
	@available(macOS 11.0, iOS 14.2, watchOS 7.1, tvOS 14.2, *)
	public enum UnsatisfiedReason: Equatable, Hashable, Sendable {
		/// No reason is available
		case notAvailable
		/// The user has disabled cellular
		case cellularDenied
		/// The user has disabled Wi-Fi
		case wifiDenied
		/// The user has disabled local network access
		case localNetworkDenied
		/// A required VPN is not active
		@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
		case vpnInactive
	}

	/// The reason the path is unsatisfied, or .notAvailable when there is no
	/// reason to report. A satisfied path reports .notAvailable.
	@available(macOS 11.0, iOS 14.2, watchOS 7.1, tvOS 14.2, *)
	public var unsatisfiedReason: UnsatisfiedReason {
		guard let path = self.nw else {
			return .notAvailable
		}
		switch nw_path_get_unsatisfied_reason(path) {
		case Network.nw_path_unsatisfied_reason_cellular_denied:
			return .cellularDenied
		case Network.nw_path_unsatisfied_reason_wifi_denied:
			return .wifiDenied
		case Network.nw_path_unsatisfied_reason_local_network_denied:
			return .localNetworkDenied
		case Network.nw_path_unsatisfied_reason_vpn_inactive:
			if #available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *) {
				return .vpnInactive
			}
			return .notAvailable
		default:
			return .notAvailable
		}
	}

	/// The measured quality of the path's link.
	@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
	public enum LinkQuality: Equatable, Hashable, Sendable {
		/// No link quality measurement is available
		case unknown
		/// Link quality is minimal
		case minimal
		/// Link quality is moderate
		case moderate
		/// Link quality is good
		case good
	}

	/// The measured quality of the path's link, or .unknown when no
	/// measurement is available.
	@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
	public var linkQuality: LinkQuality {
		guard let path = self.nw else {
			return .unknown
		}
		switch nw_path_get_link_quality(path) {
		case Network.nw_link_quality_minimal:
			return .minimal
		case Network.nw_link_quality_moderate:
			return .moderate
		case Network.nw_link_quality_good:
			return .good
		default:
			return .unknown
		}
	}

	/// The routers acting as gateways for the path. The list is empty when the
	/// path has no gateways.
	@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
	public var gateways: [NWEndpoint] {
		guard let path = self.nw else {
			return []
		}
		var gateways = [NWEndpoint]()
		nw_path_enumerate_gateways(path, { (gateway) in
			if let endpoint = NWEndpoint(gateway) {
				gateways.append(endpoint)
			}
			return true
		})
		return gateways
	}

	/// Check the local endpoint set on a path. This will be nil for paths
	/// from an NWPathMonitor. For paths from an NWConnection, this will
	/// be set to the local address and port in use by the connection.
	public let localEndpoint: NWEndpoint?

	/// Check the remote endpoint set on a path. This will be nil for paths
	/// from an NWPathMonitor. For paths from an NWConnection, this will
	/// be set to the remote address and port in use by the connection.
	public let remoteEndpoint: NWEndpoint?

	/// Checks if the path uses an NWInterface with the specified type
	public func usesInterfaceType(_ type: NWInterface.InterfaceType) -> Bool {
		if let path = self.nw {
			return nw_path_uses_interface_type(path, type.nw)
		}
		return false
	}

	internal let nw: nw_path_t?

	internal init(_ path: nw_path_t?) {
		var interfaces = [NWInterface]()
		var local: NWEndpoint? = nil
		var remote: NWEndpoint? = nil
		if let path = path {
			let nwstatus = nw_path_get_status(path)
			switch (nwstatus) {
			case Network.nw_path_status_satisfied:
				self.status = .satisfied
			case Network.nw_path_status_satisfiable:
				self.status = .requiresConnection
			default:
				self.status = .unsatisfied
			}
			self.isExpensive = nw_path_is_expensive(path)
			self.supportsDNS = nw_path_has_dns(path)
			self.supportsIPv4 = nw_path_has_ipv4(path)
			self.supportsIPv6 = nw_path_has_ipv6(path)

			nw_path_enumerate_interfaces(path, { (interface) in
				interfaces.append(NWInterface(interface))
				return true
			})

			if let nwlocal = nw_path_copy_effective_local_endpoint(path) {
				local = NWEndpoint(nwlocal)
			}
			if let nwremote = nw_path_copy_effective_remote_endpoint(path) {
				remote = NWEndpoint(nwremote)
			}
		} else {
			self.status = .unsatisfied
			self.isExpensive = false
			self.supportsDNS = false
			self.supportsIPv4 = false
			self.supportsIPv6 = false
		}
		self.availableInterfaces = interfaces
		self.nw = path
		self.localEndpoint = local
		self.remoteEndpoint = remote
	}

	public static func ==(lhs: NWPath, rhs: NWPath) -> Bool {
		if let lnw = lhs.nw, let rnw = rhs.nw {
			return nw_path_is_equal(lnw, rnw)
		}
		return lhs.nw == nil && rhs.nw == nil
	}
}

/// The state backing an asynchronous iteration of an NWPathMonitor. Every
/// access is made while holding the state's lock, so the state can be shared
/// across concurrency domains.
private final class NWPathMonitorIterationState: @unchecked Sendable {

	private let lock = NSLock()

	/// Set once the monitor has been cancelled; an iteration of a cancelled
	/// monitor never produces another path.
	var cancelled = false

	/// The newest path the monitor has delivered and no iterator has consumed.
	var pendingPath: NWPath?

	/// The iterator waiting for the next delivered path, if there is one.
	var continuation: CheckedContinuation<NWPath?, Never>?

	/// Run body while holding the state's lock.
	func withLock<Result>(_ body: () -> Result) -> Result {
		self.lock.lock()
		defer { self.lock.unlock() }
		return body()
	}
}

/// The NWPathMonitor allows the caller to fetch the current global path (or
/// a path restricted to a specific network interface type). The path for the monitor
/// is an observable property that will be updated upon each network change.
/// Paths generated by a path monitor are not specific to a given endpoint, and
/// will not have the localEndpoint or remoteEndpoint properties set.
/// The paths will watch the state of multiple interfaces, and allows the
/// application to enumerate the available interfaces for use in creating connections
/// or listeners bound to specific interfaces.
// NOTE: older overlays had Network.NWPathMonitor as the ObjC name.
// The two must coexist, so it was renamed. The old name must not be
// used in the new runtime. _TtC7Network14_NWPathMonitor is the
// mangled name for Network._NWPathMonitor.
@_objcRuntimeName(_TtC7Network14_NWPathMonitor)
@available(macOS 10.14, iOS 12.0, watchOS 5.0, tvOS 12.0, *)
public final class NWPathMonitor {

	/// Access the current network path tracked by the monitor
	public var currentPath = NWPath(nil)
	fileprivate let nw : nw_path_monitor_t
	private let iterationState = NWPathMonitorIterationState()

	/// The queue an asynchronous iteration starts a monitor on when the caller
	/// never started the monitor itself.
	private static let iteratorQueue = DispatchQueue(label: "NWPathMonitor.iterator")

	/// Set a block to be called when the network path changes
	private var _pathUpdateHandler: ((_ newPath: NWPath) -> Void)?
	public var pathUpdateHandler: ((_ newPath: NWPath) -> Void)? {
		set {
			self._pathUpdateHandler = newValue
		}
		get {
			return self._pathUpdateHandler
		}
	}

	/// Start the path monitor and set a queue on which path updates
	/// will be delivered.
	/// Start should only be called once on a monitor, and multiple calls to start will
	/// be ignored.
	public func start(queue: DispatchQueue) {
		self._queue = queue
		nw_path_monitor_set_queue(self.nw, queue)
		nw_path_monitor_start(self.nw)
	}

	/// Cancel the path monitor, after which point no more path updates will
	/// be delivered.
	public func cancel() {
		let continuation = self.iterationState.withLock { () -> CheckedContinuation<NWPath?, Never>? in
			self.iterationState.cancelled = true
			self.iterationState.pendingPath = nil
			let continuation = self.iterationState.continuation
			self.iterationState.continuation = nil
			return continuation
		}
		nw_path_monitor_cancel(self.nw)
		continuation?.resume(returning: nil)
	}

	private var _queue: DispatchQueue?

	/// Get queue used for delivering the pathUpdateHandler block.
	/// If the path monitor has not yet been started, the queue will be nil. Once the
	/// path monitor has been started, the queue will be valid.
	public var queue: DispatchQueue? {
		get {
			return self._queue
		}
	}


	/// Create a network path monitor to monitor overall network state for the
	/// system. This allows enumeration of all interfaces that are available for
	/// general use by the application.
	public init() {
		self.nw = nw_path_monitor_create()
		self.configurePathUpdates()
	}

	/// Create a network path monitor that watches a single interface type.
	public init(requiredInterfaceType: NWInterface.InterfaceType) {
		self.nw = nw_path_monitor_create_with_type(requiredInterfaceType.nw)
		self.configurePathUpdates()
	}

	/// Create a network path monitor that watches the system path but ignores
	/// the given interface types.
	@available(macOS 11.0, iOS 14.0, watchOS 7.0, tvOS 14.0, *)
	public init(prohibitedInterfaceTypes: [NWInterface.InterfaceType]) {
		let monitor = nw_path_monitor_create()
		for type in prohibitedInterfaceTypes {
			nw_path_monitor_prohibit_interface_type(monitor, type.nw)
		}
		self.nw = monitor
		self.configurePathUpdates()
	}

	/// A path monitor for an Ethernet channel. Darling does not model Ethernet
	/// channels, so the monitor reports the system path restricted to wired
	/// interfaces.
	@available(macOS 13.0, *)
	public static var ethernetChannel: NWPathMonitor {
		return NWPathMonitor(requiredInterfaceType: .wiredEthernet)
	}

	// Exported in the system framework's ABI, like NWInterface.radioType.
	@usableFromInline
	internal init(_ monitor: nw_path_monitor_t) {
		self.nw = monitor
		self.configurePathUpdates()
	}

	/// Hand a path update to an asynchronous iteration, waking an iterator that
	/// is waiting for one. An update that arrives while no iterator is waiting
	/// is coalesced into the newest pending path.
	private func deliverPathToIterator(_ path: NWPath) {
		let continuation = self.iterationState.withLock { () -> CheckedContinuation<NWPath?, Never>? in
			let continuation = self.iterationState.continuation
			self.iterationState.continuation = nil
			if continuation == nil {
				self.iterationState.pendingPath = path
			}
			return continuation
		}
		continuation?.resume(returning: path)
	}

	/// Return the next path delivered by the monitor, waiting for one when the
	/// iteration has already consumed every path the monitor delivered.
	fileprivate func nextPath() async -> NWPath? {
		return await withCheckedContinuation { (continuation: CheckedContinuation<NWPath?, Never>) in
			var waiting = false
			let path: NWPath? = self.iterationState.withLock {
				if self.iterationState.cancelled {
					return nil
				}
				if let pending = self.iterationState.pendingPath {
					self.iterationState.pendingPath = nil
					return pending
				}
				self.iterationState.continuation = continuation
				waiting = true
				return nil
			}
			if !waiting {
				continuation.resume(returning: path)
			}
		}
	}

	private func configurePathUpdates() {
		nw_path_monitor_set_update_handler(self.nw) { (newPath) in
			self.currentPath = NWPath(newPath)
			self.deliverPathToIterator(self.currentPath)
			if let handler = self._pathUpdateHandler {
				handler(self.currentPath)
			}
		}
	}
}

/// An NWPathMonitor is an asynchronous sequence of the path updates it
/// delivers: the first element is the newest path the monitor has delivered,
/// and each later element is a subsequent update. Cancelling the monitor ends
/// the sequence.
@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
extension NWPathMonitor: Sendable, CustomDebugStringConvertible, AsyncSequence {

	public typealias Element = NWPath

	public typealias AsyncIterator = NWPathMonitor.Iterator

	public var debugDescription: String {
		return String(describing: self.nw)
	}

	/// An iterator over the path updates delivered by an NWPathMonitor.
	public struct Iterator: AsyncIteratorProtocol {

		public typealias Element = NWPathMonitor.Element

		private let monitor: NWPathMonitor

		fileprivate init(_ monitor: NWPathMonitor) {
			self.monitor = monitor
		}

		public mutating func next() async -> NWPathMonitor.Element? {
			return await self.monitor.nextPath()
		}
	}

	public func makeAsyncIterator() -> NWPathMonitor.Iterator {
		// The system framework delivers path updates to an asynchronous iteration
		// even when the caller never started the monitor. Starting it here on an
		// internal queue preserves that behavior.
		if self._queue == nil {
			self.start(queue: NWPathMonitor.iteratorQueue)
		}
		return Iterator(self)
	}
}
