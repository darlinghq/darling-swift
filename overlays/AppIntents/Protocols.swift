// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (the display protocols, EntityIdentifierConvertible, PersistentlyIdentifiable). No Apple binary or private
// source was read.

import Foundation

/// A type that says how one of its values is shown.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol InstanceDisplayRepresentable: CustomLocalizedStringResourceConvertible {
	var displayRepresentation: DisplayRepresentation { get }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension InstanceDisplayRepresentable {
	public var localizedStringResource: LocalizedStringResource { displayRepresentation.title }
}

/// An enumeration that says how each of its cases is shown.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol CaseDisplayRepresentable: CustomLocalizedStringResourceConvertible, CaseIterable, Hashable {
	static var caseDisplayRepresentations: [Self: DisplayRepresentation] { get }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension CaseDisplayRepresentable {
	// probe: P6 (the resource for a case missing from caseDisplayRepresentations; Darling names it by String(describing:))
	public var localizedStringResource: LocalizedStringResource {
		if let representation = Self.caseDisplayRepresentations[self] { return representation.title }
		return LocalizedStringResource(stringLiteral: String(describing: self))
	}
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension CaseDisplayRepresentable where Self: InstanceDisplayRepresentable {
	public var localizedStringResource: LocalizedStringResource { displayRepresentation.title }
}

/// A type that says how the type itself is named.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol TypeDisplayRepresentable {
	static var typeDisplayRepresentation: TypeDisplayRepresentation { get }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol DisplayRepresentable: InstanceDisplayRepresentable, TypeDisplayRepresentable {}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol StaticDisplayRepresentable: CaseDisplayRepresentable, TypeDisplayRepresentable {}

/// A type the system identifies by a stable name.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol PersistentlyIdentifiable {
	static var persistentIdentifier: String { get }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension PersistentlyIdentifiable {
	// probe: P7 (the identifier the system derives: Darling uses the module-qualified type name)
	public static var persistentIdentifier: String { _typeName(Self.self, qualified: true) }
}

/// An identifier that survives a round trip through a string.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol EntityIdentifierConvertible {
	var entityIdentifierString: String { get }
	static func entityIdentifier(for entityIdentifierString: String) -> Self?
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension String: EntityIdentifierConvertible {
	public var entityIdentifierString: String { self }
	public static func entityIdentifier(for entityIdentifierString: String) -> String? { entityIdentifierString }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension UUID: EntityIdentifierConvertible {
	public var entityIdentifierString: String { uuidString }
	public static func entityIdentifier(for entityIdentifierString: String) -> UUID? { UUID(uuidString: entityIdentifierString) }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Int: EntityIdentifierConvertible {
	public var entityIdentifierString: String { String(self) }
	public static func entityIdentifier(for entityIdentifierString: String) -> Int? { Int(entityIdentifierString) }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension Float: EntityIdentifierConvertible {
	public var entityIdentifierString: String { String(self) }
	public static func entityIdentifier(for entityIdentifierString: String) -> Float? { Float(entityIdentifierString) }
}
