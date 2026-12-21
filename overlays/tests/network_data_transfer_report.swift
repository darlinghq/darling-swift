// Copyright (C) 2026 Lubos Dolezel
import Dispatch
import Foundation
import Network

typealias Report = NWConnection.DataTransferReport
typealias Pending = NWConnection.PendingDataTransferReport
let work = DispatchQueue(label: "org.darling.probe.network")
let callbacks = DispatchQueue(label: "org.darling.probe.network.report")
let key = DispatchSpecificKey<Int>()
callbacks.setSpecific(key: key, value: 1)

func wait(_ signal: DispatchSemaphore) {
    precondition(signal.wait(timeout: .now() + 10) == .success)
}

func collect(_ pending: Pending) -> Report {
    let signal = DispatchSemaphore(value: 0)
    var result: Report?
    pending.collect(queue: callbacks) { report in
        precondition(DispatchQueue.getSpecific(key: key) == 1)
        result = report
        signal.signal()
    }
    wait(signal)
    return result!
}

func check(_ path: Report.PathReport, bytes: UInt64) {
    precondition(path.sentApplicationByteCount == bytes)
    precondition(path.receivedApplicationByteCount == bytes)
    precondition(path.sentTransportByteCount == bytes)
    precondition(path.receivedTransportByteCount == bytes)
}

let port = NWEndpoint.Port(rawValue: UInt16(CommandLine.arguments[1])!)!
let connection = NWConnection(host: "127.0.0.1", port: port, using: .tcp)
let idle = collect(connection.startDataTransferReport())
precondition(idle.pathReports.isEmpty)
precondition(idle.aggregatePathReport.interface.name == "unknown")
check(idle.aggregatePathReport, bytes: 0)
print("PASS idle report and callback queue")

let first = connection.startDataTransferReport()
let ready = DispatchSemaphore(value: 0)
connection.stateUpdateHandler = { state in
    if case .ready = state { ready.signal() }
    if case .failed(let error) = state { fatalError(String(describing: error)) }
}
connection.start(queue: work)
wait(ready)
let overlapping = connection.startDataTransferReport()

func exchange(_ bytes: [UInt8]) {
    let signal = DispatchSemaphore(value: 0)
    connection.receive(minimumIncompleteLength: bytes.count, maximumLength: bytes.count) { data, _, _, error in
        precondition(error == nil)
        precondition(data == Data(bytes))
        signal.signal()
    }
    connection.send(content: Data(bytes), completion: .contentProcessed { error in
        precondition(error == nil)
    })
    wait(signal)
}

exchange([1, 2, 3])
let one = collect(first)
precondition(one.pathReports.count == 1)
precondition(one.pathReports[0].interface.type == .loopback)
precondition(one.pathReports[0].radioType == nil)
check(one.pathReports[0], bytes: 3)
check(one.aggregatePathReport, bytes: 3)
exchange([4, 5, 6, 7, 8])
let two = collect(overlapping)
precondition(two.pathReports.count == 1)
check(two.pathReports[0], bytes: 8)
check(two.aggregatePathReport, bytes: 8)
print("PASS overlapping reports measure actual loopback traffic")

let repeated = collect(first)
precondition(repeated.duration == one.duration)
check(repeated.aggregatePathReport, bytes: 3)
let late = collect(connection.startDataTransferReport())
precondition(late.pathReports.count == 1)
check(late.aggregatePathReport, bytes: 0)
connection.cancel()
print("PASS immutable repeat snapshot and independent late report")
