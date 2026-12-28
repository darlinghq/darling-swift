// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A model type's persisted shape, and the versioned schemas a store migrates between.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol VersionedSchema: SendableMetatype {
	static var models: [any PersistentModel.Type] { get }
	static var versionIdentifier: Schema.Version { get }
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
final public class Schema: Codable, Hashable {
	// probe: P15 (the encoding version macOS 26 writes)
	public static let schemaEncodingVersion = Version(1, 0, 0)
	final public let encodingVersion: Schema.Version
	final public let version: Schema.Version
	final public let entities: [Schema.Entity]
	final public let entitiesByName: [String: Schema.Entity]

	public init() {
		self.encodingVersion = Schema.schemaEncodingVersion
		self.version = Version(1, 0, 0)
		self.entities = []
		self.entitiesByName = [:]
	}

	public init(_ entities: Schema.Entity..., version: Schema.Version = Version(1, 0, 0)) {
		self.encodingVersion = Schema.schemaEncodingVersion
		self.version = version
		self.entities = entities
		self.entitiesByName = Dictionary(entities.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
	}

	// A convenience initializer: Swift 6.3.3 emits no initializing entry point (`fc`) for it, so the two names the SDK's
	// .tbd lists for these two initializers are missing (a designated initializer would add vtable symbols the .tbd lacks).
	@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
	convenience public init(_ types: any PersistentModel.Type..., version: Schema.Version = Version(1, 0, 0)) {
		self.init(types, version: version)
	}

	public init(_ types: [any PersistentModel.Type], version: Schema.Version = Version(1, 0, 0)) {
		// A type reached only through a relationship belongs to the schema too, as on macOS (P51).
		var reached = types
		var seen = Set(types.map { ObjectIdentifier($0) })
		var next = 0
		while next < reached.count {
			for related in Schema.relatedTypes(of: reached[next]) where seen.insert(ObjectIdentifier(related)).inserted {
				reached.append(related)
			}
			next += 1
		}
		let entities = reached.map { Schema.entity(describing: $0) }
		self.encodingVersion = Schema.schemaEncodingVersion
		self.version = version
		self.entities = entities
		self.entitiesByName = Dictionary(entities.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
	}

	convenience public init(versionedSchema: any VersionedSchema.Type) {
		self.init(versionedSchema.models, version: versionedSchema.versionIdentifier)
	}

	@_spi(SwiftDataPrivate)
	public static func createSchema(versionedSchema: any VersionedSchema.Type) throws -> Schema {
		// probe: P18 (what createSchema throws for duplicate entity names or an empty model list)
		return Schema(versionedSchema: versionedSchema)
	}

	/// Forgets the entities built for model types; the next schema built from a type reads its metadata again.
	@_spi(SwiftDataPrivate)
	// The model type registry is kept: a type's name does not change, and clearing it would let a clashing type replace one.
	public static func purgeSchemaCaches() {
		entityCache.withLock { $0.removeAll() }
	}

	private static let entityCache = NSLock_Box<[ObjectIdentifier: Schema.Entity]>([:])

	/// The model types seen so far by entity name, so a fetched row can be made into the right class.
	private static let modelTypes = NSLock_Box<[String: any PersistentModel.Type]>([:])

	/// Records `type` under `name`; returns a different type that already claimed it.
	static func registerModelType(_ type: any PersistentModel.Type, as name: String) -> (any PersistentModel.Type)? {
		return modelTypes.withLock { types in
			if let existing = types[name], existing != type { return existing }
			types[name] = type
			return nil
		}
	}

	static func modelType(named entityName: String) -> (any PersistentModel.Type)? {
		return modelTypes.withLock { $0[entityName] }
	}

	// probe: P10
	private enum CodingKeys: String, CodingKey {
		case encodingVersion, version, entities
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		self.encodingVersion = try container.decode(Version.self, forKey: .encodingVersion)
		self.version = try container.decode(Version.self, forKey: .version)
		self.entities = try container.decode([Schema.Entity].self, forKey: .entities)
		self.entitiesByName = Dictionary(entities.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
	}

	final public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(encodingVersion, forKey: .encodingVersion)
		try container.encode(version, forKey: .version)
		try container.encode(entities, forKey: .entities)
	}

	public static func == (lhs: Schema, rhs: Schema) -> Bool {
		return lhs.version == rhs.version && Set(lhs.entities) == Set(rhs.entities)
	}

	final public func hash(into hasher: inout Hasher) {
		hasher.combine(version)
		hasher.combine(Set(entities))
	}

	// probe: P16 (the file format macOS writes: JSON or a property list)
	final public func save(to toURL: URL) throws {
		let encoder = JSONEncoder()
		encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
		try encoder.encode(self).write(to: toURL, options: .atomic)
	}

	public static func load(from fromURL: URL) throws -> Schema {
		return try JSONDecoder().decode(Schema.self, from: Data(contentsOf: fromURL))
	}

	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	final public func entity<T>(for type: T.Type) -> Schema.Entity? where T: PersistentModel {
		return entitiesByName[Schema.entityName(for: type)]
	}

	// probe: P17 (the entity name of a nested or generic model type)
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public static func entityName<T>(for type: T.Type) -> String where T: PersistentModel {
		return String(describing: type)
	}

	public struct Version: Codable, Comparable, CustomStringConvertible, Hashable {
		public let major: Int
		public let minor: Int
		public let patch: Int

		public init(_ major: Int, _ minor: Int, _ patch: Int) {
			self.major = major
			self.minor = minor
			self.patch = patch
		}

		@inlinable public static func == (lhs: Schema.Version, rhs: Schema.Version) -> Bool {
			!(lhs < rhs) && !(lhs > rhs)
		}

		public static func < (lhs: Schema.Version, rhs: Schema.Version) -> Bool {
			return (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
		}

		public var description: String {
			return "\(major).\(minor).\(patch)"
		}

		public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(major, forKey: .major)
			try container.encode(minor, forKey: .minor)
			try container.encode(patch, forKey: .patch)
		}

		public func hash(into hasher: inout Hasher) {
			hasher.combine(major)
			hasher.combine(minor)
			hasher.combine(patch)
		}

		public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			self.major = try container.decode(Int.self, forKey: .major)
			self.minor = try container.decode(Int.self, forKey: .minor)
			self.patch = try container.decode(Int.self, forKey: .patch)
		}

		private enum CodingKeys: String, CodingKey {
			case major, minor, patch
		}
	}

	/// One property of a model as the macros declare it.
	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	public struct PropertyMetadata {
		let name: String
		let keypath: AnyKeyPath
		let defaultValue: Any?
		let metadata: (any SchemaProperty)?

		public init(name: String, keypath: AnyKeyPath, defaultValue: Any? = nil, metadata: (any SchemaProperty)? = nil) {
			self.name = name
			self.keypath = keypath
			self.defaultValue = defaultValue
			self.metadata = metadata
		}
	}

	final public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}

}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Schema: CustomDebugStringConvertible {
	// probe: P11
	final public var debugDescription: String {
		return "Schema(version: \(version), entities: \(entities.map { $0.name }))"
	}
}

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema: Sendable {}
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.Version: Sendable {}

