//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2022 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

// Darling: the initializers that swift-foundation's SortDescriptor.swift only has under FOUNDATION_FRAMEWORK, where
// the public key-path-and-comparator initializers (@_alwaysEmitIntoClient, with the default
// `comparator: .localizedStandard`) forward to these. The code that Apple's Foundation compiles into its clients
// calls these names, so libswiftFoundation has to export them. Without FOUNDATION_FRAMEWORK upstream provides only
// the `& Sendable` initializers without a default; those stay. The bodies are upstream's.
//
// This file is not part of swift-foundation. See DARLING-CHANGES.md.

extension SortDescriptor {
    /// Creates a `SortDescriptor` that orders strings using the given standard string comparator.
    @available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
    @usableFromInline init(_ keyPath: KeyPath<Compared, String>, comparator: String.StandardComparator = .localizedStandard) {
        self.order = comparator.order
        self.keyString = nil
        self.comparison = .comparableString(comparator, keyPath._unsafeAssumeSendable)
    }

    /// Creates a `SortDescriptor` that orders optional strings using the given standard string comparator.
    @available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
    @usableFromInline init(_ keyPath: KeyPath<Compared, String?>, comparator: String.StandardComparator = .localizedStandard) {
        self.order = comparator.order
        self.keyString = nil
        self.comparison = .comparableOptionalString(comparator, keyPath._unsafeAssumeSendable)
    }

    /// As above, with an explicit `order` that replaces `comparator.order`.
    @available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
    @usableFromInline init(_ keyPath: KeyPath<Compared, String>, comparator: String.StandardComparator = .localizedStandard, order: SortOrder) {
        self.order = order
        self.keyString = nil
        var comparator = comparator
        comparator.order = order
        self.comparison = .comparableString(comparator, keyPath._unsafeAssumeSendable)
    }

    /// As above, with an explicit `order` that replaces `comparator.order`.
    @available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
    @usableFromInline init(_ keyPath: KeyPath<Compared, String?>, comparator: String.StandardComparator = .localizedStandard, order: SortOrder) {
        self.order = order
        self.keyString = nil
        var comparator = comparator
        comparator.order = order
        self.comparison = .comparableOptionalString(comparator, keyPath._unsafeAssumeSendable)
    }
}
