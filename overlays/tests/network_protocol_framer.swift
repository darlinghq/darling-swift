// Copyright (C) 2026 Darling contributors
//
// NWProtocolFramer in connections to a socket on 127.0.0.1 that the test creates itself.
import Darwin
import Dispatch
import Foundation
import Network

setvbuf(stdout, nil, _IOLBF, 0)
var failed = false
func check(_ condition: Bool, _ text: String) {
    print(condition ? "ok: \(text)" : "FAIL: \(text)")
    if !condition { failed = true }
}
func wait(_ condition: () -> Bool) -> Bool {
    for _ in 0..<500 {
        if condition() { return true }
        usleep(10000)
    }
    return false
}

// What the framers did, in order.
final class Log {
    private let lock = NSLock()
    private var list: [String] = []
    func add(_ event: String) { lock.lock(); list.append(event); lock.unlock() }
    func take() -> [String] { lock.lock(); defer { list = []; lock.unlock() }; return list }
    var events: [String] { lock.lock(); defer { lock.unlock() }; return list }
}
let log = Log()

// One byte of length before the content.
class LengthFramer: NWProtocolFramerImplementation {
    class var label: String { "Length" }
    static let definition = NWProtocolFramer.Definition(implementation: LengthFramer.self)
    let framer: NWProtocolFramer.Instance
    required init(framer: NWProtocolFramer.Instance) { self.framer = framer }

    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult {
        log.add("start \(framer === self.framer) \(framer.options["greeting"] as? String ?? "none")")
        if case .hostPort(let host, _)? = framer.remote, case .hostPort? = framer.local, framer.parameters != nil {
            log.add("connected to \(host)")
        }
        return .ready
    }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        while true {
            var length = 0
            let parsed = framer.parseInput(minimumIncompleteLength: 1, maximumLength: 1) { buffer, _ in
                guard let buffer = buffer, buffer.count > 0 else { return 0 }
                length = Int(buffer[0])
                return 1
            }
            if !parsed { return 1 }
            let message = NWProtocolFramer.Message(definition: LengthFramer.definition)
            message["length"] = length
            if !framer.deliverInputNoCopy(length: length, message: message, isComplete: true) { return 0 }
        }
    }
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {
        log.add("output \(messageLength) \(isComplete) \(message["note"] as? String ?? "none")")
        framer.writeOutput(data: Data([UInt8(messageLength)]))
        do {
            try framer.writeOutputNoCopy(length: messageLength)
        } catch {
            log.add("error \(error)")
        }
        do {
            try framer.writeOutputNoCopy(length: 1)
        } catch {
            log.add(error as? NWError == .posix(.EINVAL) ? "nothing left" : "error \(error)")
        }
    }
    func wakeup(framer: NWProtocolFramer.Instance) {}
    func stop(framer: NWProtocolFramer.Instance) -> Bool { log.add("stop"); return true }
    func cleanup(framer: NWProtocolFramer.Instance) { log.add("cleanup") }
    deinit { log.add("deinit") }
}

// A handshake of its own, after which LengthFramer takes over. "OK" ends it, "NO" is a failure.
final class HandshakeFramer: NWProtocolFramerImplementation {
    static let label = "Handshake"
    static let definition = NWProtocolFramer.Definition(implementation: HandshakeFramer.self)
    init(framer: NWProtocolFramer.Instance) {}

    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult {
        framer.scheduleWakeup(wakeupTime: .milliseconds(50))
        return .willMarkReady
    }
    func wakeup(framer: NWProtocolFramer.Instance) {
        log.add("wakeup")
        framer.writeOutput(data: [UInt8]("HELO".utf8))
        framer.async {
            framer.scheduleWakeup(wakeupTime: .milliseconds(100))
            framer.scheduleWakeup(wakeupTime: .forever)
        }
    }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        var answer = ""
        _ = framer.parseInput(minimumIncompleteLength: 2, maximumLength: 2) { buffer, _ in
            guard let buffer = buffer else { return 0 }
            answer = String(decoding: buffer, as: UTF8.self)
            return 2
        }
        if answer == "NO" { framer.markFailed(error: .posix(.ECONNREFUSED)) }
        if answer == "OK" {
            do {
                try framer.prependApplicationProtocol(options: NWProtocolFramer.Options(definition: LengthFramer.definition))
            } catch {
                log.add("error \(error)")
            }
            framer.passThroughInput()
            framer.passThroughOutput()
            framer.markReady()
            do {
                try framer.prependApplicationProtocol(options: NWProtocolFramer.Options(definition: LengthFramer.definition))
            } catch {
                log.add(error as? NWError == .posix(.EINVAL) ? "too late" : "error \(error)")
            }
        }
        return 2
    }
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {}
    func stop(framer: NWProtocolFramer.Instance) -> Bool { true }
    func cleanup(framer: NWProtocolFramer.Instance) {}
}