extension Schema {
	/// The entity a model type's metadata describes: each property becomes an attribute, or the relationship or constraint
	/// the metadata carries, with its name and value type read from the key path.
	static func entity(describing type: any PersistentModel.Type) -> Schema.Entity {
		if let cached = entityCache.withLock({ $0[ObjectIdentifier(type)] }) { return cached.copy() }
		let entity = describeUncached(type)
		if let other = registerModelType(type, as: entity.name) {
			preconditionFailure("SwiftData: \(type) and \(other) both have the entity name \(entity.name)")
		}
		entityCache.withLock { $0[ObjectIdentifier(type)] = entity }
		return entity.copy()
	}

	private static func describeUncached(_ type: any PersistentModel.Type) -> Schema.Entity {
		func describe<M: PersistentModel>(_ type: M.Type) -> Schema.Entity {
			var properties: [any SchemaProperty] = []
			for metadata in M.schemaMetadata {
				let valueType = Swift.type(of: metadata.keypath).valueType
				if let declared = metadata.metadata {
					if declared is any NamedConstraint {
						properties.append(declared)
						continue
					}
					// The model's metadata is shared by every schema built from it: edit a copy.
					var property = cloneProperty(declared)
					property.name = metadata.name
					if property.originalName.isEmpty { property.originalName = metadata.name }
					property.valueType = valueType
					if let attribute = property as? Schema.Attribute {
						attribute.defaultValue = metadata.defaultValue
						attribute.isOptional = isOptionalType(valueType)
					} else if let relationship = property as? Schema.Relationship {
						relationship.keypath = metadata.keypath
						relationship.destination = destinationName(valueType)
					}
					properties.append(property)
				} else if isModelType(valueType) {
					// No annotation: a model, a collection of models, or an optional of either is a relationship.
					let relationship = Schema.Relationship(originalName: metadata.name)
					relationship.name = metadata.name
					relationship.keypath = metadata.keypath
					relationship.valueType = valueType
					relationship.destination = destinationName(valueType)
					properties.append(relationship)
				} else {
					properties.append(Schema.Attribute(name: metadata.name, valueType: valueType, defaultValue: metadata.defaultValue))
				}
			}
			let entity = Schema.Entity(Schema.entityName(for: type))
			entity.storedProperties = properties.filter { !($0 is any NamedConstraint) }
			for case let constraint as any NamedConstraint in properties {
				if constraint.isIndex { entity.indices += constraint.constraintNames } else { entity.uniquenessConstraints += constraint.constraintNames }
			}
			return entity
		}
		return describe(type)
	}

