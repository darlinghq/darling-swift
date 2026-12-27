// CMBlockBuffer's Swift API: creation, slices, bytes written and read back, references that share the memory, and
// the errors for invalid ranges, as observed on macOS 26.7.3 (arm64). Marker: CM-BLOCK-BUFFER-OVERLAY.
import CoreMedia
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func expectError<T>(_ status: Int, _ label: String, _ body: () throws -> T) {
    do {
        _ = try body()
        check(false, "\(label): no error")
    } catch {
        let error = error as NSError
        check(error.domain == NSOSStatusErrorDomain && error.code == status, "\(label): \(error.domain) \(error.code)")
    }
}

func bytes<Buffer: CMBlockBufferProtocol>(_ buffer: Buffer) throws -> [UInt8] {
    var result = [UInt8](repeating: 0xEE, count: buffer.dataLength)
    try result.withUnsafeMutableBytes { try buffer.copyDataBytes(to: $0) }
    return result
}

func write<Buffer: CMBlockBufferProtocol>(_ source: [UInt8], to buffer: Buffer) throws {
    try source.withUnsafeBytes { try buffer.replaceDataBytes(with: $0) }
}

let badPointer = Int(kCMBlockBufferBadPointerParameterErr), badOffset = Int(kCMBlockBufferBadOffsetParameterErr)
let badLength = Int(kCMBlockBufferBadLengthParameterErr), noMemory = Int(kCMBlockBufferUnallocatedBlockErr)

do {
    let buffer = try CMBlockBuffer(length: 8, flags: .assureMemoryNow)
    check(buffer.dataLength == 8 && buffer.startIndex == 0 && buffer.endIndex == 8, "length and indices of a buffer")
    check(buffer.owner === buffer, "a buffer owns itself")
    try write([0, 1, 2, 3, 4, 5, 6, 7], to: buffer)
    check(try bytes(buffer) == [0, 1, 2, 3, 4, 5, 6, 7], "bytes written and read back")

    let slice = buffer[2..<6]
    check(slice.owner === buffer && slice.startIndex == 2 && slice.endIndex == 6 && slice.dataLength == 4, "slice indices")
    check(try bytes(slice) == [2, 3, 4, 5], "slice bytes")
    try write([22, 23, 24, 25], to: slice)
    check(try bytes(buffer) == [0, 1, 22, 23, 24, 25, 6, 7], "writing to a slice changes the buffer")
    check(try bytes(slice[3..<5]) == [23, 24], "indices of a slice's slice are the buffer's")
    check(slice[0..<8].dataLength == 8, "a slice's slice may reach past the slice")

    var room = [UInt8](repeating: 0xEE, count: 6)
    try room.withUnsafeMutableBytes { try slice.copyDataBytes(to: $0) }
    check(room == [22, 23, 24, 25, 0xEE, 0xEE], "a larger destination keeps its other bytes")
    expectError(badPointer, "copy to no memory") { try slice.copyDataBytes(to: UnsafeMutableRawBufferPointer(start: nil, count: 0)) }
    expectError(badPointer, "replace from no memory") { try slice.replaceDataBytes(with: UnsafeRawBufferPointer(start: nil, count: 0)) }
    expectError(badLength, "copy an empty slice") { try room.withUnsafeMutableBytes { try buffer[3..<3].copyDataBytes(to: $0) } }

    let reference = try CMBlockBuffer(bufferReference: buffer[2..<6])
    check(reference !== buffer && reference.dataLength == 4, "reference to a slice")
    try write([32, 33, 34, 35], to: reference)
    check(try bytes(buffer) == [0, 1, 32, 33, 34, 35, 6, 7], "a reference shares the memory")
    check(try bytes(CMBlockBuffer(bufferReference: buffer[3..<3])) == [33, 34, 35, 6, 7], "an empty slice refers to the rest")
    expectError(badOffset, "reference past the end") { try CMBlockBuffer(bufferReference: buffer[8..<8]) }

    let lazy = try CMBlockBuffer(length: 4)
    expectError(noMemory, "copy before there is memory") { try bytes(lazy) }
    try write([1, 2, 3, 4], to: lazy)
    check(try bytes(lazy) == [1, 2, 3, 4], "writing allocates the memory")

    check(try CMBlockBuffer(length: 8, range: 2..<6).dataLength == 4, "range of a memory block")
    expectError(badLength, "range past the end") { try CMBlockBuffer(length: 8, range: 4..<12) }
    expectError(badOffset, "range that starts at the end") { try CMBlockBuffer(length: 8, range: 8..<9) }
    expectError(badLength, "empty range") { try CMBlockBuffer(length: 8, range: 2..<2) }
    expectError(badLength, "no length") { try CMBlockBuffer(length: 0) }
    expectError(Int(kCMBlockBufferBlockAllocationFailedErr), "allocation that fails") {
        try CMBlockBuffer(length: 8, allocator: kCFAllocatorNull, flags: .assureMemoryNow)
    }
} catch {
    check(false, "no error expected: \(error)")
}
let flags: [CMBlockBuffer.Flags] = [.assureMemoryNow, .alwaysCopyData, .dontOptimizeDepth, .permitEmptyReference]
check(flags.map(\.rawValue) == [1, 2, 4, 8], "flag values")
print("CM-BLOCK-BUFFER-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
