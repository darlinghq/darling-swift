// MTLCounterSampleBuffer.resolveCounterRange with a Swift range, written for Darling from the public Metal
// documentation. Not Apple code.
//
// Copyright (C) 2026 Lubos Dolezel

@_exported import Metal // Clang module
import Foundation

@available(macOS 11.0, iOS 14.0, tvOS 14.0, *)
extension MTLCounterSampleBuffer {
  public func resolveCounterRange(_ range: Range<Int>) throws -> Data? {
    // The Objective-C method takes an NSRange and reports failure with nil.
    return resolveCounterRange(NSRange(location: range.lowerBound, length: range.count))
  }
}
