// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// What a store file records of a schema (DESIGN-phase3.md section 4.1). Unlike `Schema`'s own coded form it holds no Swift
/// type names, so it still decodes after a model type was removed or renamed, which is when migration needs it.
struct StoredSchema: Codable, Equatable {
	struct Property: Codable, Equatable {
		enum Kind: String, Codable {
			case attribute
			case relationship
		}
		var name: String
		var kind: Kind
		var originalName: String
		/// The coarse class of an attribute's value (`storedTypeKey`); a relationship's is `ref`.
		var typeKey: String
		var isOptional: Bool
		var isUnique: Bool
		var defaultText: String?
		var destination: String?
		var isToMany: Bool?
		var deleteRule: String?
		var inverseName: String?
		var minimumModelCount: Int?
		var maximumModelCount: Int?
	}

	struct Entity: Codable, Equatable {
		var name: String
		var superentityName: String?
		var properties: [Property]
		var uniquenessConstraints: [[String]]
		var indices: [[String]]
	}

	var major: Int
	var minor: Int
	var patch: Int
	var entities: [Entity]

	init(_ schema: Schema) {
		major = schema.version.major
		minor = schema.version.minor
		patch = schema.version.patch
		entities = schema.entities.map { Entity(entity: $0) }.sorted { $0.name < $1.name }
	}

	var version: Schema.Version {
		return Schema.Version(major, minor, patch)
	}

	func encoded() throws -> Data {
		let encoder = JSONEncoder()
		encoder.outputFormatting = [.sortedKeys]
		return try encoder.encode(self)
	}

	static func decode(_ data: Data) throws -> StoredSchema {
		return try JSONDecoder().decode(StoredSchema.self, from: data)
	}
}

/// The coarse class of a value type: how DefaultStore stores it (design section 4.1).
func storedTypeKey(_ valueType: Any.Type) -> String {
	var type = valueType
	while let optional = type as? OptionalType.Type { type = optional.wrappedType }
	switch ObjectIdentifier(type) {
	case ObjectIdentifier(Bool.self): return "bool"
	case ObjectIdentifier(Int.self), ObjectIdentifier(Int8.self), ObjectIdentifier(Int16.self), ObjectIdentifier(Int32.self),
		ObjectIdentifier(Int64.self), ObjectIdentifier(UInt8.self), ObjectIdentifier(UInt16.self), ObjectIdentifier(UInt32.self):
		return "int"
	case ObjectIdentifier(Float.self), ObjectIdentifier(Double.self): return "double"
	case ObjectIdentifier(String.self): return "string"
	case ObjectIdentifier(Date.self): return "date"
	case ObjectIdentifier(Data.self): return "data"
	case ObjectIdentifier(UUID.self): return "uuid"
	case ObjectIdentifier(URL.self): return "url"
	case ObjectIdentifier(Decimal.self): return "decimal"
	// UInt and UInt64 can exceed Int64.max, and enums, Codable structs and collections have no scalar form: JSON.
	default: return "json"
	}
}

extension StoredSchema {
	/// What must be the same for rows written under one schema to be read under another: names, kinds, value classes,
	/// optionality, destinations, arity and uniqueness. Not the version, default texts (a date or UUID default differs at
	/// every launch), original names, delete rules, inverse names, count limits or indices.
	var readShape: [Entity] {
		return entities.map { entity in
			var shape = entity
			let unique = entity.uniquenessConstraints + entity.properties.filter { $0.isUnique }.map { [$0.name] }
			shape.uniquenessConstraints = Set(unique).sorted { $0.lexicographicallyPrecedes($1) }
			shape.indices = []
			shape.properties = entity.properties.map { property in
				var shape = property
				shape.originalName = ""
				shape.defaultText = nil
				shape.isUnique = false
				shape.deleteRule = nil
				shape.inverseName = nil
				shape.minimumModelCount = nil
				shape.maximumModelCount = nil
				return shape
			}
			return shape
		}
	}
}

