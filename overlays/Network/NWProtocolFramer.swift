// Copyright (C) 2026 Darling contributors

import Dispatch
import Foundation

/// A custom protocol that frames or transforms the content of a connection, implemented by a type of the application.
///
/// The protocol runs in the connection, as an nw_framer: each connection attempt gets an instance of the
/// implementation, which is called on a private queue of the connection.
@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
public class NWProtocolFramer: NWProtocol {

	/// The identity of a custom protocol. Each definition is only equal to itself, even with the same implementation.
	public class Definition: NWProtocolDefinition {
		/// Creates a definition for an implementation.
		public init(implementation: any NWProtocolFramerImplementation.Type) {
			super.init(nw_framer_create_definition(implementation.label, 0 /* NW_FRAMER_CREATE_FLAGS_DEFAULT */) { framer in
				NWProtocolFramer.start(implementation, Instance(framer))
			}, implementation.label)
		}
	}

	/// The options that add a custom protocol to a protocol stack.
	public class Options: NWProtocolOptions {
		/// Creates options for a custom protocol.
		public init(definition: NWProtocolFramer.Definition) {
			super.init(nw_framer_create_options(definition.nw))
		}

		override internal init(_ nw: nw_protocol_options_t) {
			super.init(nw)
		}

		/// A value for the implementation, which finds it in the options of its instance.
		@available(macOS 12.3, iOS 15.4, watchOS 8.4, tvOS 15.4, *)
		public subscript(key: String) -> Any? {
			get {
				return nw_framer_options_copy_object_value(self.nw, key)
			}
			set {
				nw_framer_options_set_object_value(self.nw, key, newValue.map { $0 as AnyObject })
			}
		}
	}

	/// What a custom protocol and the application tell each other about a message, as values with a key.
	public class Message: NWProtocolMetadata {
		/// Creates an empty message for a custom protocol.
		public init(definition: NWProtocolFramer.Definition) {
			super.init(nw_framer_protocol_create_message(definition.nw))
		}

		/// Creates an empty message in an implementation.
		public init(instance: NWProtocolFramer.Instance) {
			super.init(nw_framer_message_create(instance.nw))
		}

		override internal init(_ nw: nw_protocol_metadata_t) {
			super.init(nw)
		}

		/// A value of the message.
		public subscript(key: String) -> Any? {
			get {
				return nw_framer_message_copy_object_value(self.nw, key)
			}
			set {
				nw_framer_message_set_object_value(self.nw, key, newValue.map { $0 as AnyObject })
			}
		}
	}

	/// The state of a custom protocol after its start.
	public enum StartResult {
		/// The protocol can send and receive content.
		case ready
		/// The protocol has a handshake to do, and calls markReady() afterwards.
		case willMarkReady
	}

	/// A custom protocol in one connection attempt. It may only be used in a call to the implementation, or in a block
	/// passed to async(execute:).
	public final class Instance: CustomDebugStringConvertible, @unchecked Sendable {
		internal let nw: nw_framer_t

		fileprivate init(_ nw: nw_framer_t) {
			self.nw = nw
		}

		/// When wakeup(framer:) is called.
		public enum WakeupTime {
			/// A number of milliseconds from now
			case milliseconds(UInt64)
			/// Never, which also cancels an earlier wakeup
			case forever
		}

		public var debugDescription: String {
			return String("\(self.nw)")
		}

		/// The remote endpoint of the connection attempt
		public var remote: NWEndpoint? {
			return NWEndpoint(nw_framer_copy_remote_endpoint(self.nw))
		}

		/// The local endpoint of the connection attempt
		public var local: NWEndpoint? {
			return NWEndpoint(nw_framer_copy_local_endpoint(self.nw))
		}

		/// The parameters of the connection
		public var parameters: NWParameters? {
			return nw_framer_copy_parameters(self.nw).map { NWParameters(nw: $0) }
		}

		/// The options that added the protocol to the stack
		@available(macOS 12.3, iOS 15.4, watchOS 8.4, tvOS 15.4, *)
		public var options: NWProtocolFramer.Options {
			return NWProtocolFramer.Options(nw_framer_copy_options(self.nw))
		}

		/// Ends the handshake of a protocol that has returned .willMarkReady.
		public func markReady() {
			nw_framer_mark_ready(self.nw)
		}

		/// Ends the connection with an error, or without one if the protocol has closed it.
		public func markFailed(error: NWError?) {
			let code: Int32
			switch error {
			case nil: code = 0
			case .posix(let posixError): code = posixError.rawValue
			case .dns(let dnsError): code = Int32(dnsError)
			case .tls(let tlsError): code = Int32(tlsError)
			case .wifiAware(let errorCode): code = errorCode
			}
			nw_framer_mark_failed_with_error(self.nw, code)
		}

		/// Adds a protocol above this one, which starts when this one is ready. Throws if that is not possible, as
		/// when this protocol is ready already.
		public func prependApplicationProtocol(options: NWProtocolOptions) throws {
			if !nw_framer_prepend_application_protocol(self.nw, options.nw) {
				throw NWError.posix(.EINVAL)
			}
		}

		/// Lets all further input go past handleInput(framer:).
		public func passThroughInput() {
			nw_framer_pass_through_input(self.nw)
		}

		/// Lets all further output go past handleOutput(framer:message:messageLength:isComplete:).
		public func passThroughOutput() {
			nw_framer_pass_through_output(self.nw)
		}

