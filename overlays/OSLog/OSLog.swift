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
