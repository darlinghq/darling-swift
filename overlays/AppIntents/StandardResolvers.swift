// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (the standard resolvers). No Apple binary or private source was read.

import Foundation

/// Reads a Boolean from text.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct BoolFromStringResolver: Resolver {
	public typealias Input = String
	public typealias Output = Bool

	init() {}

	// probe: P19 (the words and locales Apple accepts; Darling: true, yes, 1 and false, no, 0, ignoring case, else nil)
	public func resolve(from input: String, context: IntentParameterContext<Bool>) async throws -> Bool? {
		switch input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
		case "true", "yes", "1": return true
		case "false", "no", "0": return false
		default: return nil
		}
	}

	public static func == (a: BoolFromStringResolver, b: BoolFromStringResolver) -> Bool { true }
	public func hash(into hasher: inout Hasher) {}
}

/// Reads a URL from text.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct URLFromStringResolver: Resolver {
	public typealias Input = String
	public typealias Output = URL

	init() {}

	public func resolve(from input: String, context: IntentParameterContext<URL>) async throws -> URL? { URL(string: input) }

	public static func == (a: URLFromStringResolver, b: URLFromStringResolver) -> Bool { true }
	public func hash(into hasher: inout Hasher) {}
}

/// Wraps text as an attributed string.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct AttributedStringFromStringResolver: Resolver {
	public typealias Input = String
	public typealias Output = AttributedString

	init() {}

	public func resolve(from input: String, context: IntentParameterContext<AttributedString>) async throws -> AttributedString? {
		AttributedString(input)
	}

	public static func == (a: AttributedStringFromStringResolver, b: AttributedStringFromStringResolver) -> Bool { true }
	public func hash(into hasher: inout Hasher) {}
}

/// Writes an integer as text.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct StringFromIntResolver<Input, Output>: Resolver where Input: _IntentValue, Output: _IntentValue, Output.ValueType == String {
	init() {}

	// probe: P20 (the text Apple writes for an integer or double: locale, grouping, and the digits of a double; Darling: the
	// plain description)
	public func resolve(from input: Input, context: IntentParameterContext<Output>) async throws -> Output? {
		String(describing: input) as? Output
	}

	public static func == (a: StringFromIntResolver<Input, Output>, b: StringFromIntResolver<Input, Output>) -> Bool { true }
	public func hash(into hasher: inout Hasher) {}
}

/// Writes a double as text.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct StringFromDoubleResolver: Resolver {
	public typealias Input = Double
	public typealias Output = String

	init() {}

	public func resolve(from input: Double, context: IntentParameterContext<String>) async throws -> String? { String(input) }

	public static func == (a: StringFromDoubleResolver, b: StringFromDoubleResolver) -> Bool { true }
	public func hash(into hasher: inout Hasher) {}
}
