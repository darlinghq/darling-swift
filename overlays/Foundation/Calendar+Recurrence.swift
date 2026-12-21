// Copyright (C) 2026 Lubos Dolezel
//
// Darling: what swift-foundation's RecurrenceRule.swift needs from Calendar and does not find in the Swift 5.4 overlay.
// Not part of swift-foundation. See DARLING-CHANGES.md.

import Foundation

// The integer codes swift-foundation encodes (FoundationEssentials/Calendar/Calendar.swift).
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
extension Calendar.MatchingPolicy: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        switch try container.decode(Int.self) {
        case 0: self = .nextTime
        case 1: self = .nextTimePreservingSmallerComponents
        case 2: self = .previousTimePreservingSmallerComponents
        case 3: self = .strict
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown MatchingPolicy"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .nextTime: try container.encode(0)
        case .nextTimePreservingSmallerComponents: try container.encode(1)
        case .previousTimePreservingSmallerComponents: try container.encode(2)
        case .strict: try container.encode(3)
        }
    }
}

@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
extension Calendar.RepeatedTimePolicy: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        switch try container.decode(Int.self) {
        case 0: self = .first
        case 1: self = .last
        default:
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown RepeatedTimePolicy"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .first: try container.encode(0)
        case .last: try container.encode(1)
        }
    }
}

// What Locale.Components (Locale+Components.swift) needs from Calendar.Identifier and TimeZone.
extension Calendar.Identifier: Codable {
    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        for candidate in Calendar._allIdentifiers where Calendar._names(candidate).apple == value || candidate.cldrIdentifier == value {
            self = candidate
            return
        }
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown Calendar.Identifier \(value)"))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(cldrIdentifier)
    }
}

extension Calendar.Identifier {
    package static let legacyKeywordKey = ICULegacyKey("calendar")
}

extension TimeZone {
    package static let legacyKeywordKey = ICULegacyKey("timezone")
}
