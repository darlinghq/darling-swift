// Copyright (C) 2026 Darling developers
//
// CLLocationUpdate, written from Apple's public documentation and measurements on macOS 26: the first update comes at
// once and tells what is missing, and the sequence then stays open until its task is cancelled.

@_exported import CoreLocation // Clang module
import Foundation

public struct CLLocationUpdate: @unchecked Sendable {
    /// Darling's location service has one mode, so all of these behave alike.
    public enum LiveConfiguration: Sendable {
        case `default`
        case automotiveNavigation
        case otherNavigation
        case fitness
        case airborne
    }

    public let location: CLLocation?
    public let locationUnavailable: Bool
    private let conditions: LocationConditions

    init(_ event: LocationFeed.Event) {
        switch event {
        case .conditions(let now): (location, locationUnavailable, conditions) = (nil, false, now)
        case .location(let found, let now): (location, locationUnavailable, conditions) = (found, false, now)
        case .unavailable(let now): (location, locationUnavailable, conditions) = (nil, true, now)
        }
    }

    public var authorizationDenied: Bool { conditions.denied }
    public var authorizationDeniedGlobally: Bool { conditions.deniedGlobally }
    public var authorizationRestricted: Bool { conditions.restricted }
    public var authorizationRequestInProgress: Bool { conditions.requestInProgress }
    public var accuracyLimited: Bool { conditions.accuracyLimited }

    // Darling does not detect motion, does not suspend applications, and does not require a session.
    public var stationary: Bool { false }
    public var isStationary: Bool { false }
    public var insufficientlyInUse: Bool { false }
    public var serviceSessionRequired: Bool { false }

    public static func liveUpdates(_ configuration: LiveConfiguration = .default) -> Updates {
        Updates()
    }

    public struct Updates: AsyncSequence, Sendable {
        public typealias Element = CLLocationUpdate

        public struct Iterator: AsyncIteratorProtocol {
            private var updates = FeedIterator(.bufferingNewest(16), { CLLocationUpdate($0) }) { feed in
                feed.start { manager in
                    manager.requestWhenInUseAuthorization()
                    manager.startUpdatingLocation()
                }
            }

            public mutating func next() async throws -> CLLocationUpdate? {
                await updates.next()
            }
        }

        public func makeAsyncIterator() -> Iterator {
            Iterator()
        }
    }
}
