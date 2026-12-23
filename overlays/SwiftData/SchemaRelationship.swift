// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

extension Schema {
	/// A relationship from an entity to another entity.
	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	final public class Relationship: SchemaProperty, CustomDebugStringConvertible {
		final public var name: String
		final public var originalName: String
		final public var keypath: AnyKeyPath?
		final public var options: [Schema.Relationship.Option]
		final public var valueType: any Any.Type
		final public var destination: String
		final public var deleteRule: Schema.Relationship.DeleteRule
		final public var inverseName: String?
		final public var inverseKeyPath: AnyKeyPath?
		final public var minimumModelCount: Int?
		final public var maximumModelCount: Int?
		final public var hashModifier: String?

		final public var isToOneRelationship: Bool {
			return !(valueType is any RelationshipCollection.Type)
		}

		@available(swift 5.9)
		@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
		public enum DeleteRule: String, Codable {
			case noAction
			case nullify
			case cascade
			case deny
		}

		@available(swift 5.9)
		@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
		public struct Option: Codable, Hashable, CustomDebugStringConvertible {
			private let name: String

			public static var unique: Schema.Relationship.Option { return Option(name: "unique") }

			// probe: P11
			public var debugDescription: String { return name }

			public static func == (a: Schema.Relationship.Option, b: Schema.Relationship.Option) -> Bool {
				return a.name == b.name
			}

			// probe: P12
			public func encode(to encoder: any Encoder) throws {
				var container = encoder.singleValueContainer()
				try container.encode(name)
			}

			public func hash(into hasher: inout Hasher) {
				hasher.combine(name)
			}

			public var hashValue: Int {
				var hasher = Hasher()
				hash(into: &hasher)
				return hasher.finalize()
			}

			public init(from decoder: any Decoder) throws {
				let name = try decoder.singleValueContainer().decode(String.self)
				guard name == "unique" else {
					throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown option \(name)"))
				}
				self.name = name
			}

			private init(name: String) {
				self.name = name
			}
		}

		public init(_ options: Schema.Relationship.Option..., deleteRule: Schema.Relationship.DeleteRule = .nullify, minimumModelCount: Int? = 0, maximumModelCount: Int? = 0, originalName: String? = nil, inverse: AnyKeyPath? = nil, hashModifier: String? = nil) {
			self.name = ""
			self.originalName = originalName ?? ""
			self.keypath = nil
			self.options = options
			self.valueType = Any.self
			self.destination = ""
			self.deleteRule = deleteRule
			self.inverseName = nil
			self.inverseKeyPath = inverse
			self.minimumModelCount = minimumModelCount
			self.maximumModelCount = maximumModelCount
			self.hashModifier = hashModifier
		}

		// probe: P10
		private enum CodingKeys: String, CodingKey {
			case name, originalName, options, valueType, destination, deleteRule, inverseName
			case minimumModelCount, maximumModelCount, hashModifier
		}

		public init(from decoder: any Decoder) throws {
			let container = try decoder.container(keyedBy: CodingKeys.self)
			self.name = try container.decode(String.self, forKey: .name)
			self.originalName = try container.decode(String.self, forKey: .originalName)
			self.keypath = nil
			self.options = try container.decode([Schema.Relationship.Option].self, forKey: .options)
			let typeName = try container.decode(String.self, forKey: .valueType)
			guard let type = _typeByName(typeName) else {
				throw DecodingError.dataCorruptedError(forKey: .valueType, in: container, debugDescription: "Unknown value type \(typeName)")
			}
			self.valueType = type
			self.destination = try container.decode(String.self, forKey: .destination)
			self.deleteRule = try container.decode(Schema.Relationship.DeleteRule.self, forKey: .deleteRule)
			self.inverseName = try container.decodeIfPresent(String.self, forKey: .inverseName)
			self.inverseKeyPath = nil
			self.minimumModelCount = try container.decodeIfPresent(Int.self, forKey: .minimumModelCount)
			self.maximumModelCount = try container.decodeIfPresent(Int.self, forKey: .maximumModelCount)
			self.hashModifier = try container.decodeIfPresent(String.self, forKey: .hashModifier)
		}

		final public func encode(to encoder: any Encoder) throws {
			var container = encoder.container(keyedBy: CodingKeys.self)
			try container.encode(name, forKey: .name)
			try container.encode(originalName, forKey: .originalName)
			try container.encode(options, forKey: .options)
			try container.encode(try encodedTypeName(valueType), forKey: .valueType)
			try container.encode(destination, forKey: .destination)
			try container.encode(deleteRule, forKey: .deleteRule)
			try container.encodeIfPresent(inverseName, forKey: .inverseName)
			try container.encodeIfPresent(minimumModelCount, forKey: .minimumModelCount)
			try container.encodeIfPresent(maximumModelCount, forKey: .maximumModelCount)
			try container.encodeIfPresent(hashModifier, forKey: .hashModifier)
		}

		final public var isUnique: Bool { return options.contains(.unique) }
		final public var isAttribute: Bool { return false }
		final public var isTransient: Bool { return false }

		public static func == (lhs: Schema.Relationship, rhs: Schema.Relationship) -> Bool {
			return lhs.name == rhs.name && lhs.originalName == rhs.originalName && lhs.options == rhs.options
				&& lhs.valueType == rhs.valueType && lhs.destination == rhs.destination && lhs.deleteRule == rhs.deleteRule
				&& lhs.inverseName == rhs.inverseName && lhs.minimumModelCount == rhs.minimumModelCount
				&& lhs.maximumModelCount == rhs.maximumModelCount && lhs.hashModifier == rhs.hashModifier
		}

		final public func hash(into hasher: inout Hasher) {
			hasher.combine(name)
			hasher.combine(originalName)
			hasher.combine(options)
			hasher.combine(ObjectIdentifier(valueType))
			hasher.combine(destination)
			hasher.combine(deleteRule)
			hasher.combine(inverseName)
			hasher.combine(minimumModelCount)
			hasher.combine(maximumModelCount)
			hasher.combine(hashModifier)
		}

		// probe: P11
		final public var debugDescription: String {
			return "Relationship(name: \(name), destination: \(destination), deleteRule: \(deleteRule.rawValue))"
		}

		final public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}
}

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension Schema.Relationship: @unchecked Sendable {}
