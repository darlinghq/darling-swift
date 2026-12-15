// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import Foundation

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public struct ColorResource: Hashable, @unchecked Sendable {
    private let name: String
    // The resource only retains the bundle and uses it for identity.
    private let bundle: Bundle

    public init(name: String, bundle: Bundle) {
        self.name = name
        self.bundle = bundle
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public struct ImageResource: Hashable, @unchecked Sendable {
    private let name: String
    // The resource only retains the bundle and uses it for identity.
    private let bundle: Bundle

    public init(name: String, bundle: Bundle) {
        self.name = name
        self.bundle = bundle
    }

    // For the AppKit overlay (NSImage(resource:)): macOS exposes neither member. libswiftAppKit binds these accessors, so it
    // must be taken together with this DeveloperToolsSupport (a cached copy lacks them).
    @_spi(Darling) public var _darlingName: String { name }
    @_spi(Darling) public var _darlingBundle: Bundle { bundle }
}
