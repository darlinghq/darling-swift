// SPDX-License-Identifier: Apache-2.0
// The private query and process types of ExtensionFoundation that Freeform imports. They follow the public
// AppExtensionIdentity.matching and AppExtensionProcess. Darling runs no app extensions.
import Foundation

@available(macOS 13.0, *)
public struct _AppExtensionIdentity {
    public let bundleIdentifier: String
}

@available(macOS 13.0, *)
public struct _AppExtensionQuery {
    public init(extensionPointIdentifier: String) {}

    public var results: Results { Results() }

    // Gives the empty set once, then waits: nothing is ever installed, so no change follows.
    public struct Results: AsyncSequence {
        public typealias Element = [_AppExtensionIdentity]

        public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }

        public struct AsyncIterator: AsyncIteratorProtocol {
            private var answered = false

            public mutating func next() async -> [_AppExtensionIdentity]? {
                if !answered {
                    answered = true
                    return []
                }
                // The stream has no producer: the loop ends only when the task is cancelled.
                for await _ in AsyncStream<Never>(Never.self, { _ in }) {}
                return nil
            }
        }
    }
}

@available(macOS 13.0, *)
public struct _AppExtensionProcess {
    public struct Configuration {
        public init(appExtension: _AppExtensionIdentity, onInterruption: @escaping () -> Void) {}
    }

    public init(configuration: Configuration) async throws {
        throw CocoaError(.featureUnsupported)
    }

    public func invalidate() {}

    public func makeXPCConnection() throws -> NSXPCConnection {
        throw CocoaError(.featureUnsupported)
    }
}
