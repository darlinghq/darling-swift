// AttributeScopes.AppKitAttributes with its font, color and paragraph style attributes, for AttributedString.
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
// Colors: Apple's documentation lists ForegroundColorAttribute, BackgroundColorAttribute, UnderlineColorAttribute,
// StrikethroughColorAttribute and StrokeColorAttribute as @frozen enums conforming to AttributedStringKey,
// DecodableAttributedStringKey, EncodableAttributedStringKey and Sendable (macOS 12). It states no Value type or name,
// so both come from the public NSAttributedString.Key of the same name: Value is NSColor and name is that key's raw
// value. The keys encode and decode like the font and paragraph style keys (NSKeyedArchiver archive of the value,
// INFERRED from those two siblings, not observed for NSColor).
//
// UnderlineStyleAttribute: Value is NSUnderlineStyle and the name is NSAttributedString.Key.underlineStyle's raw value.
// The Objective-C value is the style's NSNumber. It encodes as that integer (observed on macOS 27.3: JSON
// ["hi",{"NSUnderline":9}] for a double underline, and it decodes back).
//
// The other documented attribute members of the scope (kern, ...) and `accessibility` are not defined: no analysed
// app has demanded them yet.

@_exported import Foundation
import AppKit

@available(macOS 12, *)
extension AttributeScopes {
    public var appKit: AppKitAttributes.Type { AppKitAttributes.self }

    public struct AppKitAttributes : AttributeScope {
        public let font: FontAttribute
        public let backgroundColor: BackgroundColorAttribute
        public let foregroundColor: ForegroundColorAttribute
        public let strikethroughColor: StrikethroughColorAttribute
        public let strokeColor: StrokeColorAttribute
        public let underlineColor: UnderlineColorAttribute
        public let underlineStyle: UnderlineStyleAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        @available(macOS 15, *)
        public let adaptiveImageGlyph: AdaptiveImageGlyphAttribute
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
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum ForegroundColorAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSColor

        public static var name: String { NSAttributedString.Key.foregroundColor.rawValue }

        public static func encode(_ value: NSColor, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSColor {
            return try decodeArchived(NSColor.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum BackgroundColorAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSColor

        public static var name: String { NSAttributedString.Key.backgroundColor.rawValue }

        public static func encode(_ value: NSColor, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSColor {
            return try decodeArchived(NSColor.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum StrikethroughColorAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSColor

        public static var name: String { NSAttributedString.Key.strikethroughColor.rawValue }

        public static func encode(_ value: NSColor, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSColor {
            return try decodeArchived(NSColor.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum StrokeColorAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSColor

        public static var name: String { NSAttributedString.Key.strokeColor.rawValue }

        public static func encode(_ value: NSColor, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSColor {
            return try decodeArchived(NSColor.self, from: decoder)
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum UnderlineColorAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey {
        public typealias Value = NSColor

        public static var name: String { NSAttributedString.Key.underlineColor.rawValue }

        public static func encode(_ value: NSColor, to encoder: Encoder) throws {
            try encodeArchived(value, to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> NSColor {
            return try decodeArchived(NSColor.self, from: decoder)
        }
    }
}

// An attribute's value has to be Hashable, which the imported option set is not by itself.
extension NSUnderlineStyle : Hashable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum UnderlineStyleAttribute : EncodableAttributedStringKey, DecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey {
        public typealias Value = NSUnderlineStyle
        public typealias ObjectiveCValue = NSNumber

        public static var name: String { NSAttributedString.Key.underlineStyle.rawValue }

        public static func encode(_ value: NSUnderlineStyle, to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(value.rawValue)
        }

        public static func decode(from decoder: Decoder) throws -> NSUnderlineStyle {
            return NSUnderlineStyle(rawValue: try decoder.singleValueContainer().decode(Int.self))
        }
    }
}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.UnderlineStyleAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.FontAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.ForegroundColorAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.BackgroundColorAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.StrikethroughColorAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.StrokeColorAttribute : Sendable {}

@available(macOS 12, *)
extension AttributeScopes.AppKitAttributes.UnderlineColorAttribute : Sendable {}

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