// Turns the content around, and finishes a while after the connection is cancelled.
final class ReverseFramer: NWProtocolFramerImplementation {
    static let label = "Reverse"
    static let definition = NWProtocolFramer.Definition(implementation: ReverseFramer.self)
    init(framer: NWProtocolFramer.Instance) {}

    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult {
        framer.writeOutput(data: Data())
        return .ready
    }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        var content = Data()
        _ = framer.parseInput(minimumIncompleteLength: 3, maximumLength: 3) { buffer, _ in
            content = Data((buffer.map { Array($0) } ?? []).reversed())
            return content.count
        }
        if !content.isEmpty {
            let message = NWProtocolFramer.Message(instance: framer)
            message["reversed"] = true
            framer.deliverInput(data: content, message: message, isComplete: true)
        }
        return 3
    }
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {
        _ = framer.parseOutput(minimumIncompleteLength: messageLength, maximumLength: messageLength) { buffer, _ in
            log.add("parse \(buffer?.count ?? 0)")
            framer.writeOutput(data: Data((buffer.map { Array($0) } ?? []).reversed()))
            return messageLength
        }
    }
    func wakeup(framer: NWProtocolFramer.Instance) {
        framer.writeOutput(data: Data("END".utf8))
        framer.markFailed(error: nil)
    }
    func stop(framer: NWProtocolFramer.Instance) -> Bool {
        framer.scheduleWakeup(wakeupTime: .milliseconds(100))
        return false
    }
    func cleanup(framer: NWProtocolFramer.Instance) { log.add("cleanup") }
}

final class Peer {
    let connection: NWConnection
    let socket: Int32
    let queue = DispatchQueue(label: "network_protocol_framer")
    private(set) var state = NWConnection.State.setup

    // Connects through the framer. The options are the topmost protocol.
    init(_ options: NWProtocolFramer.Options) {
        let listener = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                _ = bind(listener, $0, length)
                _ = getsockname(listener, $0, &length)
            }
        }
        listen(listener, 1)
        let parameters = NWParameters.tcp
        parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
        connection = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: UInt16(bigEndian: address.sin_port))!,
                                  using: parameters)
        connection.start(queue: queue)
        socket = accept(listener, nil, nil)
        close(listener)
        var timeout = timeval(tv_sec: 5, tv_usec: 0)
        setsockopt(socket, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        connection.stateUpdateHandler = { self.state = $0 }
    }
    func write(_ text: String) { _ = Darwin.write(socket, text, text.utf8.count) }
    func read(_ count: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: count), got = 0
        while got < count {
            let n = bytes.withUnsafeMutableBytes { Darwin.read(socket, $0.baseAddress! + got, count - got) }
            if n <= 0 { break }
            got += n
        }
        return String(decoding: bytes[..<got], as: UTF8.self)
    }
    func send(_ text: String, _ message: NWProtocolFramer.Message? = nil) {
        let context = message.map { NWConnection.ContentContext(identifier: "test", metadata: [$0]) } ?? .defaultMessage
        connection.send(content: Data(text.utf8), contentContext: context, completion: .contentProcessed { _ in })
    }
    typealias Received = (text: String?, message: NWProtocolFramer.Message?, metadata: Int, complete: Bool, error: NWError?)
    func receive(_ definition: NWProtocolFramer.Definition = LengthFramer.definition) -> () -> Received? {
        var result: Received?
        connection.receiveMessage { data, context, complete, error in
            let message = context?.protocolMetadata(definition: definition) as? NWProtocolFramer.Message
            result = (data.map { String(decoding: $0, as: UTF8.self) }, message,
                      context?.protocolMetadata.filter { $0 is NWProtocolFramer.Message }.count ?? 0, complete, error)
        }
        return { _ = wait { self.queue.sync { result != nil } }; return result }
    }
    func become(_ state: NWConnection.State) -> Bool { wait { queue.sync { self.state == state } } }
}

