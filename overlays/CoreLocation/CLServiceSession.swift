// Copyright (C) 2026 Darling developers
//
// CLServiceSession: an application states which permission it needs and learns what stands in the way. Written from
// Apple's public documentation, the names that applications import, and measurements on macOS 26: diagnostics are silent
// at first, and invalidate() does not end them.

@_exported import CoreLocation // Clang module
import Foundation

public final class CLServiceSession: Sendable {
    public enum AuthorizationRequirement: Sendable {
        case none
        case whenInUse
        case always
    }

    // The next three are not in the public SDK; only the names that applications import are known.
    public enum VisitHistoryRequirement: Sendable {
        case none
        case basic
    }

    public enum LearnedRoutesRequirement: Sendable {
        case none
    }

    public enum Requirement: Sendable {
        case visitHistory(VisitHistoryRequirement)
        case learnedRoutes(LearnedRoutesRequirement)
    }

    public struct Diagnostic: Sendable {
        var conditions = LocationConditions()
        public internal(set) var visitHistoryUnsupported = false

        public var authorizationDenied: Bool { conditions.denied }
        public var authorizationDeniedGlobally: Bool { conditions.deniedGlobally }
        public var authorizationRestricted: Bool { conditions.restricted }
        public var authorizationRequestInProgress: Bool { conditions.requestInProgress }
        public var accuracyLimited: Bool { conditions.accuracyLimited }
        public var fullAccuracyDenied: Bool { conditions.accuracyLimited }

        // Darling makes no difference between use now and always, and does not require a session.
        public var alwaysAuthorizationDenied: Bool { conditions.denied }
        public var insufficientlyInUse: Bool { false }
        public var serviceSessionRequired: Bool { false }

        // There is no history to deny: it is unsupported. No known requirement asks for learned routes.
        public var learnedRoutesUnsupported: Bool { false }
        public var visitHistoryDenied: Bool { false }
        public var visitHistoryDeniedGlobally: Bool { false }
        public var learnedRoutesDenied: Bool { false }
        public var learnedRoutesDeniedGlobally: Bool { false }
    }

    public struct Diagnostics: AsyncSequence, Sendable {
        public typealias Element = Diagnostic

        public struct Iterator: AsyncIteratorProtocol {
            private var diagnostics = FeedIterator<Diagnostic>(.unbounded, { event in
                guard case .conditions(let now) = event else { return nil }
                return Diagnostic(conditions: now)
            }) { $0.start(reportsFirst: false) { _ in } }

            public mutating func next() async throws -> Diagnostic? {
                await diagnostics.next()
            }
        }

        public func makeAsyncIterator() -> Iterator {
            Iterator()
        }
    }

    private let requirement: Requirement?
    private let feed = LocationFeed { _ in }

    public init(authorization: AuthorizationRequirement) {
        requirement = nil
        feed.request(authorization)
    }

    /// Darling's location service has no question about full accuracy that could show the purpose.
    public init(authorization: AuthorizationRequirement, fullAccuracyPurposeKey: String) {
        requirement = nil
        feed.request(authorization)
    }

    public init(requirement: Requirement) {
        self.requirement = requirement
    }

    deinit {
        feed.stop()
    }

    public func invalidate() {
        feed.stop()
    }

    public var diagnostics: Diagnostics {
        Diagnostics()
    }

    /// Says once that Darling keeps no visit history, if the session asked for it.
    public var _locationIntelligenceDiagnostics: (any AsyncSequence<Diagnostic, Never>)? {
        guard let requirement else { return nil }
        return AsyncStream<Diagnostic> { continuation in
            if case .visitHistory(.basic) = requirement {
                continuation.yield(Diagnostic(visitHistoryUnsupported: true))
            }
            continuation.finish()
        }
    }
}

extension LocationFeed {
    fileprivate func request(_ authorization: CLServiceSession.AuthorizationRequirement) {
        switch authorization {
        case .none: break
        case .whenInUse: start { $0.requestWhenInUseAuthorization() }
        case .always: start { $0.requestAlwaysAuthorization() }
        }
    }
}
