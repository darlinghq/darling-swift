// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (PersistentIdentifier). No Apple binary or private source was read.

import Foundation

/// The identity of a persistent model: the store that holds it, its entity and its primary key.
@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
public struct PersistentIdentifier: Hashable, Identifiable, Equatable, Comparable, Codable, Sendable {
	public let id: PersistentIdentifier.ID

	public var entityName: String {
		return id.entityName
	}

	public var storeIdentifier: String? {
		return id.storeIdentifier
	}

	/// The key of an identifier DefaultStore made, to be compared as a number.
	var integerKey: Int64? {
		return Int64(id.primaryKey)
	}

	// probe: P2 (the keys and value shapes macOS encodes an identifier with)
	private enum CodingKeys: String, CodingKey {
		case storeIdentifier
		case entityName
		case primaryKeyType
		case primaryKey
	}

	private init(id: ID) {
		self.id = id
	}

	/// The identifier of a model no store has saved: it has no store identifier and a key made here.
	// probe: P6 (the shape of the temporary identifier macOS gives an unsaved model)
	static func temporary(entityName: String) -> PersistentIdentifier {
		return PersistentIdentifier(id: ID(
			storeIdentifier: nil, entityName: entityName,
			primaryKeyType: String(reflecting: UUID.self), primaryKey: UUID().uuidString))
	}

	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		self.id = ID(
			storeIdentifier: try container.decodeIfPresent(String.self, forKey: .storeIdentifier),
			entityName: try container.decode(String.self, forKey: .entityName),
			primaryKeyType: try container.decode(String.self, forKey: .primaryKeyType),
			primaryKey: try container.decode(String.self, forKey: .primaryKey))
	}

	public static func == (lhs: PersistentIdentifier, rhs: PersistentIdentifier) -> Bool {
		return lhs.id == rhs.id
	}

	// probe: P3 (the order macOS gives identifiers of different entities, stores and key types)
	public static func < (lhs: PersistentIdentifier, rhs: PersistentIdentifier) -> Bool {
		let l = lhs.id, r = rhs.id
		if l.entityName != r.entityName { return l.entityName < r.entityName }
		let ls = l.storeIdentifier ?? "", rs = r.storeIdentifier ?? ""
		if ls != rs { return ls < rs }
		if l.primaryKeyType != r.primaryKeyType { return l.primaryKeyType < r.primaryKeyType }
		return l.primaryKey < r.primaryKey
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(id)
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encodeIfPresent(id.storeIdentifier, forKey: .storeIdentifier)
		try container.encode(id.entityName, forKey: .entityName)
		try container.encode(id.primaryKeyType, forKey: .primaryKeyType)
		try container.encode(id.primaryKey, forKey: .primaryKey)
	}

	public struct ID: Hashable, Equatable, Sendable {
		fileprivate let storeIdentifier: String?
		fileprivate let entityName: String
		fileprivate let primaryKeyType: String
		fileprivate let primaryKey: String

		public func hash(into hasher: inout Hasher) {
			hasher.combine(storeIdentifier)
			hasher.combine(entityName)
			hasher.combine(primaryKeyType)
			hasher.combine(primaryKey)
		}

		public static func == (lhs: PersistentIdentifier.ID, rhs: PersistentIdentifier.ID) -> Bool {
			return lhs.storeIdentifier == rhs.storeIdentifier && lhs.entityName == rhs.entityName
				&& lhs.primaryKeyType == rhs.primaryKeyType && lhs.primaryKey == rhs.primaryKey
		}

		public var hashValue: Int {
			var hasher = Hasher()
			hash(into: &hasher)
			return hasher.finalize()
		}
	}

	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 10, visionOS 2, *)
	public static func identifier<T>(for storeIdentifier: String, entityName: String, primaryKey: T) throws -> PersistentIdentifier
	where T: Comparable, T: CustomStringConvertible, T: Decodable, T: Encodable, T: Hashable {
		// probe: P4 (whether macOS throws for an empty store or entity name, and which error)
		return PersistentIdentifier(id: ID(
			storeIdentifier: storeIdentifier, entityName: entityName,
			primaryKeyType: String(reflecting: T.self), primaryKey: primaryKey.description))
	}

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}
