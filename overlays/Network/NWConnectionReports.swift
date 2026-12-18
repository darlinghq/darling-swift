//===----------------------------------------------------------------------===//
//
// Network Swift overlay for Darling: NWConnection establishment and data transfer reports.
//
// Written from the public Network.framework interface. Darling's libnetwork has no
// reporting backend (no nw_connection_*_report entry points), so:
//   - requestEstablishmentReport completes with nil, the "no report available" case of the
//     interface's optional result;
//   - startDataTransferReport returns a PendingDataTransferReport whose collect(queue:completion:)
//     delivers a DataTransferReport with the real elapsed duration since the start call and
//     every counter and RTT zeroed. No traffic is measured.
//
//===----------------------------------------------------------------------===//

import Dispatch
import Foundation
import _SwiftNetworkOverlayShims

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
extension NWConnection {

	public struct EstablishmentReport : CustomDebugStringConvertible, Sendable {
		public var debugDescription: String {
			return "EstablishmentReport(duration: \(duration), attemptStartedAfterInterval: \(attemptStartedAfterInterval), "
				+ "previousAttemptCount: \(previousAttemptCount), usedProxy: \(usedProxy), proxyConfigured: \(proxyConfigured), "
				+ "resolutions: \(resolutions.count), handshakes: \(handshakes.count))"
		}

		public let duration: TimeInterval
		public let attemptStartedAfterInterval: TimeInterval
		public let previousAttemptCount: Int
		public let usedProxy: Bool
		public let proxyConfigured: Bool
		public let proxyEndpoint: NWEndpoint?

		public struct Resolution : Sendable {
			public enum Source : Sendable {
				case query
				case cache
				case expiredCache
			}

			public let source: Source
			public let duration: TimeInterval
			public let endpointCount: Int
			public let successfulEndpoint: NWEndpoint
			public let preferredEndpoint: NWEndpoint

			@available(macOS 11.0, iOS 14.0, watchOS 7.0, tvOS 14.0, *)
			public enum DNSProtocol : Sendable {
				case unknown
				case udp
				case tcp
				case tls
				case https
			}

			@available(macOS 11.0, iOS 14.0, watchOS 7.0, tvOS 14.0, *)
			public var dnsProtocol: DNSProtocol {
				return .unknown
			}
		}

		public let resolutions: [Resolution]

		public struct Handshake : Sendable {
			public let definition: NWProtocolDefinition
			public let handshakeDuration: TimeInterval
			public let handshakeRTT: TimeInterval
		}

		public let handshakes: [Handshake]
	}

	/// Darling has no establishment reporting backend, so the completion always receives nil.
	@preconcurrency
	public final func requestEstablishmentReport(queue: DispatchQueue, completion: @escaping @Sendable (_ report: EstablishmentReport?) -> Void) {
		queue.async { completion(nil) }
	}

	public struct DataTransferReport : CustomDebugStringConvertible, Sendable {
		public var debugDescription: String {
			return "DataTransferReport(duration: \(duration), pathReports: \(pathReports.count))"
		}

		public let duration: TimeInterval

		public struct PathReport : Sendable {
			public let interface: NWInterface
			public let receivedIPPacketCount: UInt64
			public let sentIPPacketCount: UInt64
			public let receivedTransportByteCount: UInt64
			public let receivedTransportDuplicateByteCount: UInt64
			public let receivedTransportOutOfOrderByteCount: UInt64
			public let sentTransportByteCount: UInt64
			public let retransmittedTransportByteCount: UInt64
			public let transportSmoothedRTT: TimeInterval
			public let transportMinimumRTT: TimeInterval
			public let transportRTTVariance: TimeInterval
			public let receivedApplicationByteCount: UInt64
			public let sentApplicationByteCount: UInt64

			internal init(zeroedFor interface: NWInterface) {
				self.interface = interface
				receivedIPPacketCount = 0
				sentIPPacketCount = 0
				receivedTransportByteCount = 0
				receivedTransportDuplicateByteCount = 0
				receivedTransportOutOfOrderByteCount = 0
				sentTransportByteCount = 0
				retransmittedTransportByteCount = 0
				transportSmoothedRTT = 0
				transportMinimumRTT = 0
				transportRTTVariance = 0
				receivedApplicationByteCount = 0
				sentApplicationByteCount = 0
			}
		}

		public let aggregatePathReport: PathReport
		public let pathReports: [PathReport]
	}

	public class PendingDataTransferReport : @unchecked Sendable {
		private let started: Date
		private let interface: NWInterface

		internal init(interface: NWInterface) {
			self.started = Date()
			self.interface = interface
		}

		/// Delivers a report with the elapsed time since startDataTransferReport() and zeroed counters.
		@preconcurrency
		public func collect(queue: DispatchQueue, completion: @escaping @Sendable (_ report: DataTransferReport) -> Void) {
			let path = DataTransferReport.PathReport(zeroedFor: interface)
			let report = DataTransferReport(duration: Date().timeIntervalSince(started),
				aggregatePathReport: path, pathReports: [path])
			queue.async { completion(report) }
		}
	}

	public final func startDataTransferReport() -> PendingDataTransferReport {
		// libnetwork on Darling may not provide a current path; attribute the report to a placeholder interface then.
		let interface = currentPath?.availableInterfaces.first ?? NWInterface(name: "unknown", type: .other, index: 0)
		return PendingDataTransferReport(interface: interface)
	}
}
