// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A property of an entity: an attribute, a relationship, or a constraint over properties.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol SchemaProperty: Decodable, Encodable, Hashable {
	var name: String { get set }
	var originalName: String { get set }
	var valueType: any Any.Type { get set }
	var isAttribute: Bool { get }
	var isRelationship: Bool { get }
	var isTransient: Bool { get }
	var isOptional: Bool { get }
	var isUnique: Bool { get }
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension SchemaProperty {
	public var isAttribute: Bool { return false }
	// Schema.Relationship has no member of its own for this in the SDK's interface or .tbd, so the default answers for it.
	public var isRelationship: Bool { return self is Schema.Relationship }
	public var isTransient: Bool { return false }
	public var isOptional: Bool { return false }
}

protocol OptionalType {
	static var wrappedType: Any.Type { get }
}

extension Optional: OptionalType {
	static var wrappedType: Any.Type { return Wrapped.self }
}

/// How schema files and coded schemas spell a value type: the mangled name, because `_typeByName` cannot read back the
/// readable name of a generic type such as an array or an Optional.
// A private or local type encodes but cannot be read back; throwing here would break saving a schema that has one.
// probe: P8 (how macOS encodes a property's value type)
func encodedTypeName(_ type: Any.Type) throws -> String {
	guard let name = _mangledTypeName(type) else {
		throw EncodingError.invalidValue(type, .init(codingPath: [], debugDescription: "No mangled name for value type \(type)"))
	}
	return name
}


func isOptionalType(_ type: Any.Type) -> Bool {
	return type is OptionalType.Type
}

extension Schema {
	/// An attribute of an entity: a stored value of a property.
	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	public class Attribute: SchemaProperty, CustomDebugStringConvertible {
		public var name: String
		public var originalName: String
		public var options: [Schema.Attribute.Option]
		public var valueType: any Any.Type
		public var defaultValue: Any?
		public var isOptional: Bool
		public var hashModifier: String?

		@available(swift 5.9)
		@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
		public struct Option {
			enum Kind: Hashable {
				case unique
				case transformable(String)
				case externalStorage
				case allowsCloudEncryption
				case preserveValueOnDeletion
				case ephemeral
				case spotlight
			}
			let kind: Kind

			public static var unique: Schema.Attribute.Option { return Option(kind: .unique) }
			// transformable(by: ValueTransformer.Type) is not provided: Darling's Foundation has no NSValueTransformer.
			public static func transformable(by transformerName: String) -> Schema.Attribute.Option {
				return Option(kind: .transformable(transformerName))
			}
			public static var externalStorage: Schema.Attribute.Option { return Option(kind: .externalStorage) }
			public static var allowsCloudEncryption: Schema.Attribute.Option { return Option(kind: .allowsCloudEncryption) }
			public static var preserveValueOnDeletion: Schema.Attribute.Option { return Option(kind: .preserveValueOnDeletion) }
			public static var ephemeral: Schema.Attribute.Option { return Option(kind: .ephemeral) }
			public static var spotlight: Schema.Attribute.Option { return Option(kind: .spotlight) }
		}

		public init(_ options: Schema.Attribute.Option..., originalName: String? = nil, hashModifier: String? = nil) {
			self.name = ""
			self.originalName = originalName ?? ""
			self.options = options
			self.valueType = Any.self
			self.defaultValue = nil
			self.isOptional = false
			self.hashModifier = hashModifier
		}

		public init(name: String, originalName: String? = nil, options: [Schema.Attribute.Option] = [], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil) {
			self.name = name
			self.originalName = originalName ?? name
			self.options = options
			self.valueType = valueType
			self.defaultValue = defaultValue
			self.isOptional = isOptionalType(valueType)
			self.hashModifier = hashModifier
		}

		// probe: P10 (the keys macOS encodes an attribute with)
		private enum CodingKeys: String, CodingKey {
			case name, originalName, options, valueType, isOptional, hashModifier
		}

		required public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			self.name = try container.decode(String.self, forKey: .name)
			self.originalName = try container.decode(String.self, forKey: .originalName)
			self.options = try container.decode([Schema.Attribute.Option].self, forKey: .options)
			let typeName = try container.decode(String.self, forKey: .valueType)
			guard let type = _typeByName(typeName) else {
				throw DecodingError.dataCorruptedError(forKey: .valueType, in: container, debugDescription: "Unknown value type \(typeName)")
			}
			self.valueType = type
			self.defaultValue = nil
			self.isOptional = try container.decode(Bool.self, forKey: .isOptional)
			self.hashModifier = try container.decodeIfPresent(String.self, forKey: .hashModifier)
		}