extension StoredSchema.Entity {
	init(entity: Schema.Entity) {
		name = entity.name
		superentityName = entity.superentityName
		properties = entity.properties.compactMap { StoredSchema.Property(property: $0) }.sorted { $0.name < $1.name }
		uniquenessConstraints = entity.uniquenessConstraints
		indices = entity.indices
	}
}

extension StoredSchema.Property {
	init?(property: any SchemaProperty) {
		if let attribute = property as? Schema.Attribute {
			self.init(name: attribute.name, kind: .attribute, originalName: attribute.originalName,
				typeKey: storedTypeKey(attribute.valueType), isOptional: attribute.isOptional, isUnique: attribute.isUnique,
				defaultText: attribute.defaultValue.map { String(describing: $0) })
		} else if let relationship = property as? Schema.Relationship {
			self.init(name: relationship.name, kind: .relationship, originalName: relationship.originalName, typeKey: "ref",
				isOptional: isOptionalType(relationship.valueType), isUnique: relationship.isUnique,
				destination: relationship.destination, isToMany: !relationship.isToOneRelationship,
				deleteRule: relationship.deleteRule.rawValue, inverseName: relationship.inverseName,
				minimumModelCount: relationship.minimumModelCount, maximumModelCount: relationship.maximumModelCount)
		} else {
			return nil
		}
	}
}

/// How a stored schema relates to the one a container asks for.
enum SchemaCompatibility: Equatable {
	/// The same entities and properties (the version may differ).
	case equal
	/// The stored rows can be transformed without a plan: attributes and relationships added or removed, entities added or
	/// removed, attributes renamed through `originalName`, relationship rules changed.
	case lightweight
	/// Anything else; the reason names the first change found.
	case incompatible(String)
}

extension StoredSchema {
	/// How `requested` relates to `self`, the schema in the file. Type changes, required attributes with no default, changes
	/// of a relationship's destination or arity, new uniqueness constraints and superentity changes are incompatible.
	func compatibility(with requested: StoredSchema) -> SchemaCompatibility {
		if entities == requested.entities { return .equal }
		let stored = Dictionary(entities.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
		var changed = Set(stored.keys) != Set(requested.entities.map(\.name))
		for entity in requested.entities {
			guard let old = stored[entity.name] else { changed = true; continue }
			if old == entity { continue }
			changed = true
			if old.superentityName != entity.superentityName { return .incompatible("\(entity.name): the superentity changed") }
			for constraint in entity.uniquenessConstraints where !old.uniquenessConstraints.contains(constraint) {
				return .incompatible("\(entity.name): a new uniqueness constraint on \(constraint)")
			}
			let oldProperties = Dictionary(old.properties.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
			for property in entity.properties {
				var source = oldProperties[property.name]
				if source == nil, !property.originalName.isEmpty, property.originalName != property.name {
					source = oldProperties[property.originalName]
				}
				guard let before = source else {
					if property.kind == .attribute, !property.isOptional, property.defaultText == nil {
						return .incompatible("\(entity.name).\(property.name): a new required attribute has no default")
					}
					continue
				}
				if before.kind != property.kind { return .incompatible("\(entity.name).\(property.name): it changed between attribute and relationship") }
				if before.typeKey != property.typeKey { return .incompatible("\(entity.name).\(property.name): the type changed from \(before.typeKey) to \(property.typeKey)") }
				if property.kind == .relationship, before.destination != property.destination || before.isToMany != property.isToMany {
					return .incompatible("\(entity.name).\(property.name): the destination or arity changed")
				}
				if property.kind == .attribute, before.isOptional, !property.isOptional, property.defaultText == nil {
					return .incompatible("\(entity.name).\(property.name): it became required with no default")
				}
				if property.kind == .attribute, !before.isUnique, property.isUnique {
					return .incompatible("\(entity.name).\(property.name): it became unique")
				}
			}
		}
		return changed ? .lightweight : .equal
	}
}
