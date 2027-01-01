// URLSession.bytes and URL.resourceBytes: how a download ends, fails and is cancelled, and what two iterators get.
// The expected results were measured with this program's cases on macOS 26. Uses a server of its own on the loopback device.
//   swiftc -swift-version 5 urlsession_bytes.swift
import Foundation

setvbuf(stdout, nil, _IONBF, 0)
let inChild = CommandLine.arguments.count > 1
DispatchQueue.global().asyncAfter(deadline: .now() + (inChild ? 30 : 240)) { print("FAIL: the test did not end"); exit(2) }

/// Answers every request. A path under /whole/ gets "hello" and the end; one under /cut/ promises more than "hello" and
/// ends; any other promises more, sends "hello" and waits for the client to close.
final class Server: @unchecked Sendable {
    let port: UInt16
    private let lock = NSLock()
    private var ends: [String: DispatchSemaphore] = [:]

    init() {
        signal(SIGPIPE, SIG_IGN)
        let server = socket(AF_INET, SOCK_STREAM, 0)
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let ready = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(server, $0, length) == 0 && listen(server, 16) == 0 && getsockname(server, $0, &length) == 0
            }
        }
        guard ready else { print("FAIL: no local server"); exit(1) }
        port = UInt16(bigEndian: address.sin_port)
        Thread.detachNewThread { [unowned self] in
            while true {
                let client = accept(server, nil, nil)
                if client < 0 {
                    if errno == EINTR { continue }
                    return
                }
                Thread.detachNewThread { self.answer(client) }
            }
        }
    }

    private func answer(_ client: Int32) {
        var request = [UInt8](repeating: 0, count: 4096)
        let count = read(client, &request, request.count)
        let words = String(decoding: request[0..<max(count, 0)], as: UTF8.self).split(separator: " ")
        guard words.count > 1 else { close(client); return }
        let path = String(words[1])
        if path.hasPrefix("/slowhead/") {
            accepted(path).signal()
            while read(client, &request, request.count) > 0 {}
            closed(path).signal()
            close(client)
            return
        }
        // Without a Content-Type macOS holds the response back to guess one.
        let answer = "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nContent-Length: \(path.hasPrefix("/whole/") ? 5 : 100)\r\nConnection: close\r\n\r\nhello"
        _ = answer.withCString { write(client, $0, strlen($0)) }
        if path.hasPrefix("/whole/") || path.hasPrefix("/cut/") {
            usleep(300_000) // lets the answer arrive before the end of the connection
        } else {
            while read(client, &request, request.count) > 0 {}
            closed(path).signal()
        }
        close(client)
    }

    private var arrivals: [String: DispatchSemaphore] = [:]

    private func accepted(_ path: String) -> DispatchSemaphore {
        lock.lock()
        defer { lock.unlock() }
        let arrived = arrivals[path] ?? DispatchSemaphore(value: 0)
        arrivals[path] = arrived
        return arrived
    }

    private func closed(_ path: String) -> DispatchSemaphore {
        lock.lock()
        defer { lock.unlock() }
        let end = ends[path] ?? DispatchSemaphore(value: 0)
        ends[path] = end
        return end
    }

    func clientArrived(_ path: String) -> Bool { accepted(path).wait(timeout: .now() + 10) == .success }
    func clientClosed(_ path: String) -> Bool { closed(path).wait(timeout: .now() + 15) == .success }
    func url(_ path: String) -> URL { URL(string: "http://127.0.0.1:\(port)\(path)")! }
}

let server = Server()
let session = URLSession(configuration: .ephemeral)
var failures = 0
func check(_ passed: Bool, _ name: String) {
    print("\(passed ? "ok" : "FAIL"): \(name)")
    if !passed { failures += 1 }
}

/// What a reader saw, and the events it reports to the test.
final class Reader: @unchecked Sendable {
    let ready = DispatchSemaphore(value: 0)
    private let done = DispatchSemaphore(value: 0)
    var count = 0
    var error: Error?