		public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(name, forKey: .name)
			try container.encode(originalName, forKey: .originalName)
			try container.encode(options, forKey: .options)
			try container.encode(try encodedTypeName(valueType), forKey: .valueType)
			try container.encode(isOptional, forKey: .isOptional)
			try container.encodeIfPresent(hashModifier, forKey: .hashModifier)
		}

		public static func == (lhs: Schema.Attribute, rhs: Schema.Attribute) -> Bool {
			return lhs.name == rhs.name && lhs.originalName == rhs.originalName && lhs.options == rhs.options
				&& lhs.valueType == rhs.valueType && lhs.isOptional == rhs.isOptional && lhs.hashModifier == rhs.hashModifier
				// `!=`, Set and Dictionary use this `==` for composites too. // probe: P66
				&& (lhs as? Schema.CompositeAttribute)?.properties == (rhs as? Schema.CompositeAttribute)?.properties
		}

		public func hash(into hasher: inout Hasher) {
			hasher.combine(name)
			hasher.combine(originalName)
			hasher.combine(options)
			hasher.combine(ObjectIdentifier(valueType))
			hasher.combine(isOptional)
			hasher.combine(hashModifier)
		}

		public var isAttribute: Bool { return true }
		public var isRelationship: Bool { return false }
		// A property marked @Transient is left out of the schema, so an attribute in it is never transient.
		public var isTransient: Bool { return false }
		public var isUnique: Bool { return options.contains(.unique) }
		public var isTransformable: Bool {
			return options.contains { if case .transformable = $0.kind { return true } else { return false } }
		}

		// probe: P11 (the text macOS prints for an attribute)
		public var debugDescription: String {
			return "Attribute(name: \(name), valueType: \(valueType), options: \(options))"
		}

		public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}

	/// An attribute read from a schema: a composite one when it has parts, which decoding as `Attribute` would drop.
	struct DecodedAttribute: Decodable {
		let attribute: Schema.Attribute

		private enum Keys: String, CodingKey {
			case properties
		}

		init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: Keys.self)
			attribute = container.contains(.properties) ? try Schema.CompositeAttribute(from: decoder) : try Schema.Attribute(from: decoder)
		}
	}

	/// An attribute made of several attributes.
	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	final public class CompositeAttribute: Schema.Attribute {
		final public var properties: [Schema.Attribute]

		/// A composite attribute over `parts`, for copying one.
		private init(parts: [Schema.Attribute], name: String) {
			self.properties = parts
			super.init(name: name, valueType: Any.self)
		}

		override public init(name: String, originalName: String? = nil, options: [Schema.Attribute.Option] = [], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil) {
			self.properties = []
			super.init(name: name, originalName: originalName, options: options, valueType: valueType, defaultValue: defaultValue, hashModifier: hashModifier)
		}

		private enum CompositeKeys: String, CodingKey {
			case properties
		}

		required public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CompositeKeys.self)
			self.properties = try container.decode([Schema.DecodedAttribute].self, forKey: .properties).map { $0.attribute }
			try super.init(from: decoder)
		}

		override final public func encode(to encoder: any Encoder) throws {
			try super.encode(to: encoder)
			var container = encoder.container(keyedBy: CompositeKeys.self)
			try container.encode(properties, forKey: .properties)
		}

		@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
		public static func == (lhs: Schema.CompositeAttribute, rhs: Schema.CompositeAttribute) -> Bool {
			return (lhs as Schema.Attribute) == (rhs as Schema.Attribute)
		}

		override final public var debugDescription: String {
			return "CompositeAttribute(name: \(name), properties: \(properties.map { $0.name }))"
		}
	}
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Schema.Attribute.Option: Codable {
	// The keys of macOS's encoded data. It has none for ephemeral, so an option with nothing set is that one;
	// with several set, which macOS never writes, the first counts. // probe: P12
	private enum CodingKeys: String, CodingKey {
		case transformable = "_isTransformable", transformer = "_tranformableName"
		case unique = "_isUnique", externalStorage = "_storeExternally", cloudEncryption = "_allowsCloudEncryption"
		case preserveValue = "_tombstone", spotlight = "_spotlight"
	}

	private static var flags: [(CodingKeys, Kind)] {
		return [(.unique, .unique), (.externalStorage, .externalStorage), (.cloudEncryption, .allowsCloudEncryption),
			(.preserveValue, .preserveValueOnDeletion), (.spotlight, .spotlight)]
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		if try container.decode(Bool.self, forKey: .transformable) {
			self.kind = .transformable(try container.decode(String.self, forKey: .transformer))
		} else {
			self.kind = try Self.flags.first { try container.decode(Bool.self, forKey: $0.0) }?.1 ?? .ephemeral
		}
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		var transformer: String?
		if case .transformable(let name) = kind { transformer = name }
		try container.encode(transformer != nil, forKey: .transformable)
		try container.encode(transformer, forKey: .transformer) // macOS writes null, so not encodeIfPresent
		for (key, flag) in Self.flags { try container.encode(kind == flag, forKey: key) }
	}
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Schema.Attribute.Option: Hashable {
	public static func == (lhs: Schema.Attribute.Option, rhs: Schema.Attribute.Option) -> Bool {
		return lhs.kind == rhs.kind
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(kind)
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Schema.Attribute.Option: CustomDebugStringConvertible {
	// probe: P11
	public var debugDescription: String {
		if case .transformable(let name) = kind { return "transformable with \(String(describing: Optional(name)))" }
		return "\(kind)"
	}
}

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.Attribute: @unchecked Sendable {}
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.Attribute.Option: Sendable {}
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.CompositeAttribute: @unchecked Sendable {}

extension Schema.CompositeAttribute {
	fileprivate func cloneComposite() -> Schema.CompositeAttribute {
		let copy = Schema.CompositeAttribute(parts: properties.map { $0.cloneAttribute() }, name: name)
		copy.originalName = originalName
		copy.options = options
		copy.valueType = valueType
		copy.defaultValue = defaultValue
		copy.isOptional = isOptional
		copy.hashModifier = hashModifier
		return copy
	}
}

extension Schema.Attribute {
	fileprivate func cloneAttribute() -> Schema.Attribute {
		if let composite = self as? Schema.CompositeAttribute { return composite.cloneComposite() }
		return Schema.Attribute(name: name, originalName: originalName, options: options, valueType: valueType,
			defaultValue: defaultValue, hashModifier: hashModifier)
	}
}

/// A copy of an attribute or relationship; other properties (they are immutable names) are shared.
func cloneProperty(_ property: any SchemaProperty) -> any SchemaProperty {
	if let attribute = property as? Schema.Attribute {
		let copy = attribute.cloneAttribute()
		copy.isOptional = attribute.isOptional
		return copy
	}
	if let relationship = property as? Schema.Relationship {
		let copy = Schema.Relationship(deleteRule: relationship.deleteRule, minimumModelCount: relationship.minimumModelCount,
			maximumModelCount: relationship.maximumModelCount, originalName: relationship.originalName,
			inverse: relationship.inverseKeyPath, hashModifier: relationship.hashModifier)
		copy.name = relationship.name
		copy.keypath = relationship.keypath
		copy.options = relationship.options
		copy.valueType = relationship.valueType
		copy.destination = relationship.destination
		copy.inverseName = relationship.inverseName
		return copy
	}
	return property
}
