// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (TypeDisplayRepresentation, IntentDescription, IntentDialog).
// No Apple binary or private source was read.

import Foundation

/// How a type is named in the interface: its name, a plural format and synonyms.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct TypeDisplayRepresentation: ExpressibleByStringLiteral {
	public var name: LocalizedStringResource
	public var numericFormat: LocalizedStringResource?
	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public var synonyms: [LocalizedStringResource]

	public init(name: LocalizedStringResource, numericFormat: LocalizedStringResource? = nil) {
		self.name = name
		self.numericFormat = numericFormat
		self.synonyms = []
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(name: LocalizedStringResource, numericFormat: LocalizedStringResource? = nil, synonyms: [LocalizedStringResource] = []) {
		self.name = name
		self.numericFormat = numericFormat
		self.synonyms = synonyms
	}

	@_semantics("localization_key.init_literal")
	public init(stringLiteral value: String) {
		self.init(name: LocalizedStringResource(stringLiteral: value))
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension TypeDisplayRepresentation: @unchecked Sendable {}

/// What the system shows for an intent in a gallery of actions.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct IntentDescription: ExpressibleByStringLiteral {
	public var descriptionText: LocalizedStringResource
	public var categoryName: LocalizedStringResource?
	public var searchKeywords: [LocalizedStringResource]
	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public var resultValueName: LocalizedStringResource?

	public init(_ descriptionText: LocalizedStringResource, categoryName: LocalizedStringResource? = nil, searchKeywords: [LocalizedStringResource] = []) {
		self.descriptionText = descriptionText
		self.categoryName = categoryName
		self.searchKeywords = searchKeywords
		self.resultValueName = nil
	}

	@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
	public init(_ descriptionText: LocalizedStringResource, categoryName: LocalizedStringResource? = nil, searchKeywords: [LocalizedStringResource] = [], resultValueName: LocalizedStringResource?) {
		self.descriptionText = descriptionText
		self.categoryName = categoryName
		self.searchKeywords = searchKeywords
		self.resultValueName = resultValueName
	}

	@_semantics("localization_key.init_literal")
	public init(stringLiteral value: String) {
		self.init(LocalizedStringResource(stringLiteral: value))
	}
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension IntentDescription: Sendable {}

/// What an intent says when it finishes: a full sentence for a screen and an optional shorter one to speak.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct IntentDialog: ExpressibleByStringInterpolation, Sendable {
	// probe: P3 (what Siri speaks when only `full` is set, and whether a systemImageName without a supporting text is kept)
	let full: LocalizedStringResource
	let supporting: LocalizedStringResource?
	let systemImageName: String?

	public init(_ string: LocalizedStringResource) {
		self.init(storing: string, supporting: nil, systemImageName: nil)
	}

	public init(full: LocalizedStringResource, supporting: LocalizedStringResource) {
		self.init(storing: full, supporting: supporting, systemImageName: nil)
	}

	@available(macOS 14.2, iOS 17.2, watchOS 10.2, tvOS 17.2, *)
	public init(full: LocalizedStringResource, systemImageName: String) {
		self.init(storing: full, supporting: nil, systemImageName: systemImageName)
	}

	@available(macOS 14.2, iOS 17.2, watchOS 10.2, tvOS 17.2, *)
	public init(full: LocalizedStringResource, supporting: LocalizedStringResource, systemImageName: String) {
		self.init(storing: full, supporting: supporting, systemImageName: systemImageName)
	}

	private init(storing full: LocalizedStringResource, supporting: LocalizedStringResource?, systemImageName: String?) {
		self.full = full
		self.supporting = supporting
		self.systemImageName = systemImageName
	}

	@_semantics("localization_key.init_literal")
	public init(stringLiteral value: String) {
		self.init(LocalizedStringResource(stringLiteral: value))
	}

	@_semantics("localization_key.init_interpolation")
	public init(stringInterpolation: String.LocalizationValue.StringInterpolation) {
		self.init(LocalizedStringResource(String.LocalizationValue(stringInterpolation: stringInterpolation)))
	}
}
