// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception
// SPDX-FileCopyrightText: 2026 Lubos Dolezel

import Dispatch
import Foundation

let url = URL(fileURLWithPath: CommandLine.arguments[1])
try Data([1, 2, 3]).write(to: url)
let reader = try FileHandle(forReadingFrom: url)
let zero = try reader.read(upToCount: 0)
precondition(zero == nil)
let first = try reader.read(upToCount: 2)
precondition(first == Data([1, 2]))
let offset = try reader.offset()
precondition(offset == 2)
let rest = try reader.readToEnd()
precondition(rest == Data([3]))
let eofRead = try reader.read(upToCount: 1)
let eofTail = try reader.readToEnd()
precondition(eofRead == nil && eofTail == nil)
reader.closeFile()

for read in [{ try reader.read(upToCount: 0) }, { try reader.readToEnd() }] {
    do {
        _ = try read()
        fatalError("A closed file accepted a read")
    } catch {
        let cocoa = error as NSError
        precondition(cocoa.domain == NSCocoaErrorDomain && [256, 257, 260].contains(cocoa.code))
    }
}

do {
    _ = try reader.offset()
    fatalError("A closed file returned an offset")
} catch {
    let cocoa = error as NSError
    precondition(cocoa.domain == NSCocoaErrorDomain && [256, 257, 260].contains(cocoa.code))
}

let pipe = Pipe()
let expected = Data((0..<20_000).map { UInt8(truncatingIfNeeded: $0) })
DispatchQueue.global().async {
    let writer = pipe.fileHandleForWriting
    writer.write(expected)
    writer.closeFile()
}
let piped = try pipe.fileHandleForReading.readToEnd()
precondition(piped == expected)
print("FileHandle reading and offsets passed")
