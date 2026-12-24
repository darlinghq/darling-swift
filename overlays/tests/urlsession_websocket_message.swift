// Copyright (C) 2026 Lubos Dolezel
// URLSessionWebSocketTask.Message, send(_:completionHandler:) and receive(completionHandler:) of the
// Foundation overlay, against a local server that accepts one connection, completes the WebSocket handshake
// (RFC 6455) and echoes one text frame and one binary frame back unmasked.
import Foundation
import Darwin

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// Message is a plain enum with the data and string cases.
switch NSURLSessionWebSocketTask.Message.string("a") {
case .string(let s): check(s == "a", "string case")
case .data: check(false, "string case")
@unknown default: check(false, "string case")
}

// A listening socket on a free loopback port.
let listener = socket(AF_INET, SOCK_STREAM, 0)
var addr = sockaddr_in()
addr.sin_family = sa_family_t(AF_INET)
addr.sin_addr.s_addr = inet_addr("127.0.0.1")
addr.sin_port = 0
var len = socklen_t(MemoryLayout<sockaddr_in>.size)
_ = withUnsafePointer(to: &addr) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(listener, $0, len) } }
listen(listener, 1)
_ = withUnsafeMutablePointer(to: &addr) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(listener, $0, &len) } }
let port = Int(UInt16(bigEndian: addr.sin_port))

func readAll(_ fd: Int32, _ count: Int) -> [UInt8] {
    var out = [UInt8](); var buf = [UInt8](repeating: 0, count: count)
    while out.count < count {
        let n = read(fd, &buf, count - out.count)
        if n <= 0 { break }
        out += buf[0..<n]
    }
    return out
}

// Server: handshake, then echo two client frames (masked, short) as unmasked frames.
Thread.detachNewThread {
    let fd = accept(listener, nil, nil)
    var request = [UInt8]()
    var byte: UInt8 = 0
    while read(fd, &byte, 1) == 1 {
        request.append(byte)
        if request.suffix(4) == [13, 10, 13, 10] { break }
    }
    let text = String(decoding: request, as: UTF8.self)
    var key = ""
    for line in text.components(separatedBy: "\r\n") where line.lowercased().hasPrefix("sec-websocket-key:") {
        key = line.dropFirst("sec-websocket-key:".count).trimmingCharacters(in: .whitespaces)
    }
    // Sec-WebSocket-Accept = base64(SHA-1(key + GUID)), RFC 6455 section 4.2.2; SHA-1 below is FIPS 180-4.
    let accept = Data(sha1(Array((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString()
    let response = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(accept)\r\n\r\n"
    _ = response.withCString { write(fd, $0, strlen($0)) }
    for _ in 0..<2 {
        let head = readAll(fd, 2)
        if head.count < 2 { break }
        let opcode = head[0] & 0x0f, length = Int(head[1] & 0x7f)
        let mask = readAll(fd, 4)
        let payload = readAll(fd, length).enumerated().map { $0.element ^ mask[$0.offset % 4] }
        _ = ([0x80 | opcode, UInt8(length)] + payload).withUnsafeBufferPointer { write(fd, $0.baseAddress, $0.count) }
    }
    sleep(2)
    close(fd)
}

func sha1(_ message: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]
    var m = message + [0x80]
    while m.count % 64 != 56 { m.append(0) }
    let bits = UInt64(message.count) * 8
    for i in (0..<8).reversed() { m.append(UInt8((bits >> (UInt64(i) * 8)) & 0xff)) }
    func rotl(_ x: UInt32, _ n: UInt32) -> UInt32 { return (x << n) | (x >> (32 - n)) }
    for chunk in stride(from: 0, to: m.count, by: 64) {
        var w = [UInt32](repeating: 0, count: 80)
        for i in 0..<16 {
            w[i] = (0..<4).reduce(0) { ($0 << 8) | UInt32(m[chunk + i * 4 + $1]) }
        }
        for i in 16..<80 { w[i] = rotl(w[i-3] ^ w[i-8] ^ w[i-14] ^ w[i-16], 1) }
        var (a, b, c, d, e) = (h[0], h[1], h[2], h[3], h[4])
        for i in 0..<80 {
            let (f, k): (UInt32, UInt32) = i < 20 ? ((b & c) | (~b & d), 0x5A827999)
                : i < 40 ? (b ^ c ^ d, 0x6ED9EBA1)
                : i < 60 ? ((b & c) | (b & d) | (c & d), 0x8F1BBCDC) : (b ^ c ^ d, 0xCA62C1D6)
            let t = rotl(a, 5) &+ f &+ e &+ k &+ w[i]
            (e, d, c, b, a) = (d, c, rotl(b, 30), a, t)
        }
        h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d; h[4] = h[4] &+ e
    }
    return h.flatMap { v in (0..<4).map { UInt8((v >> (24 - UInt32($0) * 8)) & 0xff) } }
}
// FIPS 180-4 example: SHA-1("abc").
check(sha1(Array("abc".utf8)).map { String(format: "%02x", $0) }.joined() == "a9993e364706816aba3e25717850c26c9cd0d89d", "test helper SHA-1")

let session = URLSession(configuration: NSURLSessionConfiguration.ephemeral())
let task: NSURLSessionWebSocketTask = session.webSocketTask(with: URL(string: "ws://127.0.0.1:\(port)/")!)
task.resume()

let done = DispatchSemaphore(value: 0)
var sendErrors: [Error?] = []
var received: [NSURLSessionWebSocketTask.Message] = []
task.send(NSURLSessionWebSocketTask.Message.string("hello")) { error in sendErrors.append(error); done.signal() }
task.send(NSURLSessionWebSocketTask.Message.data(Data([1, 2, 3]))) { error in sendErrors.append(error); done.signal() }
func receiveOne() {
    task.receive { result in
        if case .success(let message) = result { received.append(message) }
        else { print("receive failed: \(result)") }
        done.signal()
    }
}
receiveOne()
for _ in 0..<3 { _ = done.wait(timeout: .now() + 10) }
receiveOne()
_ = done.wait(timeout: .now() + 10)

check(sendErrors.count == 2 && sendErrors.allSatisfy { $0 == nil }, "both sends complete without an error (\(sendErrors))")
if received.count == 2, case .string(let s) = received[0], case .data(let d) = received[1] {
    check(s == "hello", "the text frame comes back as .string (\(s))")
    check(d == Data([1, 2, 3]), "the binary frame comes back as .data (\(Array(d)))")
} else {
    check(false, "two messages received, a string then data (\(received))")
}

// After the server closes, receive reports a failure.
var later: Result<NSURLSessionWebSocketTask.Message, Error>?
task.receive { later = $0; done.signal() }
_ = done.wait(timeout: .now() + 10)
if case .failure? = later { check(true, "receive after the close fails") } else { check(false, "receive after the close fails (\(String(describing: later)))") }
task.cancel()

if failures == 0 {
    print("ALL PASSED")
} else {
    print("\(failures) FAILED")
    exit(1)
}
