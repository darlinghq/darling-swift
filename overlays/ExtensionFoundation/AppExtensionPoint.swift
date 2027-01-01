// Copyright (C) 2026 Lubos Dolezel
//
// Extension points of ExtensionFoundation and their discovery, written from Apple's public documentation and the module
// interface. Darling runs no app extensions, so a monitor finds none.

import Foundation

@available(macOS 13.0, iOS 16.0, *)
public struct AppExtensionIdentity: Identifiable, Hashable, Sendable {
    public let id: String
    public let extensionPointIdentifier: String
    public let bundleIdentifier: String
    public let localizedName: String
}

@available(macOS 26.0, iOS 26.0, *)
public struct AppExtensionPoint: Identifiable, Hashable, Sendable {
    public protocol Attribute {}

    public struct Name {
        let value: String

        public init(_ value: StaticString) { self.value = "\(value)" }
    }

    public struct UserInterface: Attribute {
        public let value: Bool

        public init(_ value: Bool = true) { self.value = value }
    }

    @resultBuilder public struct Definition {
        public static func buildBlock<each T: Attribute>(_ name: Name, _ attributes: repeat each T) -> AppExtensionPoint {
            AppExtensionPoint(name: name.value)
        }
    }

    public let id: String

    init(name: String) { id = (Bundle.main.bundleIdentifier.map { $0 + "." } ?? "") + name }

    public init(identifier: StaticString) throws { id = "\(identifier)" }

    final public class Monitor: @unchecked Sendable {
        public init() {}

        public convenience init(appExtensionPoint: AppExtensionPoint) async throws {
            self.init()
        }

        final public func addAppExtensionPoint(_ appExtensionPoint: AppExtensionPoint) async throws {}
        final public func removeAppExtensionPoint(_ appExtensionPoint: AppExtensionPoint) async throws {}

        final public var identities: [AppExtensionIdentity] { [] }
    }
}
