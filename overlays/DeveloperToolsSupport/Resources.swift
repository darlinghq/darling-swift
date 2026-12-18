// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Lubos Dolezel

import CoreGraphics
import Foundation

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public struct ColorResource: Hashable, @unchecked Sendable {
    @_spi(Darling) public let name: String
    @_spi(Darling) public let bundle: Bundle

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

// Declared in SwiftUI before macOS 14, hence the original module: its symbols carry SwiftUI's name, which is what clients
// built against Apple's frameworks bind. The cases and their order follow the SDK's DeveloperToolsSupport.swiftinterface.
@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, macCatalyst 13.0, *)
@_originallyDefinedIn(module: "SwiftUI", macOS 14.0)
@_originallyDefinedIn(module: "SwiftUI", iOS 17.0)
@_originallyDefinedIn(module: "SwiftUI", tvOS 17.0)
@_originallyDefinedIn(module: "SwiftUI", watchOS 10.0)
@_originallyDefinedIn(module: "SwiftUI", macCatalyst 17.0)
public enum PreviewLayout: Sendable {
    case device
    case sizeThatFits
    case fixed(width: CGFloat, height: CGFloat)
    @available(visionOS 1.0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(tvOS, unavailable)
    case fixed3D(width: CGFloat, height: CGFloat, depth: CGFloat)
}
