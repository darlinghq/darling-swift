// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (AppValue, AppEnum). No Apple binary or private source was read.

import Foundation

/// A type an intent can take as a parameter or return: it has a stable identifier and a display name.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol AppValue: PersistentlyIdentifiable, TypeDisplayRepresentable, _IntentValue, Sendable {}

/// An enumeration an intent can take as a parameter; each case is shown by `caseDisplayRepresentations`.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol AppEnum: AppValue, StaticDisplayRepresentable, RawRepresentable where Self.RawValue: LosslessStringConvertible {}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension AppEnum {
	// probe: P23 (the resolvers an enumeration's default specification holds; Darling's is empty)
	public static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Self>() }
}
