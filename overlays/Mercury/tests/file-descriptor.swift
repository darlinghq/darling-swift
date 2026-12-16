// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import Mercury

func makePipe() -> (read: Int32, write: Int32) {
    var descriptors = [Int32](repeating: -1, count: 2)
    precondition(pipe(&descriptors) == 0)
    return (descriptors[0], descriptors[1])
}

let inputPipe = makePipe()
let input = try XPCFileDescriptor(duplicatingFileDescriptor: inputPipe.read)
close(inputPipe.read)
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
let payload = Array("abc".utf8)
let sent = payload.withUnsafeBytes { write(inputPipe.write, $0.baseAddress, $0.count) }
precondition(sent == payload.count)
close(inputPipe.write)
let length = try bytes.withUnsafeMutableBytes { try transferred.read(into: $0, polling: true) }
precondition(length == 3 && String(decoding: bytes.prefix(3), as: UTF8.self) == "abc")
let eof = try bytes.withUnsafeMutableBytes { try transferred.read(into: $0, polling: false) }
precondition(eof == nil)

let sink = makePipe()
defer { close(sink.read) }
let output = try XPCFileDescriptor(duplicatingFileDescriptor: sink.write)
close(sink.write)
let finished = DispatchSemaphore(value: 0)
XPCFileDescriptor.splice(from: transferred, to: output, on: nil, reportingProgressUsing: { amount, cancel in
    precondition(amount == 0)
    cancel = true
}, completion: { amount, error in
    precondition(amount == 0)
    #if DARLING_MERCURY
    precondition((error as NSError?)?.code() == Int(ECANCELED))
    #else
    precondition((error as NSError?)?.code == Int(ECANCELED))
    #endif
    finished.signal()
})
precondition(finished.wait(timeout: .now() + 3) == .success)
print("PASS Mercury file descriptor coding, pipe polling, EOF and splice cancellation")
