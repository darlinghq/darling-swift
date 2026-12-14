// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import Mercury

let pipe = Pipe()
let input = try XPCFileDescriptor(duplicating: pipe.fileHandleForReading)
let duplicate = try input.duplicate()
defer { close(duplicate) }
precondition(fcntl(duplicate, F_GETFD) & FD_CLOEXEC == 0)
input.isBlocking = false
precondition(fcntl(duplicate, F_GETFL) & O_NONBLOCK != 0)
try input.setSignalling(false)
precondition(fcntl(duplicate, F_GETNOSIGPIPE) == 1)
try input.setSignalling(true)
precondition(fcntl(duplicate, F_GETNOSIGPIPE) == 0)

let encoder = XPCObjectEncoder()
let decoder = XPCObjectDecoder()
let transferred = try decoder.decode(XPCFileDescriptor.self, from: encoder.encode(input))
var bytes = [UInt8](repeating: 0, count: 16)
let empty = try bytes.withUnsafeMutableBytes { try transferred.read(into: $0, polling: true) }
precondition(empty == 0)
try pipe.fileHandleForWriting.write(contentsOf: Data("abc".utf8))
try pipe.fileHandleForWriting.close()
let length = try bytes.withUnsafeMutableBytes { try transferred.read(into: $0, polling: true) }
precondition(length == 3 && String(decoding: bytes.prefix(3), as: UTF8.self) == "abc")
let eof = try bytes.withUnsafeMutableBytes { try transferred.read(into: $0, polling: false) }
precondition(eof == nil)

let sink = Pipe()
let output = try XPCFileDescriptor(duplicating: sink.fileHandleForWriting)
let finished = DispatchSemaphore(value: 0)
XPCFileDescriptor.splice(from: transferred, to: output, on: nil, reportingProgressUsing: { amount, cancel in
    precondition(amount == 0)
    cancel = true
}, completion: { amount, error in
    precondition(amount == 0)
    precondition((error as NSError?)?.code == Int(ECANCELED))
    finished.signal()
})
precondition(finished.wait(timeout: .now() + 3) == .success)
print("PASS Mercury file descriptor coding, pipe polling, EOF and splice cancellation")
