// Guest test: NWConnection establishment and data transfer reports (Darling has no reporting backend).
import Dispatch
import Foundation
import Network

func check(_ ok: Bool, _ what: String) {
	if !ok { print("FAIL connection-reports-b8: \(what)"); exit(1) }
}

let conn = NWConnection(host: "127.0.0.1", port: 9, using: .tcp)
let q = DispatchQueue(label: "reports")

let s1 = DispatchSemaphore(value: 0)
var establishment: NWConnection.EstablishmentReport? = nil
var called = false
conn.requestEstablishmentReport(queue: q) { report in establishment = report; called = true; s1.signal() }
check(s1.wait(timeout: .now() + 5) == .success && called, "establishment completion runs")
check(establishment == nil, "establishment report is nil without a backend")

let pending = conn.startDataTransferReport()
Thread.sleep(forTimeInterval: 0.05)
let s2 = DispatchSemaphore(value: 0)
var transfer: NWConnection.DataTransferReport? = nil
pending.collect(queue: q) { report in transfer = report; s2.signal() }
check(s2.wait(timeout: .now() + 5) == .success, "collect completion runs")
guard let r = transfer else { print("FAIL connection-reports-b8: no report"); exit(1) }
check(r.duration >= 0.04, "duration is the elapsed time")
check(r.pathReports.count == 1, "one path report")
let p = r.aggregatePathReport
if conn.currentPath == nil { check(p.interface.name == "unknown" && p.interface.type == .other && p.interface.index == 0, "placeholder interface") }
check(!p.interface.name.isEmpty, "interface present")
check(p.receivedIPPacketCount == 0 && p.sentIPPacketCount == 0 && p.receivedTransportByteCount == 0
	&& p.sentTransportByteCount == 0 && p.receivedApplicationByteCount == 0 && p.sentApplicationByteCount == 0
	&& p.transportSmoothedRTT == 0 && p.transportMinimumRTT == 0 && p.transportRTTVariance == 0
	&& p.retransmittedTransportByteCount == 0 && p.receivedTransportDuplicateByteCount == 0
	&& p.receivedTransportOutOfOrderByteCount == 0, "counters are zeroed")
print("PASS connection-reports-b8")
