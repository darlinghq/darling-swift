// Copyright (C) 2026 Lubos Dolezel
//
// resolveCounterRange(_:) hands the range to the sample buffer's Objective-C method. Uses a sample buffer of its
// own, so it needs no GPU.
import Foundation
import Metal

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Buffer: NSObject, MTLCounterSampleBuffer {
    var asked = NSRange(location: 0, length: 0)
    var device: MTLDevice { fatalError("not used") }
    var label: String { return "test" }
    var sampleCount: Int { return 8 }
    func resolveCounterRange(_ range: NSRange) -> Data? {
        asked = range
        return range.length == 0 ? nil : Data(count: range.length)
    }
}

let buffer = Buffer()
let sampleBuffer: MTLCounterSampleBuffer = buffer
let data = try! sampleBuffer.resolveCounterRange(2..<5)
check(buffer.asked.location == 2 && buffer.asked.length == 3, "the range")
check(data?.count == 3, "the data")
check(try! sampleBuffer.resolveCounterRange(4..<4) == nil, "nil when nothing is resolved")

print(failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
