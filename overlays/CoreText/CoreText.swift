// Partial CoreText overlay from Apple's public documentation: AttributedString.AdaptiveImageGlyph carries its image
// content, identifier, description and type, and CTAdaptiveImageGlyph (a class CoreText keeps private) converts from it. The
// content format is not documented, so identifier and description are always empty; see the comments below and the README.

// Re-export the CoreText Clang module; without it a Swift module named CoreText hides every C and Objective-C
// declaration behind it.
@_exported import CoreText
@preconcurrency import Foundation
import UniformTypeIdentifiers
package import _DarlingCoreTextShims

extension AttributedString {
	public struct AdaptiveImageGlyph: Hashable, Codable, Sendable {
		public let imageContent: Data
		public let contentIdentifier: String
		public let contentDescription: String

		// Observed on macOS 26.1 (probe X28, with a plain HEIC and 4 zero bytes, not a real adaptive glyph): the identifier and
		// the description are "", the initialiser neither fails nor traps, and the type is public.heic. INFERRED, never observed
		// for a real glyph: that the identifier and description are then not empty, and that the image content is kept (macOS
		// kept none of the non-glyph bytes; the glyph format is not documented, so no content is rejected here). Darling's
		// CTAdaptiveImageGlyph has no identifier or description accessors, so they stay "" until the format is known.
		public init(imageContent: Data) {
			self.imageContent = imageContent
			contentIdentifier = ""
			contentDescription = ""
		}

		public static var contentType: UTType { .heic }

		// Observed (X28): a keyed container with these keys in this order.
		private enum CodingKeys: String, CodingKey {
			case imageContent
			case contentIdentifier
			case contentDescription
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			imageContent = try container.decode(Data.self, forKey: .imageContent)
			contentIdentifier = try container.decode(String.self, forKey: .contentIdentifier)
			contentDescription = try container.decode(String.self, forKey: .contentDescription)
		}

		public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(imageContent, forKey: .imageContent)
			try container.encode(contentIdentifier, forKey: .contentIdentifier)
			try container.encode(contentDescription, forKey: .contentDescription)
		}

		// Not public API: exported for clients that bind the conversion by its mangled name.
		package init(_convertingFrom glyph: CTAdaptiveImageGlyph) {
			self.init(imageContent: glyph.imageContent)
		}
	}
}

extension CTAdaptiveImageGlyph {
	// Not public API: exported for clients that bind it by its mangled name and declare it themselves. Package access
	// keeps it out of clients' name lookup and keeps the shim module off their import path, while still exporting the
	// symbol.
	package static func _adaptiveImageGlyph(convertingFrom adaptiveImageGlyph: AttributedString.AdaptiveImageGlyph) -> CTAdaptiveImageGlyph {
		CTAdaptiveImageGlyph(imageContent: adaptiveImageGlyph.imageContent)
	}
}
