// Copyright (C) 2026 Lubos Dolezel
//
// Darling: AsyncLineSequence, AsyncCharacterSequence and AsyncUnicodeScalarSequence over any sequence of bytes, written
// from the public API of macOS 26's Foundation.swiftinterface. Not part of swift-foundation. See DARLING-CHANGES.md.
//
// Inference: lines end at "\n", "\r" or "\r\n" (the terminator is not part of the line); invalid UTF-8 becomes U+FFFD.

import Foundation

// MARK: - Lines, characters and unicode scalars of a byte sequence

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct AsyncUnicodeScalarSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = UnicodeScalar
    let base: Base

    @frozen public struct AsyncIterator: AsyncIteratorProtocol {
        @usableFromInline internal var _base: Base.AsyncIterator
        @usableFromInline internal var _leftover: UInt8? = nil

        @usableFromInline
        internal init(_base: Base.AsyncIterator) { self._base = _base }

        @inlinable
        public mutating func next() async rethrows -> UnicodeScalar? {
            let first: UInt8
            if let leftover = _leftover {
                _leftover = nil
                first = leftover
            } else if let byte = try await _base.next() {
                first = byte
            } else {
                return nil
            }
            let continuations: Int
            switch first {
            case 0x00...0x7F: return UnicodeScalar(first)
            case 0xC0...0xDF: continuations = 1
            case 0xE0...0xEF: continuations = 2
            case 0xF0...0xF7: continuations = 3
            default: return "\u{FFFD}"
            }
            var bytes = [first]
            while bytes.count <= continuations, let next = try await _base.next() {
                guard next & 0b1100_0000 == 0b1000_0000 else {
                    _leftover = next
                    return "\u{FFFD}"
                }
                bytes.append(next)
            }
            var decoder = UTF8()
            var iterator = bytes.makeIterator()
            if case .scalarValue(let scalar) = decoder.decode(&iterator) { return scalar }
            return "\u{FFFD}"
        }
    }

    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(_base: base.makeAsyncIterator()) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncUnicodeScalarSequence: Sendable where Base: Sendable {}
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncUnicodeScalarSequence.AsyncIterator: Sendable where Base.AsyncIterator: Sendable {}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct AsyncCharacterSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = Character
    let base: Base

    @frozen public struct AsyncIterator: AsyncIteratorProtocol {
        @usableFromInline internal var remaining: AsyncUnicodeScalarSequence<Base>.AsyncIterator
        @usableFromInline internal var accumulator: String = ""

        @usableFromInline
        internal init(remaining: AsyncUnicodeScalarSequence<Base>.AsyncIterator) { self.remaining = remaining }

        @inlinable @inline(__always)
        public mutating func next() async rethrows -> Character? {
            while let scalar = try await remaining.next() {
                accumulator.unicodeScalars.append(scalar)
                if accumulator.count > 1 {
                    return accumulator.removeFirst()
                }
            }
            return accumulator.count > 0 ? accumulator.removeFirst() : nil
        }
    }

    public func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(remaining: AsyncUnicodeScalarSequence(base: base).makeAsyncIterator())
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncCharacterSequence: Sendable where Base: Sendable {}
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncCharacterSequence.AsyncIterator: Sendable where Base.AsyncIterator: Sendable {}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct AsyncLineSequence<Base: AsyncSequence>: AsyncSequence where Base.Element == UInt8 {
    public typealias Element = String
    let base: Base

    public struct AsyncIterator: AsyncIteratorProtocol {
        public typealias Element = String
        var base: Base.AsyncIterator
        var pending: [UInt8] = []
        var sawReturn = false
        var done = false

        init(base: Base.AsyncIterator) { self.base = base }

        private mutating func emit() -> String {
            defer { pending.removeAll(keepingCapacity: true) }
            return String(decoding: pending, as: UTF8.self)
        }

        public mutating func next() async rethrows -> String? {
            while !done {
                guard let byte = try await base.next() else {
                    done = true
                    if sawReturn { sawReturn = false; return emit() }
                    return pending.isEmpty ? nil : emit()
                }
                if sawReturn {
                    sawReturn = false
                    if byte == 0x0A { return emit() }   // "\r\n"
                    let line = emit()
                    pending.append(byte)                // the byte after a lone "\r" starts the next line
                    return line
                }
                switch byte {
                case 0x0A: return emit()
                case 0x0D: sawReturn = true
                default: pending.append(byte)
                }
            }
            return nil
        }
    }

    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base: base.makeAsyncIterator()) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncLineSequence: Sendable where Base: Sendable {}
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncLineSequence.AsyncIterator: Sendable where Base.AsyncIterator: Sendable {}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension AsyncSequence where Self.Element == UInt8 {
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public var lines: AsyncLineSequence<Self> { AsyncLineSequence(base: self) }

    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public var characters: AsyncCharacterSequence<Self> { AsyncCharacterSequence(base: self) }
}