    func finish() { done.signal() }
    func ended() -> Bool { done.wait(timeout: .now() + 10) == .success }
    var urlCancelled: Bool {
        (error as NSError?).map { $0.domain == NSURLErrorDomain && $0.code == NSURLErrorCancelled } ?? false
    }
}

/// Reads `first` bytes, reports ready, waits to be cancelled if asked to, and reads on to the end.
func reading<S: AsyncSequence>(_ bytes: S, first: Int, afterCancel: Bool) -> (Reader, Task<Void, Never>) where S.Element == UInt8 {
    let reader = Reader()
    let task = Task.detached {
        do {
            var iterator = bytes.makeAsyncIterator()
            for _ in 0..<first { _ = try await iterator.next() }
            reader.ready.signal()
            if afterCancel { while !Task.isCancelled { await Task.yield() } }
            while try await iterator.next() != nil { reader.count += 1 }
        } catch { reader.error = error }
        reader.finish()
    }
    return (reader, task)
}
func signalled(_ semaphore: DispatchSemaphore) -> Bool { semaphore.wait(timeout: .now() + 10) == .success }

// Two iterators waiting at once trap on macOS. Run in a process of its own.
if inChild {
    let (bytes, _) = try await session.bytes(from: server.url("/two"))
    let readers = [reading(bytes, first: 0, afterCancel: false), reading(bytes, first: 0, afterCancel: false)]
    for (reader, _) in readers { _ = reader.ended() }
    exit(0)
}

do {
    let (bytes, response) = try await session.bytes(from: server.url("/whole/body"))
    var body: [UInt8] = []
    for try await byte in bytes { body.append(byte) }
    check((response as? HTTPURLResponse)?.statusCode == 200 && body == Array("hello".utf8), "the bytes end with the download")
}
do {
    _ = try await session.bytes(from: URL(string: "http://127.0.0.1:1/")!)
    check(false, "a failed connection throws")
} catch {
    check((error as NSError).domain == NSURLErrorDomain, "a failed connection throws")
}
do {
    // macOS can already throw here.
    let (cut, _) = try await session.bytes(from: server.url("/cut/short"))
    for try await _ in cut {}
    check(false, "a cut-off download throws")
} catch {
    check((error as NSError).domain == NSURLErrorDomain, "a cut-off download throws")
}
do {
    let (bytes, _) = try await session.bytes(from: server.url("/waiting"))
    let (reader, task) = reading(bytes, first: 5, afterCancel: false)
    check(signalled(reader.ready), "reader ready for /waiting")
    sleep(1) // nothing tells that the reader is suspended; it only has to make its next call
    task.cancel()
    check(reader.ended() && reader.urlCancelled, "cancelling a task that waits for a byte ends the wait with URLError.cancelled")
    check(server.clientClosed("/waiting"), "and cancels the download")
}
for (path, first, left) in [("/cancelled", 5, 0), ("/buffered", 1, 4)] {
    let (bytes, _) = try await session.bytes(from: server.url(path))
    let (reader, task) = reading(bytes, first: first, afterCancel: true)
    check(signalled(reader.ready), "reader ready for \(path)")
    task.cancel()
    check(reader.ended() && reader.error is CancellationError && reader.count == left,
          "a task cancelled before it needs bytes gets the \(left) it has, then CancellationError")
    check(bytes.task.state == .running, "and the download goes on")
}
do {
    let reader = Reader()
    let task = Task.detached {
        do { _ = try await session.bytes(from: server.url("/slowhead/cancel")) } catch { reader.error = error }
        reader.finish()
    }
    check(server.clientArrived("/slowhead/cancel"), "slowhead request arrived")
    task.cancel()
    check(reader.ended() && reader.urlCancelled, "cancelling bytes(from:) while waiting for headers throws URLError.cancelled")
    check(server.clientClosed("/slowhead/cancel"), "and cancels the header wait request")
}
do {
    let reader = Reader()
    let ready = DispatchSemaphore(value: 0)
    let task = Task.detached {
        ready.signal()
        while !Task.isCancelled { await Task.yield() }
        do { _ = try await session.bytes(from: server.url("/slowhead/precancel")) } catch { reader.error = error }
        reader.finish()
    }
    check(signalled(ready), "precancel task started")
    task.cancel()
    check(reader.ended() && reader.urlCancelled, "a pre-cancelled bytes(from:) throws URLError.cancelled")
}
do {
    let reader = Reader()
    let ready = DispatchSemaphore(value: 0)
    let task = Task.detached {
        ready.signal()
        while !Task.isCancelled { await Task.yield() }
        do {
            for try await _ in URL(fileURLWithPath: "/nonexistent/darling-precancel-check").resourceBytes {}
        } catch { reader.error = error }
        reader.finish()
    }
    check(signalled(ready), "resourceBytes precancel task started")
    task.cancel()
    check(reader.ended() && reader.error is CancellationError, "a pre-cancelled resourceBytes throws CancellationError before opening")
}

