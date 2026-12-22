// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (the value, resolver and resolver-specification protocols). No Apple binary or private source was read.

import Foundation

/// A value an intent parameter or entity property can hold: it names the value type, the type left after unwrapping an
/// optional, and the resolvers the system tries to turn input into a value.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
@_alwaysEmitConformanceMetadata public protocol _IntentValue {
	associatedtype ValueType: _IntentValue = Self
	associatedtype UnwrappedType: _IntentValue = Self
	associatedtype Specification: ResolverSpecification
	static var defaultResolverSpecification: Specification { get }
}

/// Something that wraps a value and a title.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol AnyIntentValue: Sendable {
	associatedtype Value: _IntentValue, Sendable
	var isOptional: Bool { get }
	var title: LocalizedStringResource { get }
}

/// What a resolver is told about the parameter it resolves for.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct IntentParameterContext<Value>: AnyIntentValue, @unchecked Sendable where Value: _IntentValue, Value: Sendable {
	private let optional: Bool
	private let resourceTitle: LocalizedStringResource

	init(isOptional: Bool, title: LocalizedStringResource) {
		self.optional = isOptional
		self.resourceTitle = title
	}

	public var isOptional: Bool { optional }
	public var title: LocalizedStringResource { resourceTitle }
}

/// Turns an input into a value of the output type, or reports that it cannot.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
@_alwaysEmitConformanceMetadata public protocol Resolver: Hashable, Sendable {
	associatedtype Input: _IntentValue
	// The interface names IntentParameterContext<Output> in resolve(from:context:), whose Value must be Sendable.
	associatedtype Output: _IntentValue, Sendable
	func resolve(from input: Input, context: IntentParameterContext<Output>) async throws -> Output?
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Resolver {
	public typealias Context = IntentParameterContext
}

/// The ordered resolvers a parameter tries.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol ResolverSpecification: Hashable, Sendable, Sequence where Self.Element == any Resolver {
	associatedtype Output: _IntentValue
}

/// A specification with no resolvers.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public struct EmptyResolverSpecification<Value>: ResolverSpecification where Value: _IntentValue {
	public typealias Output = Value

	public init() {}

	public func makeIterator() -> IndexingIterator<[any Resolver]> { [any Resolver]().makeIterator() }

	public static func == (a: EmptyResolverSpecification<Value>, b: EmptyResolverSpecification<Value>) -> Bool { true }

	public func hash(into hasher: inout Hasher) {}
}

/// A value that stands for a sequence of values.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol _SequenceIntentValue: _IntentValue {
	associatedtype UnderlyingSequence: Collection
	var sequence: UnderlyingSequence { get }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension _SequenceIntentValue where Self: Collection {
	public var sequence: Self { self }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Optional: _IntentValue where Wrapped: _IntentValue {
	public typealias ValueType = Wrapped.ValueType
	public typealias UnwrappedType = Wrapped.UnwrappedType
	public typealias Specification = Wrapped.UnwrappedType.Specification

	public static var defaultResolverSpecification: Wrapped.UnwrappedType.Specification {
		Wrapped.UnwrappedType.defaultResolverSpecification
	}
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Array: _IntentValue, _SequenceIntentValue where Element: _IntentValue {
	public typealias ValueType = Element
	public typealias UnwrappedType = Array<Element>
	public typealias Specification = EmptyResolverSpecification<Array<Element>>
	public typealias UnderlyingSequence = Array<Element>

	public static var defaultResolverSpecification: EmptyResolverSpecification<Array<Element>> { EmptyResolverSpecification() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Set: _IntentValue, _SequenceIntentValue where Element: _IntentValue {
	public typealias ValueType = Element
	public typealias UnwrappedType = Set<Element>
	public typealias UnderlyingSequence = Set<Element>

	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Set<Element>>() }
}
