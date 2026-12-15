// AttributeScopes.CoreTextAttributes with AttributedString.LineHeight and AttributedString.TextAlignment, for
// AttributedString.
//
// Provenance. The declarations (type names, nesting, cases, static members, conformances, Value types) are those of the
// CoreText.swiftinterface of the macOS 26.2 SDK. SwiftUICore binds the metadata accessors of AttributedString.LineHeight
// ($s10Foundation16AttributedStringV8CoreTextE10LineHeightVMa) and AttributedString.TextAlignment
// ($s10Foundation16AttributedStringV8CoreTextE0E9AlignmentOMa, TextAlignment with word substitution) through
// CoreText, so both types are defined in the module named CoreText, as macOS has them.
//
// INFERRED, not observed (no public source gives them): the attribute names, the run boundaries (.paragraph, the
// paragraph-level attributes of the interface's neighbours), what each LineHeight value measures beyond its documented
// name, and the Codable representation of both types. LineHeight stores its kind and the one CGFloat that .multiple,
// .leading and .exact take. The scope has no properties and no AttributeScope conformance, as in the interface; the keys
// are reached by their types (SwiftUI's own scope carries the lineHeight and alignment properties).

@_exported import CoreText
@preconcurrency import Foundation

extension AttributedString {
	public struct LineHeight: Codable, Hashable, Sendable {
		private enum Kind: Codable, Hashable, Sendable {
			case variable
			case normal
			case tight
			case loose
			case multiple(CGFloat)
			case leading(CGFloat)
			case exact(CGFloat)
		}

		private let kind: Kind

		private init(_ kind: Kind) {
			self.kind = kind
		}

		public static var variable: LineHeight { LineHeight(.variable) }
		public static var normal: LineHeight { LineHeight(.normal) }
		public static var tight: LineHeight { LineHeight(.tight) }
		public static var loose: LineHeight { LineHeight(.loose) }
		public static func multiple(factor: CGFloat) -> LineHeight { LineHeight(.multiple(factor)) }
		public static func leading(increase: CGFloat) -> LineHeight { LineHeight(.leading(increase)) }
		public static func exact(points: CGFloat) -> LineHeight { LineHeight(.exact(points)) }
	}

	public enum TextAlignment: CaseIterable, Codable, Hashable, Sendable {
		case left
		case center
		case right
	}
}

extension AttributeScopes {
	public struct CoreTextAttributes {
	}
}

@available(*, unavailable)
extension AttributeScopes.CoreTextAttributes: Sendable {}

extension AttributeScopes.CoreTextAttributes {
	@frozen
	public enum LineHeightAttribute: AttributedStringKey {
		public typealias Value = AttributedString.LineHeight
		public static let name = "LineHeight"
		public static let runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph
	}

	@frozen
	public enum TextAlignmentAttribute: CodableAttributedStringKey {
		public typealias Value = AttributedString.TextAlignment
		public static let name = "TextAlignment"
		public static let runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph
	}
}

@available(*, unavailable)
extension AttributeScopes.CoreTextAttributes.LineHeightAttribute: Sendable {}

@available(*, unavailable)
extension AttributeScopes.CoreTextAttributes.TextAlignmentAttribute: Sendable {}