print("== options and messages")
let options = NWProtocolFramer.Options(definition: LengthFramer.definition)
check(options["greeting"] == nil, "no value at first")
options["greeting"] = "hello"
check(options["greeting"] as? String == "hello", "a value of the options")
check(LengthFramer.definition.name == "Length", "the label names the definition")
check(LengthFramer.definition == LengthFramer.definition
      && LengthFramer.definition != NWProtocolFramer.Definition(implementation: LengthFramer.self), "each definition is its own")
let note = NWProtocolFramer.Message(definition: LengthFramer.definition)
note["note"] = "first"
note["note"] = "second"
check(note["note"] as? String == "second", "a value of a message")
note["other"] = 1
note["other"] = nil
check(note["other"] == nil, "a value can be removed")
let stack = NWParameters.tcp.defaultProtocolStack
stack.applicationProtocols = [options]
check(stack.applicationProtocols.count == 1
      && (stack.applicationProtocols[0] as? NWProtocolFramer.Options)?["greeting"] as? String == "hello", "the stack has the options")

print("== a length before each message")
var peer = Peer(options)
check(peer.become(.ready), "ready")
check(log.take() == ["start true hello", "connected to 127.0.0.1"], "the implementation starts with its instance and options")
var first = peer.receive()
peer.write("\u{05}he")
usleep(100000)
peer.write("llo\u{02}")
var result = first()
check(result?.text == "hello" && result?.complete == true && result?.error == nil, "input in pieces makes one message")
check(result?.message?["length"] as? Int == 5 && result?.metadata == 1, "with the message of the framer")
peer.write("yo")
check(peer.receive()()?.text == "yo", "the next message")
peer.send("one", note)
peer.send("two")
check(peer.read(8) == "\u{03}one\u{03}two", "output with headers")
check(log.take() == ["output 3 true second", "nothing left", "output 3 true none", "nothing left"],
      "the message reaches handleOutput, and writing beyond the content throws")
peer.connection.cancel()
check(wait { log.events.count == 3 } && log.take() == ["stop", "cleanup", "deinit"], "stop, cleanup, and the implementation is gone")
close(peer.socket)

print("== a handshake")
let handshake = NWProtocolFramer.Options(definition: HandshakeFramer.definition)
peer = Peer(handshake)
peer.send("early")
check(peer.read(4) == "HELO", "output of a wakeup")
usleep(250000)
check(log.take() == ["wakeup"], "forever cancels the wakeup")
check(peer.become(.preparing) || peer.state == .setup, "not ready before the framer is")
peer.write("O")
usleep(50000)
peer.write("K")
check(peer.become(.ready), "ready when the framer is")
check(peer.read(6) == "\u{05}early", "output goes through the added protocol")
first = peer.receive()
peer.write("\u{02}hi")
result = first()
check(result?.text == "hi" && result?.message?["length"] as? Int == 2, "input goes through the added protocol")
// The added protocol may start in markReady() or after it.
check(log.take().sorted() == ["connected to 127.0.0.1", "nothing left", "output 5 true none", "start true none", "too late"],
      "a protocol is added only until the framer is ready")
peer.connection.cancel()
check(peer.become(.cancelled), "cancelled")
close(peer.socket)

print("== a failure")
peer = Peer(handshake)
first = peer.receive()
check(peer.read(4) == "HELO", "connected")
peer.write("NO")
check(peer.become(.waiting(.posix(.ECONNREFUSED))), "a connection that is not ready waits with the error of the framer")
result = first()
check(result?.text == nil && result?.error == .posix(.ECONNREFUSED), "and so does a receive")
peer.connection.cancel()
close(peer.socket)

print("== other content, and an end of its own")
peer = Peer(NWProtocolFramer.Options(definition: ReverseFramer.definition))
check(peer.become(.ready), "ready")
_ = log.take()
peer.send("abc")
check(peer.read(3) == "cba" && log.take() == ["parse 3"], "output that the framer has changed")
first = peer.receive(ReverseFramer.definition)
peer.write("xyz")
result = first()
check(result?.text == "zyx" && result?.message?["reversed"] as? Bool == true, "input that the framer has changed")
peer.connection.cancel()
check(peer.become(.cancelled) && log.take() == [], "cancelled before the framer has finished")
check(peer.read(4) == "END", "then it finishes and the connection closes")
check(wait { !log.events.isEmpty } && log.take() == ["cleanup"], "and cleans up")
close(peer.socket)

print(failed ? "FAILED" : "PASSED")
exit(failed ? 1 : 0)
