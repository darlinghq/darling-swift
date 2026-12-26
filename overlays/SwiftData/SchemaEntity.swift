// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

extension Schema {
	/// An entity: the persisted shape of a model type.
	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	final public class Entity: Codable, Hashable, CustomDebugStringConvertible {
		final public var name: String
		final public var subentities: Set<Schema.Entity>
		final public var superentityName: String?
		// Weak: the parent holds its subentities, so a strong link back would keep both alive.
		private weak var superentityReference: Schema.Entity?
		final public var storedProperties: [any SchemaProperty]
		final public var inheritedProperties: [any SchemaProperty]
		final public var uniquenessConstraints: [[String]]
		@available(swift 5.9)
		@available(macOS 15, iOS 18, tvOS 18, watchOS 11, *)
		final public var indices: [[String]]

		// probe: P14 (whether setting the superentity fills inheritedProperties and the superentity's subentities)
		final public var superentity: Schema.Entity? {
			get { return superentityReference }
			set {
				superentityReference = newValue
				superentityName = newValue?.name
			}
		}

		final public var properties: [any SchemaProperty] {
			return inheritedProperties + storedProperties
		}

		final public var attributes: Set<Schema.Attribute> {
			get { return Set(properties.compactMap { $0 as? Schema.Attribute }) }
			set { replaceStored(Schema.Attribute.self, with: Array(newValue)) }
		}

		final public var relationships: Set<Schema.Relationship> {
			get { return Set(properties.compactMap { $0 as? Schema.Relationship }) }
			set { replaceStored(Schema.Relationship.self, with: Array(newValue)) }
		}

		final public var attributesByName: [String: Schema.Attribute] {
			get { return Dictionary(attributes.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first }) }
			set { replaceStored(Schema.Attribute.self, with: Array(newValue.values)) }
		}

		final public var relationshipsByName: [String: Schema.Relationship] {
			get { return Dictionary(relationships.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first }) }
			set { replaceStored(Schema.Relationship.self, with: Array(newValue.values)) }
		}

		final public var storedPropertiesByName: [String: any SchemaProperty] {
			get { return Dictionary(storedProperties.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first }) }
			set { storedProperties = newValue.values.sorted { $0.name < $1.name } }
		}

		final public var inheritedPropertiesByName: [String: any SchemaProperty] {
			get { return Dictionary(inheritedProperties.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first }) }
			set { inheritedProperties = newValue.values.sorted { $0.name < $1.name } }
		}

		private func replaceStored<P: SchemaProperty>(_ kind: P.Type, with properties: [P]) {
			storedProperties = storedProperties.filter { !($0 is P) } + properties.sorted { $0.name < $1.name }
		}

		public init(_ name: String) {
			self.name = name
			self.subentities = []
			self.storedProperties = []
			self.inheritedProperties = []
			self.uniquenessConstraints = []
			self.indices = []
		}

		public init(_ name: String, subentities: Schema.Entity..., properties: any SchemaProperty...) {
			self.name = name
			self.subentities = Set(subentities)
			self.storedProperties = []
			self.inheritedProperties = []
			self.uniquenessConstraints = []
			self.indices = []
			subentities.forEach { $0.superentity = self }
			adopt(properties)
		}

		public init(_ name: String, properties: any SchemaProperty...) {
			self.name = name
			self.subentities = []
			self.storedProperties = []
			self.inheritedProperties = []
			self.uniquenessConstraints = []
			self.indices = []
			adopt(properties)
		}

		/// A copy with its own attributes and relationships (they are classes, and a schema may edit them). The superentity
		/// link is kept and not copied: the copy points at the same parent.
		func copy() -> Schema.Entity {
			let entity = Schema.Entity(name)
			entity.storedProperties = storedProperties.map { cloneProperty($0) }
			entity.inheritedProperties = inheritedProperties.map { cloneProperty($0) }
			entity.uniquenessConstraints = uniquenessConstraints
			entity.indices = indices
			entity.superentity = superentity
			return entity
		}

		/// The names from the entity up its superentities. // probe: P19 (model inheritance, macOS 26)
		@_spi(SwiftDataPrivate)
		public static func cachedEntityNamesChain(for type: any PersistentModel.Type) -> [String] {
			var chain: [String] = []
			var current: Schema.Entity? = Schema.entity(describing: type)
			while let entity = current {
				chain.append(entity.name)
				current = entity.superentity
			}
			return chain
		}

		/// Attributes and relationships are stored; `#Unique` and `#Index` constraints become name lists.
		private func adopt(_ properties: [any SchemaProperty]) {
			for property in properties {
				if let constraint = property as? any NamedConstraint {
					if constraint.isIndex { indices += constraint.constraintNames } else { uniquenessConstraints += constraint.constraintNames }
				} else {
					storedProperties.append(property)
				}
			}
		}

		// probe: P10
		private enum CodingKeys: String, CodingKey {
			case name, superentityName, subentities, attributes, relationships, uniquenessConstraints, indices
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			self.name = try container.decode(String.self, forKey: .name)
			self.superentityName = try container.decodeIfPresent(String.self, forKey: .superentityName)
			self.subentities = try container.decode(Set<Schema.Entity>.self, forKey: .subentities)
			let attributes = try container.decode([Schema.DecodedAttribute].self, forKey: .attributes).map { $0.attribute }
			let relationships = try container.decode([Schema.Relationship].self, forKey: .relationships)
			self.storedProperties = attributes + relationships
			self.inheritedProperties = []
			self.uniquenessConstraints = try container.decode([[String]].self, forKey: .uniquenessConstraints)
			self.indices = try container.decode([[String]].self, forKey: .indices)
			subentities.forEach { $0.superentity = self }
		}

		final public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(name, forKey: .name)
			try container.encodeIfPresent(superentityName, forKey: .superentityName)
			try container.encode(subentities.sorted { $0.name < $1.name }, forKey: .subentities)
			try container.encode(storedProperties.compactMap { $0 as? Schema.Attribute }.sorted { $0.name < $1.name }, forKey: .attributes)
			try container.encode(storedProperties.compactMap { $0 as? Schema.Relationship }.sorted { $0.name < $1.name }, forKey: .relationships)
			try container.encode(uniquenessConstraints, forKey: .uniquenessConstraints)
			try container.encode(indices, forKey: .indices)
		}

		public static func == (lhs: Schema.Entity, rhs: Schema.Entity) -> Bool {
			return lhs.name == rhs.name && lhs.superentityName == rhs.superentityName
				&& Set(lhs.subentities.map { $0.name }) == Set(rhs.subentities.map { $0.name })
				&& lhs.attributes == rhs.attributes && lhs.relationships == rhs.relationships
				&& lhs.uniquenessConstraints == rhs.uniquenessConstraints && lhs.indices == rhs.indices
		}

		final public func hash(into hasher: inout Hasher) {
			// Only the name: a subentity's superentityName is set after it is put in the parent's set.
			hasher.combine(name)
		}

		// probe: P11
		final public var debugDescription: String {
			return "Entity(name: \(name), properties: \(properties.map { $0.name }))"
		}

		final public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}
}

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.Entity: @unchecked Sendable {}
