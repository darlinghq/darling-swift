// Copyright (C) 2026 Darling developers
//
// CLHistoricalPlaceContext: the places a user has visited. It is not in the public SDK; the names come from the imports
// of Journal and Maps. Darling records no visits, so the sequence has one element that says so.

import Foundation

public struct CLHistoricalPlaceContext: Sendable {
    public var visitHistoryUnsupported: Bool { true }

    public var uuid: UUID? { nil }
    public var approximateStartDate: Date? { nil }
    public var approximated: Bool { false }
    public var _mapItemIdentifier: String? { nil }
    public var _mapItemHandle: Data? { nil }

    public var accuracyLimited: Bool { false }
    public var authorizationDenied: Bool { false }
    public var authorizationDeniedGlobally: Bool { false }
    public var authorizationRequestInProgress: Bool { false }
    public var authorizationRestricted: Bool { false }
    public var serviceSessionRequired: Bool { false }
    public var visitHistoryDenied: Bool { false }
    public var visitHistoryDeniedGlobally: Bool { false }

    public static func places(startDate: Date, endDate: Date?) -> some AsyncSequence<CLHistoricalPlaceContext, any Error> {
        AsyncThrowingStream<CLHistoricalPlaceContext, any Error> { continuation in
            continuation.yield(CLHistoricalPlaceContext())
            continuation.finish()
        }
    }
}
