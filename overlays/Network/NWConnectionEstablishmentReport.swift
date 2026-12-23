// Copyright (C) 2026 Lubos Dolezel
import Dispatch
import Foundation
import _SwiftNetworkOverlayShims

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
extension NWConnection {
    // The endpoint and protocol wrappers hold immutable snapshots of the C report.
    public struct EstablishmentReport: CustomDebugStringConvertible, @unchecked Sendable {
        public struct Resolution: @unchecked Sendable {
            public enum Source: Hashable, Sendable {
                case query
                case cache
                case expiredCache
            }

            public enum DNSProtocol: Hashable, Sendable {
                case unknown
                case udp
                case tcp
                case tls
                case https
            }

            public let source: Source
            public let duration: TimeInterval
            public let endpointCount: Int
            public let successfulEndpoint: NWEndpoint
            public let preferredEndpoint: NWEndpoint
            public var dnsProtocol: DNSProtocol { transport }
            private let transport: DNSProtocol

            fileprivate init?(_ report: nw_resolution_report_t) {
                guard
                    let successful = NWEndpoint(nw_resolution_report_copy_successful_endpoint(report)),
                    let preferred = NWEndpoint(nw_resolution_report_copy_preferred_endpoint(report))
                else { return nil }
                successfulEndpoint = successful
                preferredEndpoint = preferred
                duration = Double(nw_resolution_report_get_milliseconds(report)) / 1_000
                endpointCount = Int(nw_resolution_report_get_endpoint_count(report))
                switch nw_resolution_report_get_source(report) {
                case nw_report_resolution_source_cache: source = .cache
                case nw_report_resolution_source_expired_cache: source = .expiredCache
                default: source = .query
                }
                switch nw_resolution_report_get_protocol(report) {
                case nw_report_resolution_protocol_udp: transport = .udp
                case nw_report_resolution_protocol_tcp: transport = .tcp
                case nw_report_resolution_protocol_tls: transport = .tls
                case nw_report_resolution_protocol_https: transport = .https
                default: transport = .unknown
                }
            }
        }

        public struct Handshake: @unchecked Sendable {
            public let definition: NWProtocolDefinition
            public let handshakeDuration: TimeInterval
            public let handshakeRTT: TimeInterval
        }

        public let duration: TimeInterval
        public let attemptStartedAfterInterval: TimeInterval
        public let previousAttemptCount: Int
        public let usedProxy: Bool
        public let proxyConfigured: Bool
        public let proxyEndpoint: NWEndpoint?
        public let resolutions: [Resolution]
        public let handshakes: [Handshake]

        public var debugDescription: String {
            "EstablishmentReport(duration: \(duration), previousAttemptCount: \(previousAttemptCount), resolutions: \(resolutions.count), handshakes: \(handshakes.count))"
        }

        fileprivate init(_ report: nw_establishment_report_t) {
            duration = Double(nw_establishment_report_get_duration_milliseconds(report)) / 1_000
            attemptStartedAfterInterval = Double(nw_establishment_report_get_attempt_started_after_milliseconds(report)) / 1_000
            previousAttemptCount = Int(nw_establishment_report_get_previous_attempt_count(report))
            usedProxy = nw_establishment_report_get_used_proxy(report)
            proxyConfigured = nw_establishment_report_get_proxy_configured(report)
            proxyEndpoint = NWEndpoint(nw_establishment_report_copy_proxy_endpoint(report))

            var resolutionSteps: [Resolution] = []
            nw_establishment_report_enumerate_resolution_reports(report) { step in
                if let resolution = Resolution(step) { resolutionSteps.append(resolution) }
                return true
            }
            resolutions = resolutionSteps

            var protocolSteps: [Handshake] = []
            nw_establishment_report_enumerate_protocols(report) { protocolDefinition, milliseconds, rtt in
                let definition: NWProtocolDefinition
                if nw_protocol_definition_is_equal(protocolDefinition, NWProtocolTCP.definition.nw) {
                    definition = NWProtocolTCP.definition
                } else if nw_protocol_definition_is_equal(protocolDefinition, NWProtocolTLS.definition.nw) {
                    definition = NWProtocolTLS.definition
                } else {
                    definition = NWProtocolDefinition(protocolDefinition, "Unknown")
                }
                protocolSteps.append(Handshake(definition: definition,
                    handshakeDuration: Double(milliseconds) / 1_000,
                    handshakeRTT: Double(rtt) / 1_000))
                return true
            }
            handshakes = protocolSteps
        }
    }

    @preconcurrency
    public func requestEstablishmentReport(queue: DispatchQueue,
                                           completion: @escaping @Sendable (EstablishmentReport?) -> Void) {
        nw_connection_access_establishment_report(nw, queue) { report in
            completion(report.map(EstablishmentReport.init))
        }
    }
}
