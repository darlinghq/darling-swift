// Copyright (C) 2026 Lubos Dolezel
//
// URL.lines, URL.resourceBytes and AsyncSequence.characters, including CR, LF and CRLF line ends.

import Foundation

do {
    let path = NSTemporaryDirectory() + "/async_bytes_test.txt"
    // 5 + LF + 4 + CRLF + 5 + CR + 5 = 23 bytes; CRLF is a single Character, so 22 Characters.
    try "alpha\nbeta\r\ngamma\rdelta".write(toFile: path, atomically: true, encoding: .utf8)
    let url = URL(fileURLWithPath: path)
    var lines: [String] = []
    for try await line in url.lines { lines.append(line) }
    guard lines == ["alpha", "beta", "gamma", "delta"] else { print("FAIL lines \(lines)"); exit(1) }
    var count = 0
    for try await _ in url.resourceBytes { count += 1 }
    guard count == 23 else { print("FAIL bytes \(count)"); exit(1) }
    var chars = ""
    for try await c in url.resourceBytes.characters { chars.append(c) }
    guard chars.count == 22 else { print("FAIL chars \(chars.count)"); exit(1) }

    // A trailing lone CR ends the last line without adding an empty one.
    try "x\r".write(toFile: path, atomically: true, encoding: .utf8)
    var trailing: [String] = []
    for try await line in url.lines { trailing.append(line) }
    guard trailing == ["x"] else { print("FAIL trailing \(trailing)"); exit(1) }
    print("PASS async bytes")
}
