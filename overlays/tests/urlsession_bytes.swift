// URLSession.bytes ends when the download ends, and throws when the connection fails or breaks off. Uses a server of its own on the loopback device.
//   swiftc -swift-version 5 urlsession_bytes.swift
import Foundation

setvbuf(stdout, nil, _IONBF, 0)
DispatchQueue.global().asyncAfter(deadline: .now() + 20) { print("FAIL: a download did not end"); exit(1) }

/// Opens a listening socket on a free port and answers one request.
func serveOnce(_ answer: String) -> UInt16 {
    let server = socket(AF_INET, SOCK_STREAM, 0)
    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_addr.s_addr = inet_addr("127.0.0.1")
    var length = socklen_t(MemoryLayout<sockaddr_in>.size)
    let ready = withUnsafeMutablePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            bind(server, $0, length) == 0 && listen(server, 1) == 0 && getsockname(server, $0, &length) == 0
        }
    }
    guard ready else { print("FAIL: no local server"); exit(1) }
    Thread.detachNewThread {
        let client = accept(server, nil, nil)
        var request = [UInt8](repeating: 0, count: 4096)
        _ = read(client, &request, request.count)
        _ = answer.withCString { write(client, $0, strlen($0)) }
        usleep(300_000) // lets the answer arrive before the end of the connection
        close(client)
        close(server)
    }
    return UInt16(bigEndian: address.sin_port)
}

let port = serveOnce("HTTP/1.1 200 OK\r\nContent-Length: 5\r\nConnection: close\r\n\r\nhello")
let session = URLSession(configuration: .ephemeral)
let (bytes, response) = try await session.bytes(from: URL(string: "http://127.0.0.1:\(port)/")!)
var body: [UInt8] = []
for try await byte in bytes { body.append(byte) }
guard (response as? HTTPURLResponse)?.statusCode == 200, body == Array("hello".utf8) else { print("FAIL: body \(body)"); exit(1) }
print("ok: the bytes end with the download")

do {
    _ = try await session.bytes(from: URL(string: "http://127.0.0.1:1/")!)
    print("FAIL: a closed port answered")
    exit(1)
} catch {
    guard (error as NSError).domain == NSURLErrorDomain else { print("FAIL: \(error)"); exit(1) }
    print("ok: a failed connection throws")
}
let short = serveOnce("HTTP/1.1 200 OK\r\nContent-Length: 9\r\nConnection: close\r\n\r\nhello")
var received = 0
do {
    // macOS can already throw here.
    let (cut, _) = try await session.bytes(from: URL(string: "http://127.0.0.1:\(short)/")!)
    for try await _ in cut { received += 1 }
    print("FAIL: a cut-off download ended normally after \(received) bytes")
    exit(1)
} catch {
    guard (error as NSError).domain == NSURLErrorDomain else { print("FAIL: \(error)"); exit(1) }
    print("ok: a cut-off download throws")
}
print("PASS urlsession bytes")
exit(0)
