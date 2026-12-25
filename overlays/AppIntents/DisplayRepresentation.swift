// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (DisplayRepresentation and its Image).
// No Apple binary or private source was read.

import Foundation

/// How one value of a type is shown: a title, a subtitle, an image and synonyms.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct DisplayRepresentation: ExpressibleByStringLiteral, Equatable {
	public var title: LocalizedStringResource
	public var subtitle: LocalizedStringResource?
	public var image: DisplayRepresentation.Image?
	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public var synonyms: [LocalizedStringResource]

	public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: DisplayRepresentation.Image? = nil) {
		self.title = title
		self.subtitle = subtitle
		self.image = image
		self.synonyms = []
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(title: LocalizedStringResource, subtitle: LocalizedStringResource? = nil, image: DisplayRepresentation.Image? = nil, synonyms: [LocalizedStringResource] = []) {
		self.title = title
		self.subtitle = subtitle
		self.image = image
		self.synonyms = synonyms
	}

	@_semantics("localization_key.init_literal")
	public init(stringLiteral value: String) {
		self.init(title: LocalizedStringResource(stringLiteral: value))
	}

	// probe: P4 (whether == compares synonyms, and whether two equal-looking resources with different bundles are equal)
	public static func == (a: DisplayRepresentation, b: DisplayRepresentation) -> Bool {
		return a.title == b.title && a.subtitle == b.subtitle && a.image == b.image && a.synonyms == b.synonyms
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension DisplayRepresentation: @unchecked Sendable {}

extension DisplayRepresentation {
	public struct Image: Equatable, @unchecked Sendable {
		fileprivate enum Source: Equatable, Codable {
			case named(String)
			case systemName(String)
			case data(Data)
			case url(URL, size: [Double])
		}

		fileprivate let source: Source
		fileprivate let isTemplate: Bool?
		fileprivate var displayStyle: DisplayStyle

		fileprivate init(_ source: Source, _ isTemplate: Bool?, _ displayStyle: DisplayStyle) {
			self.source = source
			self.isTemplate = isTemplate
			self.displayStyle = displayStyle
		}

		public init(named name: String, isTemplate: Bool? = nil) { self.init(.named(name), isTemplate, .default) }
		public init(systemName name: String, isTemplate: Bool? = nil) { self.init(.systemName(name), isTemplate, .default) }
		public init(data: Data, isTemplate: Bool? = nil) { self.init(.data(data), isTemplate, .default) }
		public init(url: URL, isTemplate: Bool? = nil) { self.init(.url(url, size: []), isTemplate, .default) }
		public init(url: URL, width: Double, height: Double, isTemplate: Bool? = nil) {
			self.init(.url(url, size: [width, height]), isTemplate, .default)
		}

		// probe: P5 (whether isTemplate nil and false are equal, and whether displayStyle takes part)
		public static func == (a: Image, b: Image) -> Bool {
			return a.source == b.source && a.isTemplate == b.isTemplate && a.displayStyle == b.displayStyle
		}
	}
}

extension DisplayRepresentation.Image {
	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public struct DisplayStyle: Equatable, Sendable {
		fileprivate let isCircular: Bool

		public static var circular: DisplayStyle { DisplayStyle(isCircular: true) }
		public static var `default`: DisplayStyle { DisplayStyle(isCircular: false) }
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(named name: String, isTemplate: Bool? = nil, displayStyle: DisplayStyle) {
		self.init(named: name, isTemplate: isTemplate)
		self.displayStyle = displayStyle
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(data: Data, isTemplate: Bool? = nil, displayStyle: DisplayStyle) {
		self.init(data: data, isTemplate: isTemplate)
		self.displayStyle = displayStyle
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(url: URL, isTemplate: Bool? = nil, displayStyle: DisplayStyle) {
		self.init(url: url, isTemplate: isTemplate)
		self.displayStyle = displayStyle
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(url: URL, width: Double, height: Double, isTemplate: Bool? = nil, displayStyle: DisplayStyle) {
		self.init(url: url, width: width, height: height, isTemplate: isTemplate)
		self.displayStyle = displayStyle
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension DisplayRepresentation.Image: Codable {
	// probe: P14 (the keys and shapes Apple writes; Darling writes source, isTemplate and isCircular)
	private enum CodingKeys: String, CodingKey {
		case source, isTemplate, isCircular
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		self.init(
			try container.decode(Source.self, forKey: .source),
			try container.decodeIfPresent(Bool.self, forKey: .isTemplate),
			try container.decode(Bool.self, forKey: .isCircular) ? .circular : .default)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(source, forKey: .source)
		try container.encodeIfPresent(isTemplate, forKey: .isTemplate)
		try container.encode(displayStyle.isCircular, forKey: .isCircular)
	}
}
