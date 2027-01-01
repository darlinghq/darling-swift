// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Darling Developers
//
// NSCursor frame-resize Swift API (macOS 15), forwarding to AppKit's Objective-C
// +[NSCursor frameResizeCursorFromPosition:inDirections:].
// Provenance: rung 3 (Apple public AppKit documentation) and rung 5 (demand analysis).

@_exported import AppKit

@available(macOS 15.0, *)
extension NSCursor {
    /// The directions in which a rectangular frame can be resized.
    public enum FrameResizeDirection: Sendable, Hashable {
        case inward
        case outward

        /// A set of frame resize directions.
        public struct Set: SetAlgebra, Hashable, Sendable {
            public typealias Element = NSCursor.FrameResizeDirection

            fileprivate var bits: UInt

            fileprivate init(bits: UInt) {
                self.bits = bits
            }

            public init() {
                self.bits = 0
            }

            public init(_ direction: NSCursor.FrameResizeDirection) {
                self.bits = Self.bit(for: direction)
            }

            public static var inward: Set { Set(.inward) }
            public static var outward: Set { Set(.outward) }
            public static var all: Set { Set(bits: NSCursorFrameResizeDirections.all.rawValue) }

            private static func bit(for direction: NSCursor.FrameResizeDirection) -> UInt {
                switch direction {
                case .inward: return NSCursorFrameResizeDirections.inward.rawValue
                case .outward: return NSCursorFrameResizeDirections.outward.rawValue
                }
            }

            public func contains(_ member: NSCursor.FrameResizeDirection) -> Bool {
                (bits & Self.bit(for: member)) != 0
            }

            public func union(_ other: Set) -> Set {
                Set(bits: bits | other.bits)
            }

            public func intersection(_ other: Set) -> Set {
                Set(bits: bits & other.bits)
            }

            public func symmetricDifference(_ other: Set) -> Set {
                Set(bits: bits ^ other.bits)
            }

            @discardableResult
            public mutating func insert(
                _ newMember: NSCursor.FrameResizeDirection
            ) -> (inserted: Bool, memberAfterInsert: NSCursor.FrameResizeDirection) {
                let mask = Self.bit(for: newMember)
                let inserted = (bits & mask) == 0
                bits |= mask
                return (inserted, newMember)
            }

            @discardableResult
            public mutating func remove(
                _ member: NSCursor.FrameResizeDirection
            ) -> NSCursor.FrameResizeDirection? {
                let mask = Self.bit(for: member)
                guard (bits & mask) != 0 else { return nil }
                bits &= ~mask
                return member
            }

            @discardableResult
            public mutating func update(
                with newMember: NSCursor.FrameResizeDirection
            ) -> NSCursor.FrameResizeDirection? {
                let mask = Self.bit(for: newMember)
                let existed = (bits & mask) != 0
                bits |= mask
                return existed ? newMember : nil
            }

            public mutating func formUnion(_ other: Set) {
                bits |= other.bits
            }

            public mutating func formIntersection(_ other: Set) {
                bits &= other.bits
            }

            public mutating func formSymmetricDifference(_ other: Set) {
                bits ^= other.bits
            }
        }
    }

    /// Returns the cursor for resizing a frame from the specified position in the given directions.
    public static func frameResize(
        position: NSCursor.FrameResizePosition,
        directions: NSCursor.FrameResizeDirection.Set
    ) -> NSCursor {
        let raw = NSCursorFrameResizeDirections(rawValue: directions.bits)
        return Self.frameResize(from: position, in: raw)
    }
}
