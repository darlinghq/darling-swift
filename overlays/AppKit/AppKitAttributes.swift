// AttributeScopes.AppKitAttributes with its font and paragraph style attributes, for AttributedString.
//
// Provenance. Apple's public documentation (developer.apple.com/documentation/foundation/attributescopes/appkitattributes
// and .../fontattribute) gives: AppKitAttributes is a struct conforming to AttributeScope with instance properties such
// as `font`, `paragraphStyle` and `foundation`; FontAttribute is a @frozen enum conforming to AttributedStringKey,
// DecodableAttributedStringKey and EncodableAttributedStringKey. The values below were observed on a real Mac
// (macOS 26.1, Swift 6.2.4): FontAttribute.name
// and NSAttributedString.Key.font.rawValue are "NSFont" and Value is NSFont; ParagraphStyleAttribute.name and
// NSAttributedString.Key.paragraphStyle.rawValue are "NSParagraphStyle" and Value is NSParagraphStyle; both keys are
// Decodable and Encodable, neither is ObjectiveCConvertible, and both are zero-size enums.
//
// Foundation finds this scope by looking up its type metadata symbol in AppKit (see _loadDefaultAttributes), so the
// mangled names below are the ones macOS apps and Foundation bind to.
//
// Encoding, observed on a real Mac (macOS 26.1): an AttributedString encodes as a flat array
// of text and attribute dictionaries keyed "NSFont" and "NSParagraphStyle"; the values are NSKeyedArchiver
// archives (version 100000, the one top-level key "root"; that they were made with secure coding is INFERRED, not
// observed, and the keys below archive with secure coding on that inference), written as Data by a property list encoder and as their base64
// string by JSON ; a single NSFont through the key's own encode is one such string . An NSFont
// archive lists the classes NSFont and NSObject; an NSMutableParagraphStyle archive lists NSMutableParagraphStyle,
// NSObject and NSParagraphStyle. The keys below do the same with NSKeyedArchiver. Darling's NSFont archive has the
// same shape (tests/appkit_attributes.swift pins it). Darling's Foundation has no AttributedString: Codable (it is
// FOUNDATION_FRAMEWORK-only upstream), so only the keys' encode and decode are reachable here.
//
// What differs: Darling's NSParagraphStyle and NSFont write and read their own keyed-archive keys, not the ones of
// macOS (observed on macOS 26.7.3 by archiving a bold system font and a centred mutable style with the keys below on both
// systems and decoding each file on the other): macOS writes NSAlignment, NSLineSpacing, NSLineBreakMode, NSTabStops and
// NSAllowsTighteningForTruncation for a style and NSName, NSSize and NSfFlags for a font; Darling writes unprefixed keys
// (Alignment, LineSpacing, ...) and no NSfFlags. So each side decodes the other's font with its name and size, and the
// other's paragraph style as a style of the right class with default settings (a Darling font that is bold on macOS
// decodes as the regular system font there). That is in AppKit, not in this overlay, which archives and unarchives exactly as
// macOS does.
//
// The other documented attribute members of the scope (foregroundColor, kern, ...) and `accessibility` are not
// defined: no analysed app has demanded them yet.

@_exported import Foundation
import AppKit

@available(macOS 12, *)
extension AttributeScopes {
    public var appKit: AppKitAttributes.Type { AppKitAttributes.self }

    public struct AppKitAttributes : AttributeScope {
        public let font: FontAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        public let foundation: AttributeScopes.FoundationAttributes
    }
}

@available(macOS 12, *)
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.AppKitAttributes, T>) -> T {
        return self[T.self]
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum FontAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSFont

        public static var name: String { "NSFont" }

        public static func encode(_ value: NSFont, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSFont {
            return try decodeArchived(NSFont.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum ParagraphStyleAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSParagraphStyle

        public static var name: String { "NSParagraphStyle" }

        public static func encode(_ value: NSParagraphStyle, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSParagraphStyle {
            return try decodeArchived(NSParagraphStyle.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.FontAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.ParagraphStyleAttribute : Sendable {}

private func encodeArchived(_ value: NSObject, to encoder: Encoder) throws {
    let data = try NSKeyedArchiver.archivedData(withRootObject: value, requiringSecureCoding: true)
    var container = encoder.singleValueContainer()
    try container.encode(data)
}

private func decodeArchived<T: NSObject & NSSecureCoding>(_ type: T.Type, from decoder: Decoder) throws -> T {
    let container = try decoder.singleValueContainer()
    let data = try container.decode(Data.self)
    guard let result = try NSKeyedUnarchiver.unarchivedObject(ofClass: type, from: data) else {
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unable to unarchive object, result was nil"))
    }
    return result
}
