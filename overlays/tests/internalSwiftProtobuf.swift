// Copyright (C) 2026 Lubos Dolezel
//
// InternalSwiftProtobuf.framework is swift-protobuf built under that module name: the wire format, JSON, unknown and
// broken input, Any, and the length-delimited streams.
import Foundation
import InternalSwiftProtobuf

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

func fails(_ message: String, _ body: () throws -> Void) {
    do { try body(); check(false, message) } catch {}
}

func run() throws {
    // Field 1 is 1; field 2 is 500000000 as a varint.
    let wire: [UInt8] = [0x08, 0x01, 0x10, 0x80, 0xCA, 0xB5, 0xEE, 0x01]
    let time = Google_Protobuf_Timestamp(seconds: 1, nanos: 500_000_000)
    let bytes: [UInt8] = try time.serializedBytes()
    check(bytes == wire, "wire format is \(bytes)")
    check(try Google_Protobuf_Timestamp(serializedBytes: wire) == time, "the wire format is read back")
    check(try time.jsonString() == "\"1970-01-01T00:00:01.500Z\"", "JSON is \(try time.jsonString())")
    check(try Google_Protobuf_Timestamp(jsonString: "\"1970-01-01T00:00:01.500Z\"") == time, "JSON is read back")

    // Field 15 is not a field of Timestamp: it is kept and written again.
    let unknown = wire + [0x78, 0x07]
    let kept: [UInt8] = try Google_Protobuf_Timestamp(serializedBytes: unknown).serializedBytes()
    check(kept == unknown, "an unknown field is kept, got \(kept)")

    fails("a varint cut short is an error") { _ = try Google_Protobuf_Timestamp(serializedBytes: Array(wire.dropLast())) }
    fails("a broken date is an error") { _ = try Google_Protobuf_Timestamp(jsonString: "\"yesterday\"") }

    let any = try Google_Protobuf_Any(message: time)
    check(any.typeURL == "type.googleapis.com/google.protobuf.Timestamp", "type URL is \(any.typeURL)")
    check(any.isA(Google_Protobuf_Timestamp.self) && !any.isA(Google_Protobuf_Duration.self), "Any knows its type")
    check(try Google_Protobuf_Timestamp(unpackingAny: any) == time, "Any is unpacked")
    fails("Any does not unpack as another type") { _ = try Google_Protobuf_Duration(unpackingAny: any) }

    let later = Google_Protobuf_Timestamp(seconds: 2, nanos: 0)
    let output = OutputStream(toMemory: ())!
    output.open()
    try BinaryDelimited.serialize(message: time, to: output)
    try BinaryDelimited.serialize(message: later, to: output)
    let written = output.property(forKey: NSStreamDataWrittenToMemoryStreamKey) as? Data
    output.close()
    check(written.map { [UInt8]($0) } == [0x08] + wire + [0x02, 0x08, 0x02], "delimited stream is \(String(describing: written))")

    // A buffer too small for the message: the write fails and the stream's own error is thrown.
    var small = [UInt8](repeating: 0, count: 4)
    small.withUnsafeMutableBufferPointer { buffer in
        let full = OutputStream(toBuffer: buffer.baseAddress!, capacity: 4)!
        full.open()
        defer { full.close() }
        do {
            try BinaryDelimited.serialize(message: time, to: full)
            check(false, "a write to a full buffer is an error")
        } catch {
            check(!(error is BinaryDelimited.Error), "the stream's error is thrown, got \(error)")
        }
    }

    let input = InputStream(data: Data([0x08] + wire + [0x02, 0x08, 0x02]))!
    input.open()
    defer { input.close() }
    check(try BinaryDelimited.parse(messageType: Google_Protobuf_Timestamp.self, from: input) == time, "first message of the stream")
    check(try BinaryDelimited.parse(messageType: Google_Protobuf_Timestamp.self, from: input) == later, "second message of the stream")
    fails("the end of the stream is an error") { _ = try BinaryDelimited.parse(messageType: Google_Protobuf_Timestamp.self, from: input) }
}

do { try run() } catch { check(false, "unexpected error: \(error)") }
if failures == 0 { print("PASS: internalSwiftProtobuf") }
exit(failures == 0 ? 0 : 1)