	private static func isModelType(_ valueType: Any.Type) -> Bool {
		var type = valueType
		if let optional = type as? OptionalType.Type { type = optional.wrappedType }
		return type is any RelationshipCollection.Type || type is any PersistentModel.Type
	}

	/// The model types that the properties of `type` lead to.
	private static func relatedTypes(of type: any PersistentModel.Type) -> [any PersistentModel.Type] {
		func related<M: PersistentModel>(_ type: M.Type) -> [any PersistentModel.Type] {
			return M.schemaMetadata.compactMap { destinationType(Swift.type(of: $0.keypath).valueType) }
		}
		return related(type)
	}

	/// The model type of a to-one, an optional one, or a collection of models; nil for any other type.
	private static func destinationType(_ valueType: Any.Type) -> (any PersistentModel.Type)? {
		var type = valueType
		if let optional = type as? OptionalType.Type { type = optional.wrappedType }
		if let collection = type as? any RelationshipCollection.Type { return elementType(collection) }
		return type as? any PersistentModel.Type
	}

	private static func elementType<C: RelationshipCollection>(_ type: C.Type) -> any PersistentModel.Type {
		return C.PersistentElement.self
	}

	private static func destinationName(_ valueType: Any.Type) -> String {
		if let model = destinationType(valueType) { return name(of: model) }
		return String(describing: (valueType as? OptionalType.Type)?.wrappedType ?? valueType)
	}

	private static func name<M: PersistentModel>(of type: M.Type) -> String {
		return Schema.entityName(for: type)
	}
}

/// A value guarded by a lock.
final class NSLock_Box<Value>: @unchecked Sendable {
	private let lock = NSLock()
	private var value: Value
	init(_ value: Value) { self.value = value }
	func withLock<R>(_ body: (inout Value) throws -> R) rethrows -> R {
		lock.lock()
		defer { lock.unlock() }
		return try body(&value)
	}
}
