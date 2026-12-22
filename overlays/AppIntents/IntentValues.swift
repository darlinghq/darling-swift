// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (the _IntentValue conformances of the standard types). No Apple binary or private source was read.

import Foundation

// probe: P18 (the resolvers each standard type's default specification holds; Darling's are empty, so a parameter of one of
// these types resolves only the value it is given. The interface says Bool, Int, ... return an opaque specification, and
// BoolFromStringResolver, URLFromStringResolver and the others exist, so Apple's are probably not empty.)

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Bool: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Bool>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Int: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Int>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Double: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Double>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension String: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<String>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension URL: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<URL>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Date: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Date>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension DateComponents: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<DateComponents>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension AttributedString: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<AttributedString>() }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Measurement: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Measurement<UnitType>>() }
}

@available(macOS 15.2, iOS 18.2, watchOS 11.2, tvOS 18.2, visionOS 2.2, *)
extension Calendar.RecurrenceRule: _IntentValue {
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Calendar.RecurrenceRule>() }
}

/// A value with an order, so a parameter can be limited to a range.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol RangeComparableProperty: _IntentValue, Comparable {}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Int: RangeComparableProperty {}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Double: RangeComparableProperty {}
