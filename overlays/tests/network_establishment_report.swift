// Copyright (C) 2026 Lubos Dolezel
import Dispatch
import Foundation
import Network

let connectionQueue = DispatchQueue(label: "org.darling.probe.network.connection")
let reportQueue = DispatchQueue(label: "org.darling.probe.network.report")
let queueKey = DispatchSpecificKey<Int>()
reportQueue.setSpecific(key: queueKey, value: 1)

func wait(_ semaphore: DispatchSemaphore, _ label: String) {
    precondition(semaphore.wait(timeout: .now() + .seconds(5)) == .success, label)
}

let idle = NWConnection(host: "127.0.0.1", port: 9, using: .tcp)
let idleReport = DispatchSemaphore(value: 0)
idle.requestEstablishmentReport(queue: reportQueue) { report in
    precondition(DispatchQueue.getSpecific(key: queueKey) == 1 && report == nil)
    idleReport.signal()
}
wait(idleReport, "Unstarted request did not complete")
idle.cancel()
print("PASS an unstarted connection reports nil on the requested queue")

guard
    CommandLine.arguments.count == 2,
    let number = UInt16(CommandLine.arguments[1]), number != 0,
    let port = NWEndpoint.Port(rawValue: number)
else { fatalError("Supply the port of an owned loopback TCP listener") }

func verify(_ host: NWEndpoint.Host, resolvesName: Bool) {
    let connection = NWConnection(host: host, port: port, using: .tcp)
    let readyReport = DispatchSemaphore(value: 0)
    let cancelReport = DispatchSemaphore(value: 0)
    connection.stateUpdateHandler = { state in
        switch state {
        case .ready:
            connection.requestEstablishmentReport(queue: reportQueue) { report in
                precondition(DispatchQueue.getSpecific(key: queueKey) == 1)
                guard let report else { fatalError("Ready connection has no report") }
                precondition(report.duration >= 0 && report.attemptStartedAfterInterval >= 0)
                precondition(report.previousAttemptCount == 0)
                precondition(!report.proxyConfigured && !report.usedProxy && report.proxyEndpoint == nil)
                precondition(report.handshakes.count == 1)
                let handshake = report.handshakes[0]
                precondition(handshake.definition == NWProtocolTCP.definition)
                precondition(handshake.handshakeDuration >= 0 && handshake.handshakeRTT >= 0)
                if resolvesName {
                    precondition(report.resolutions.count == 1 && report.resolutions[0].endpointCount > 0)
                } else {
                    precondition(report.resolutions.isEmpty)
                }
                readyReport.signal()
            }
        case .cancelled:
            connection.requestEstablishmentReport(queue: reportQueue) { report in
                precondition(report?.handshakes.count == 1)
                cancelReport.signal()
            }
        default:
            break
        }
    }
    connection.start(queue: connectionQueue)
    wait(readyReport, "Ready report did not arrive")
    connection.cancel()
    wait(cancelReport, "Cancelled connection lost its successful report")
    print("PASS \(host) reports actual TCP establishment and retains the report after cancellation")
}

verify("127.0.0.1", resolvesName: false)
verify("localhost", resolvesName: true)
