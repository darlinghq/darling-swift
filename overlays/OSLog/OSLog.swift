// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Foundation
@_exported import OSLog

extension OSLogEnumerator {
    public typealias Options = OSLogEnumeratorOptions
}

extension OSLogStore {
    public func getEntries(with options: OSLogEnumerator.Options = [],
                           at position: OSLogPosition? = nil,
                           matching predicate: NSPredicate? = nil) throws -> AnySequence<OSLogEntry> {
        let enumerator = try entriesEnumerator(options: options, position: position, predicate: predicate)
        return AnySequence {
            AnyIterator<OSLogEntry> { enumerator.nextObject() as? OSLogEntry }
        }
    }
}

extension OSLogMessageComponent {
    /// The component's argument, typed by its `argumentCategory`.
    public enum Argument {
        case undefined
        case data(Data)
        case double(Double)
        case signed(Int64)
        case string(String)
        case unsigned(UInt64)
    }

    // A data or string category without a value (e.g. a redacted argument) has nothing to carry, so it reads as
    // undefined rather than as an empty value.
    public var argument: Argument {
        switch argumentCategory {
        case .data:
            return argumentDataValue.map { .data($0) } ?? .undefined
        case .double:
            return .double(argumentDoubleValue)
        case .int64:
            return .signed(argumentInt64Value)
        case .string:
            return argumentStringValue.map { .string($0) } ?? .undefined
        case .uInt64:
            return .unsigned(argumentUInt64Value)
        case .undefined:
            return .undefined
        @unknown default:
            return .undefined
        }
    }
}
