// Copyright (C) 2026 Lubos Dolezel

import System

func testSystem() throws {
    let path = FilePath("/tmp/./swift-system/../fixture.txt")
    let normalized = path.lexicallyNormalized()
    precondition(normalized.isAbsolute)
    precondition(normalized.string == "/tmp/fixture.txt")
    precondition(normalized.lastComponent?.string == "fixture.txt")
    precondition(normalized.extension == "txt")

    let (reader, writer) = try FileDescriptor.pipe()
    defer {
        try! reader.close()
        try! writer.close()
    }

    let payload: [UInt8] = [0x53, 0x79, 0x73]
    let written = try payload.withUnsafeBytes { try writer.write($0) }
    precondition(written == payload.count)
    var received = [UInt8](repeating: 0, count: payload.count)
    let count = try received.withUnsafeMutableBytes { try reader.read(into: $0) }
    precondition(count == payload.count && received == payload)

    do {
        _ = try received.withUnsafeMutableBytes { try FileDescriptor(rawValue: -1).read(into: $0) }
        preconditionFailure("read unexpectedly accepted an invalid descriptor")
    } catch let error as Errno {
        precondition(error == .badFileDescriptor)
    }
}

try testSystem()
