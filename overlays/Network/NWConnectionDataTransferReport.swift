// Copyright (C) 2026 Lubos Dolezel
import Dispatch
import Foundation
import _SwiftNetworkOverlayShims

@available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *)
extension NWInterface {
    public enum RadioType: Sendable {
        public enum WiFi: Hashable, Sendable {
            case b, a, g, n, ac, ax
        }

        public enum Cellular: Sendable {
            public enum NewRadio5GVariant: Hashable, Sendable {
                case sub6GHz, mmWave
            }

            case lte
            case dualConnectivity5G(NewRadio5GVariant)
            case standalone5G(NewRadio5GVariant)
            case wcdma, gsm, cdma, evdo
        }

        case wifi(WiFi)
        case cell(Cellular)

        fileprivate init?(_ radio: nw_interface_radio_type_t) {
            switch radio {
            case nw_interface_radio_type_wifi_b: self = .wifi(.b)
            case nw_interface_radio_type_wifi_a: self = .wifi(.a)
            case nw_interface_radio_type_wifi_g: self = .wifi(.g)
            case nw_interface_radio_type_wifi_n: self = .wifi(.n)
            case nw_interface_radio_type_wifi_ac: self = .wifi(.ac)
            case nw_interface_radio_type_wifi_ax: self = .wifi(.ax)
            case nw_interface_radio_type_cell_lte: self = .cell(.lte)
            case nw_interface_radio_type_cell_endc_sub6: self = .cell(.dualConnectivity5G(.sub6GHz))
            case nw_interface_radio_type_cell_endc_mmw: self = .cell(.dualConnectivity5G(.mmWave))
            case nw_interface_radio_type_cell_nr_sa_sub6: self = .cell(.standalone5G(.sub6GHz))
            case nw_interface_radio_type_cell_nr_sa_mmw: self = .cell(.standalone5G(.mmWave))
            case nw_interface_radio_type_cell_wcdma: self = .cell(.wcdma)
            case nw_interface_radio_type_cell_gsm: self = .cell(.gsm)
            case nw_interface_radio_type_cell_cdma: self = .cell(.cdma)
            case nw_interface_radio_type_cell_evdo: self = .cell(.evdo)
            default: return nil
            }
        }
    }
}

@available(macOS 10.15, iOS 13.0, watchOS 6.0, tvOS 13.0, *)
extension NWConnection {
    public struct DataTransferReport: CustomDebugStringConvertible, Sendable {
        // NWInterface wraps an immutable snapshot of the selected interface.
        public struct PathReport: @unchecked Sendable {
            public let interface: NWInterface
            public let receivedApplicationByteCount: UInt64
            public let sentApplicationByteCount: UInt64
            public let receivedTransportByteCount: UInt64
            public let sentTransportByteCount: UInt64
            public let receivedIPPacketCount: UInt64
            public let sentIPPacketCount: UInt64
            public let receivedTransportDuplicateByteCount: UInt64
            public let receivedTransportOutOfOrderByteCount: UInt64
            public let retransmittedTransportByteCount: UInt64
            public let transportMinimumRTT: TimeInterval
            public let transportRTTVariance: TimeInterval
            public let transportSmoothedRTT: TimeInterval
            private let radio: nw_interface_radio_type_t

            @available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *)
            public var radioType: NWInterface.RadioType? { NWInterface.RadioType(radio) }

            fileprivate init(_ report: nw_data_transfer_report_t, path: UInt32) {
                interface = NWInterface(nw_data_transfer_report_copy_path_interface(report, path))
                radio = nw_data_transfer_report_get_path_radio_type(report, path)
                receivedApplicationByteCount = nw_data_transfer_report_get_received_application_byte_count(report, path)
                sentApplicationByteCount = nw_data_transfer_report_get_sent_application_byte_count(report, path)
                receivedTransportByteCount = nw_data_transfer_report_get_received_transport_byte_count(report, path)
                sentTransportByteCount = nw_data_transfer_report_get_sent_transport_byte_count(report, path)
                receivedIPPacketCount = nw_data_transfer_report_get_received_ip_packet_count(report, path)
                sentIPPacketCount = nw_data_transfer_report_get_sent_ip_packet_count(report, path)
                receivedTransportDuplicateByteCount = nw_data_transfer_report_get_received_transport_duplicate_byte_count(report, path)
                receivedTransportOutOfOrderByteCount = nw_data_transfer_report_get_received_transport_out_of_order_byte_count(report, path)
                retransmittedTransportByteCount = nw_data_transfer_report_get_sent_transport_retransmitted_byte_count(report, path)
                transportMinimumRTT = Double(nw_data_transfer_report_get_transport_minimum_rtt_milliseconds(report, path)) / 1_000
                transportRTTVariance = Double(nw_data_transfer_report_get_transport_rtt_variance(report, path))
                transportSmoothedRTT = Double(nw_data_transfer_report_get_transport_smoothed_rtt_milliseconds(report, path)) / 1_000
            }
        }

        public let aggregatePathReport: PathReport
        public let pathReports: [PathReport]
        public let duration: TimeInterval

        public var debugDescription: String {
            "DataTransferReport(duration: \(duration), paths: \(pathReports.count), sent: \(aggregatePathReport.sentApplicationByteCount), received: \(aggregatePathReport.receivedApplicationByteCount))"
        }

        fileprivate init(_ report: nw_data_transfer_report_t) {
            duration = Double(nw_data_transfer_report_get_duration_milliseconds(report)) / 1_000
            aggregatePathReport = PathReport(report, path: UInt32.max)
            pathReports = (0..<nw_data_transfer_report_get_path_count(report)).map {
                PathReport(report, path: $0)
            }
        }
    }

    // The C report serializes snapshots on its underlying connection's I/O queue.
    public class PendingDataTransferReport: @unchecked Sendable {
        private let report: nw_data_transfer_report_t

        fileprivate init(_ report: nw_data_transfer_report_t) {
            self.report = report
        }

        @preconcurrency
        public func collect(queue: DispatchQueue, completion: @escaping @Sendable (DataTransferReport) -> Void) {
            nw_data_transfer_report_collect(report, queue) { report in
                completion(DataTransferReport(report))
            }
        }
    }

    public func startDataTransferReport() -> PendingDataTransferReport {
        PendingDataTransferReport(nw_connection_create_new_data_transfer_report(nw))
    }
}
