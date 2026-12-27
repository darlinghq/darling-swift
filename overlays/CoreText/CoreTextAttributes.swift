// AttributeScopes.CoreTextAttributes with AttributedString.LineHeight and AttributedString.TextAlignment, for
// AttributedString.
//
// Provenance. The declarations (type names, nesting, cases, static members, conformances, Value types) are those of the
// CoreText.swiftinterface of the macOS 26.2 SDK. SwiftUICore binds the metadata accessors of AttributedString.LineHeight
// ($s10Foundation16AttributedStringV8CoreTextE10LineHeightVMa) and AttributedString.TextAlignment
// ($s10Foundation16AttributedStringV8CoreTextE0E9AlignmentOMa, TextAlignment with word substitution) through
// CoreText, so both types are defined in the module named CoreText, as macOS has them.
//
// Observed on macOS 26.1 (probe X27, cl-xcode-mac-requests.md): LineHeightAttribute.name is "CoreText.LineHeight" and
// TextAlignmentAttribute.name is "CoreText.TextAlignment"; both runBoundaries are .paragraph (an attribute set on the first
// character covers "a\n", not "b"); LineHeight encodes as {"baselineInterval":{"exact":{"points":20}}}, .multiple(factor: 1.5) as
// {"baselineInterval":{"multiple":{"factor":1.5}}} and .tight as {"baselineInterval":{"multiple":{"factor":1}}}, so .tight is
// stored as multiple(factor: 1) and equals it; TextAlignment encodes as the standard enum form {"center":{}}; the scope is not
// EncodingConfigurationProviding and has no properties (as in the interface); a default AttributedString encoding omits both.
//
// Also observed on macOS 26.7.3 (public API): .normal is multiple(factor: 1.2) and .loose is multiple(factor: 1.5), equal to and
// encoded like them; .variable encodes as {"baselineInterval":{"variable":{}}} and .leading(increase: 3) as
// {"baselineInterval":{"leading":{"increase":3}}}. The test that pins this is overlays/tests/coretext_attributes.swift.

@_exported import CoreText
@preconcurrency import Foundation

extension AttributedString {
	public struct LineHeight: Codable, Hashable, Sendable {
		private enum BaselineIntervalStorage: Codable, Hashable, Sendable {
			case variable
			case multiple(factor: CGFloat)
			case leading(increase: CGFloat)
			case exact(points: CGFloat)
		}

		private let baselineInterval: BaselineIntervalStorage

		private init(_ baselineInterval: BaselineIntervalStorage) {
			self.baselineInterval = baselineInterval
		}

		public static var variable: LineHeight { LineHeight(.variable) }
		public static var normal: LineHeight { LineHeight(.multiple(factor: 1.2)) }
		public static var tight: LineHeight { LineHeight(.multiple(factor: 1)) }
		public static var loose: LineHeight { LineHeight(.multiple(factor: 1.5)) }
		public static func multiple(factor: CGFloat) -> LineHeight { LineHeight(.multiple(factor: factor)) }
		public static func leading(increase: CGFloat) -> LineHeight { LineHeight(.leading(increase: increase)) }
		public static func exact(points: CGFloat) -> LineHeight { LineHeight(.exact(points: points)) }
	}

	public enum TextAlignment: CaseIterable, Codable, Hashable, Sendable {
		case left
		case center
		case right
	}
}

extension AttributedString.LineHeight {
	/// The distance between the baselines of two lines of a font of the size, or nil if the metrics of the font decide.
	@_spi(Darling)
	public func baselineDistance(pointSize: CGFloat) -> CGFloat? {
		switch baselineInterval {
		case .variable: nil
		case .multiple(let factor): pointSize * factor
		case .leading(let increase): pointSize + increase
		case .exact(let points): points
		}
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
		public static let name = "CoreText.LineHeight"
		public static let runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph
	}

	@frozen
	public enum TextAlignmentAttribute: CodableAttributedStringKey {
		public typealias Value = AttributedString.TextAlignment
		public static let name = "CoreText.TextAlignment"
		public static let runBoundaries: AttributedString.AttributeRunBoundaries? = .paragraph
	}
}

@available(*, unavailable)
extension AttributeScopes.CoreTextAttributes.LineHeightAttribute: Sendable {}

@available(*, unavailable)
extension AttributeScopes.CoreTextAttributes.TextAlignmentAttribute: Sendable {}