		/// Schedules the one wakeup of the protocol, instead of an earlier one.
		public func scheduleWakeup(wakeupTime: WakeupTime) {
			switch wakeupTime {
			case .milliseconds(let milliseconds):
				nw_framer_schedule_wakeup(self.nw, milliseconds)
			case .forever:
				nw_framer_schedule_wakeup(self.nw, UInt64.max /* NW_FRAMER_WAKEUP_TIME_FOREVER */)
			}
		}

		/// Runs a block in which the instance may be used.
		public func async(execute: @escaping () -> Void) {
			nw_framer_async(self.nw, execute)
		}

		/// Examines input. The closure returns how many bytes to move on by. Returns false if there is less than the
		/// minimum.
		public func parseInput(minimumIncompleteLength: Int, maximumLength: Int,
							   parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
			return nw_framer_parse_input(self.nw, minimumIncompleteLength, maximumLength, nil) { (buffer, length, isComplete) in
				parse(buffer.map { UnsafeMutableRawBufferPointer(start: $0, count: length) }, isComplete)
			}
		}

		/// Examines the message being sent, as parseInput does with input.
		public func parseOutput(minimumIncompleteLength: Int, maximumLength: Int,
								parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
			return nw_framer_parse_output(self.nw, minimumIncompleteLength, maximumLength, nil) { (buffer, length, isComplete) in
				parse(buffer.map { UnsafeMutableRawBufferPointer(start: $0, count: length) }, isComplete)
			}
		}

		/// Delivers data of the protocol to the application.
		public func deliverInput(data: Data, message: NWProtocolFramer.Message, isComplete: Bool) {
			data.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
				withBytes(buffer) { nw_framer_deliver_input(self.nw, $0, buffer.count, message.nw, isComplete) }
			}
		}

		/// Delivers the next bytes of the input to the application. Returns false if they are not all there: the rest
		/// is delivered when it arrives.
		public func deliverInputNoCopy(length: Int, message: NWProtocolFramer.Message, isComplete: Bool) -> Bool {
			return nw_framer_deliver_input_no_copy(self.nw, length, message.nw, isComplete)
		}

		/// Sends data of the protocol.
		public func writeOutput(data: Data) {
			data.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
				withBytes(buffer) { nw_framer_write_output(self.nw, $0, buffer.count) }
			}
		}

		/// Sends data of the protocol.
		public func writeOutput<Output: DataProtocol>(data: Output) {
			writeOutput(data: Data(data))
		}

		/// Sends the next bytes of the message being sent. Throws if it has less left.
		public func writeOutputNoCopy(length: Int) throws {
			if !nw_framer_write_output_no_copy(self.nw, length) {
				throw NWError.posix(.EINVAL)
			}
		}

		// Empty data may have no address, which the C functions do not take.
		private func withBytes(_ buffer: UnsafeRawBufferPointer, _ body: (UnsafePointer<UInt8>) -> Void) {
			if let bytes = buffer.bindMemory(to: UInt8.self).baseAddress {
				body(bytes)
			} else {
				withUnsafePointer(to: 0, body)
			}
		}
	}

	// The handlers hold the implementation until the connection has called the cleanup handler and lets go of them.
	private static func start(_ type: any NWProtocolFramerImplementation.Type, _ instance: Instance) -> nw_framer_start_result_t {
		let implementation = type.init(framer: instance)
		nw_framer_set_input_handler(instance.nw) { _ in
			implementation.handleInput(framer: instance)
		}
		nw_framer_set_output_handler(instance.nw) { (_, message, length, isComplete) in
			// Content that was sent without a message comes with an empty one.
			let message = (message as nw_framer_message_t?).map { Message($0) } ?? Message(instance: instance)
			implementation.handleOutput(framer: instance, message: message, messageLength: length, isComplete: isComplete)
		}
		nw_framer_set_wakeup_handler(instance.nw) { _ in
			implementation.wakeup(framer: instance)
		}
		nw_framer_set_stop_handler(instance.nw) { _ in
			implementation.stop(framer: instance)
		}
		nw_framer_set_cleanup_handler(instance.nw) { _ in
			implementation.cleanup(framer: instance)
		}
		switch implementation.start(framer: instance) {
		case .ready:
			return Network.nw_framer_start_result_ready
		case .willMarkReady:
			return Network.nw_framer_start_result_will_mark_ready
		}
	}
}

/// An implementation of a custom protocol. The calls are made on a private queue of the connection, one at a time.
@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
public protocol NWProtocolFramerImplementation: AnyObject {
	/// The name of the protocol, for debugging
	static var label: String { get }

	/// Creates the implementation for one connection attempt.
	init(framer: NWProtocolFramer.Instance)

	/// Starts the protocol when the ones below it are connected.
	func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult

	/// Handles new input. Returns how many bytes the protocol waits for, or 0 for any number.
	func handleInput(framer: NWProtocolFramer.Instance) -> Int

	/// Handles a message, or a part of one, that is being sent. What it does not write is discarded.
	func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool)

	/// Handles the wakeup that the protocol has scheduled.
	func wakeup(framer: NWProtocolFramer.Instance)

	/// Ends the protocol. Returns false if it has more to do, and then calls markFailed(error:) when it is done.
	func stop(framer: NWProtocolFramer.Instance) -> Bool

	/// Lets go of resources. This is the last call.
	func cleanup(framer: NWProtocolFramer.Instance)
}
