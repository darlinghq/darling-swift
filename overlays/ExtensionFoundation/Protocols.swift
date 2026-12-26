// SPDX-License-Identifier: Apache-2.0
// The two protocols an app extension adopts, from the SDK's ExtensionFoundation.swiftinterface.
import Foundation

/// The connection policy of an extension: `accept(connection:)` decides whether an incoming XPC connection is served.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
@preconcurrency @MainActor public protocol AppExtensionConfiguration: Sendable {
  nonisolated func accept(connection: NSXPCConnection) -> Bool
}

/// An app extension: a main-actor value that is created without arguments and names its configuration.
// `extensionPoint` (26.2, with a default; it also needs `Bind`) and `main()` are not declared yet, so an extension built
// against Apple's module does not load (README.md).
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol AppExtension {
  associatedtype Configuration: AppExtensionConfiguration
  @preconcurrency @MainActor var configuration: Self.Configuration { get }
  @preconcurrency @MainActor init()
}
