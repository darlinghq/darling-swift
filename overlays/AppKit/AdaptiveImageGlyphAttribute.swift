// AttributeScopes.AppKitAttributes.AdaptiveImageGlyphAttribute and the conversions between AttributedString.AdaptiveImageGlyph
// (the CoreText overlay) and NSAdaptiveImageGlyph, as the AppKit.swiftinterface of the macOS 26.2 SDK declares them: a
// CodableAttributedStringKey and ObjectiveCConvertibleAttributedStringKey whose Value is AttributedString.AdaptiveImageGlyph and
// whose ObjectiveCValue is NSAdaptiveImageGlyph, plus `name`, `inheritedByAddedText` and `runBoundaries`.
//
// Observed on macOS 26.1: name is "CTAdaptiveImageProvider" and runBoundaries is .character("\u{FFFC}") (an attribute set on any
// other character is dropped) (probe X28); inheritedByAddedText is false: text appended through the character view after a
// U+FFFC that carries the attribute does not get it (probe X29). INFERRED, not observed: the conversions carry only
// the image content. On macOS NSAdaptiveImageGlyph derives contentIdentifier and contentDescription from the image content, and both
// are "" for content without glyph metadata (X28). Darling's AttributedString.AdaptiveImageGlyph stores both, but cocotron's
// NSAdaptiveImageGlyph (feat/nsadaptiveimageglyph) returns "" for any content, so a glyph with a non-empty identifier or description
// comes back from NSAdaptiveImageGlyph with them empty.
//
// Needs from darling-cocotron's AppKit headers: the class NSAdaptiveImageGlyph (NSObject, NSCopying, NSSecureCoding,
// CTAdaptiveImageProviding) with -initWithImageContent: and the readonly property imageContent, as in the macOS SDK's
// NSAdaptiveImageGlyph.h.

@_exported import Foundation
import AppKit
import CoreText

@available(macOS 15, *)
extension AttributeScopes.AppKitAttributes {
    @frozen
    public enum AdaptiveImageGlyphAttribute : CodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey, Sendable {
        public typealias Value = AttributedString.AdaptiveImageGlyph
        public typealias ObjectiveCValue = NSAdaptiveImageGlyph

        public static let name = "CTAdaptiveImageProvider"
        public static var inheritedByAddedText: Bool = false
        public static var runBoundaries: AttributedString.AttributeRunBoundaries? { .character("\u{FFFC}") }

        public static func objectiveCValue(for value: AttributedString.AdaptiveImageGlyph) throws -> NSAdaptiveImageGlyph {
            NSAdaptiveImageGlyph(value)
        }

        public static func value(for object: NSAdaptiveImageGlyph) throws -> AttributedString.AdaptiveImageGlyph {
            AttributedString.AdaptiveImageGlyph(object)
        }

        public static func encode(_ value: AttributedString.AdaptiveImageGlyph, to encoder: Encoder) throws {
            try value.encode(to: encoder)
        }

        public static func decode(from decoder: Decoder) throws -> AttributedString.AdaptiveImageGlyph {
            try AttributedString.AdaptiveImageGlyph(from: decoder)
        }
    }
}

@available(macOS 15, *)
extension AttributedString.AdaptiveImageGlyph {
    public init(_ nsAdaptiveImageGlyph: NSAdaptiveImageGlyph) {
        self.init(imageContent: nsAdaptiveImageGlyph.imageContent)
    }
}

@available(macOS 15, *)
extension NSAdaptiveImageGlyph {
    // The parameter label is spelled as the interface spells it.
    public convenience init(_ adaptiveImageGlypth: AttributedString.AdaptiveImageGlyph) {
        self.init(imageContent: adaptiveImageGlypth.imageContent)
    }
}
