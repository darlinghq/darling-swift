// NWBrowser, written for Darling from Apple's public Network documentation. Darling's libnetwork has no
// Bonjour browsing, so a browser that is started fails with the DNS service error for a service that is not
// running, which a program has to handle anyway.

import Foundation
import Dispatch

public final class NWBrowser: @unchecked Sendable, CustomDebugStringConvertible {
	public enum Descriptor: Hashable, Sendable, CustomDebugStringConvertible {
		case bonjour(type: String, domain: String?)
		case bonjourWithTXTRecord(type: String, domain: String?)

		public var debugDescription: String {
			switch self {
			case .bonjour(let type, let domain), .bonjourWithTXTRecord(let type, let domain):
				return type + (domain ?? "")
			}
		}
	}

	public enum State: Equatable, Sendable {
		case setup
		case ready
		case failed(NWError)
		case cancelled
		case waiting(NWError)
	}

	public struct Result: Hashable, Sendable {
		public enum Change: Hashable, Sendable {
			case identical
			case added(Result)
			case removed(Result)
			case changed(old: Result, new: Result, flags: Flags)

			public struct Flags: OptionSet, Hashable, Sendable {
				public let rawValue: Int
				public init(rawValue: Int) { self.rawValue = rawValue }
			}
		}

		public let endpoint: NWEndpoint
	}

	public let descriptor: Descriptor
	public let parameters: NWParameters
	public private(set) var state: State = .setup
	public private(set) var browseResults: Set<Result> = []
	public private(set) var queue: DispatchQueue?
	public var stateUpdateHandler: ((State) -> Void)?
	public var browseResultsChangedHandler: ((Set<Result>, Set<Result.Change>) -> Void)?

	public init(for descriptor: Descriptor, using parameters: NWParameters) {
		self.descriptor = descriptor
		self.parameters = parameters
	}

	public var debugDescription: String { descriptor.debugDescription }

	public func start(queue: DispatchQueue) {
		guard self.queue == nil, state == .setup else { return }
		self.queue = queue
		queue.async {
			guard self.state == .setup else { return }
			// kDNSServiceErr_ServiceNotRunning
			self.move(to: .failed(.dns(-65563)))
		}
	}

	public func cancel() {
		(queue ?? .main).async {
			guard self.state != .cancelled else { return }
			self.move(to: .cancelled)
		}
	}

	private func move(to newState: State) {
		state = newState
		stateUpdateHandler?(newState)
		if newState == .cancelled {
			stateUpdateHandler = nil
			browseResultsChangedHandler = nil
		}
	}
}