/// Leaves a loop over the bytes after the first one.
func leave<S: AsyncSequence>(_ bytes: S) async throws where S.Element == UInt8 {
    for try await _ in bytes { break }
}
do {
    var pair: (URLSession.AsyncBytes, URLResponse)? = try await session.bytes(from: server.url("/break"))
    let task = pair!.0.task
    try await leave(pair!.0)
    check(task.state == .running, "leaving a loop keeps the download while the bytes exist")
    pair = nil
    check(server.clientClosed("/break"), "releasing the bytes after the loop cancels the download")
}
do {
    var pair: (URLSession.AsyncBytes, URLResponse)? = try await session.bytes(from: server.url("/unread"))
    check(pair != nil, "a response arrives before the end")
    pair = nil
    check(server.clientClosed("/unread"), "releasing bytes that were never read cancels the download")
}
do {
    var pair: (URLSession.AsyncBytes, URLResponse)? = try await session.bytes(from: server.url("/iterator"))
    let task = pair!.0.task
    var iterator: URLSession.AsyncBytes.Iterator? = pair!.0.makeAsyncIterator()
    _ = try await iterator!.next()
    pair = nil
    let second = try await iterator!.next()
    check(second == UInt8(ascii: "e") && task.state == .running, "an iterator alone keeps the download")
    iterator = nil
    check(server.clientClosed("/iterator"), "releasing the last iterator cancels the download")
}
do {
    try await leave(server.url("/resource/break").resourceBytes)
    check(server.clientClosed("/resource/break"), "leaving a loop over resourceBytes cancels the download")
}
do {
    let (reader, task) = reading(server.url("/resource/waiting").resourceBytes, first: 5, afterCancel: false)
    check(signalled(reader.ready), "reader ready for /resource/waiting")
    sleep(1)
    task.cancel()
    check(reader.ended() && reader.urlCancelled, "cancelling a wait on resourceBytes ends it with URLError.cancelled")
    check(server.clientClosed("/resource/waiting"), "and cancels the download")
}
do {
    let (bytes, _) = try await session.bytes(from: server.url("/whole/two"))
    var one = bytes.makeAsyncIterator(), two = bytes.makeAsyncIterator()
    let a = try await one.next(), b = try await two.next(), c = try await one.next()
    check(a == UInt8(ascii: "h") && b == nil && c == UInt8(ascii: "e"),
          "a second iterator does not get the bytes the first one has taken")
}
do {
    let child = Process()
    child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    child.arguments = ["two"]
    try child.run()
    child.waitUntilExit()
    check(child.terminationReason == .uncaughtSignal, "two iterators that wait at once trap")
}
print(failures == 0 ? "PASS urlsession bytes" : "FAIL: \(failures) checks")
exit(failures == 0 ? 0 : 1)
