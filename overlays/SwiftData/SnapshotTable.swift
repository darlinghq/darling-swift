// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// The committed rows of a DefaultStore, by entity.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
struct SnapshotTable {
	private var rows: [String: [PersistentIdentifier: DefaultSnapshot]] = [:]
	/// The last primary key given out per entity. It outlives `removeAll`, so no identifier is used twice.
	private var lastKeys: [String: Int64] = [:]
	private let entityNames: Set<String>

	init(_ schema: Schema) throws {
		for entity in schema.entities {
			// A fetch of a parent would have to find its subclasses' rows (design R8).
			guard entity.superentityName == nil, entity.subentities.isEmpty else { throw DataStoreError.unsupportedFeature }
			// Not enforced yet, and accepting one would keep duplicates.
			guard entity.uniquenessConstraints.isEmpty, !entity.properties.contains(where: { $0.isUnique }) else {
				throw DataStoreError.unsupportedFeature
			}
		}
		entityNames = Set(schema.entities.map { $0.name })
	}

	subscript(identifier: PersistentIdentifier) -> DefaultSnapshot? {
		get { return rows[identifier.entityName]?[identifier] }
		set { rows[identifier.entityName, default: [:]][identifier] = newValue }
	}

	mutating func removeAll() {
		rows = [:]
	}

	/// Applies deletes, then updates, then inserts.
	mutating func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>, storeIdentifier: String) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
		// Two objects with one identifier: taking the last would silently lose the other's changes.
		for snapshots in [request.updated, request.inserted] {
			guard Set(snapshots.map { $0.persistentIdentifier }).count == snapshots.count else { throw SwiftDataError.modelValidationFailure }
		}
		for snapshot in request.deleted { self[snapshot.persistentIdentifier] = nil }
		// probe: P57 (macOS skips an update of a row that no longer exists)
		for snapshot in request.updated where self[snapshot.persistentIdentifier] != nil {
			self[snapshot.persistentIdentifier] = snapshot
		}

		var remapped: [PersistentIdentifier: PersistentIdentifier] = [:]
		for snapshot in request.inserted {
			let entity = snapshot.persistentIdentifier.entityName
			guard entityNames.contains(entity) else { throw SwiftDataError.unknownSchema }
			let primaryKey = lastKeys[entity, default: 0] + 1
			lastKeys[entity] = primaryKey
			let identifier = try PersistentIdentifier.identifier(for: storeIdentifier, entityName: entity, primaryKey: primaryKey)
			remapped[snapshot.persistentIdentifier] = identifier
			self[identifier] = snapshot.copy(persistentIdentifier: identifier)
		}

		try rewriteReferences(remapped, storeIdentifier: storeIdentifier)
		return DataStoreSaveChangesResult(for: storeIdentifier, remappedIdentifiers: remapped)
	}

	/// Replaces remapped identifiers in every row, and drops references to rows of this store that do not exist.
	private mutating func rewriteReferences(_ remapped: [PersistentIdentifier: PersistentIdentifier], storeIdentifier: String) throws {
		let current = self
		var leftover = false
		func rewritten(_ old: PersistentIdentifier) -> PersistentIdentifier? {
			let new = remapped[old] ?? old
			if new.storeIdentifier == nil { leftover = true }
			return new.storeIdentifier == storeIdentifier && current[new] == nil ? nil : new
		}
		rows = rows.mapValues { $0.mapValues { row in
			DefaultSnapshot(persistentIdentifier: row.persistentIdentifier, values: row.values.mapValues { $0.mappingReferences(rewritten) })
		} }
		// A temporary identifier left here is a model the request should have inserted.
		guard !leftover else { throw SwiftDataError.modelValidationFailure }
	}
}
