import Foundation

@main struct Main {
    static func main() async throws {
        let path = NSTemporaryDirectory() + "/async_bytes_test.txt"
        try "alpha\nbeta\r\ngamma".write(toFile: path, atomically: true, encoding: .utf8)
        let url = URL(fileURLWithPath: path)
        var lines: [String] = []
        for try await line in url.lines { lines.append(line) }
        guard lines == ["alpha", "beta", "gamma"] else { print("FAIL lines \(lines)"); exit(1) }
        var count = 0
        for try await _ in url.resourceBytes { count += 1 }
        guard count == 17 else { print("FAIL bytes \(count)"); exit(1) }
        var chars = ""
        for try await c in url.resourceBytes.characters { chars.append(c) }
        guard chars.count == 17 else { print("FAIL chars"); exit(1) }
        print("PASS async bytes")
    }
}
