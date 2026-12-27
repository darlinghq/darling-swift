// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// The committed rows of a DefaultStore, by entity.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
struct SnapshotTable {
	/// The values one row claims under one uniqueness constraint.
	private struct UniqueKey: Hashable {
		let entity: String
		let names: [String]
		let values: [StoredValue]
	}

	private var rows: [String: [PersistentIdentifier: DefaultSnapshot]] = [:]
	/// The last primary key given out per entity. It outlives `removeAll`, so no identifier is used twice.
	private var lastKeys: [String: Int64] = [:]
	/// The uniqueness constraints of every entity of the schema, in the order they apply.
	private let constraints: [String: [[String]]]

	init(_ schema: Schema) throws {
		var constraints: [String: [[String]]] = [:]
		for entity in schema.entities {
			// A fetch of a parent would have to find its subclasses' rows (design R8).
			guard entity.superentityName == nil, entity.subentities.isEmpty else { throw DataStoreError.unsupportedFeature }
			var unique: [[String]] = []
			let declared = entity.uniquenessConstraints + entity.properties.filter { $0.isUnique }.map { [$0.name] }
			for names in declared where !unique.contains(names) { unique.append(names) }
			// Matching a relationship would need identifiers that this save has not assigned yet.
			guard unique.joined().allSatisfy({ entity.attributesByName[$0] != nil }) else { throw DataStoreError.unsupportedFeature }
			// Single attributes go first, by name (P37). guess: compound ones keep the order declared.
			constraints[entity.name] = unique.filter { $0.count == 1 }.sorted { $0[0] < $1[0] } + unique.filter { $0.count > 1 }
		}
		self.constraints = constraints
	}

	subscript(identifier: PersistentIdentifier) -> DefaultSnapshot? {
		get { return rows[identifier.entityName]?[identifier] }
		set { rows[identifier.entityName, default: [:]][identifier] = newValue }
	}

	mutating func removeAll() {
		rows = [:]
	}

	private func uniqueKey(_ names: [String], of snapshot: DefaultSnapshot) -> UniqueKey? {
		// A nil value matches no other row (P37).
		let values = names.compactMap { snapshot.values[$0] }.filter { $0 != .null }
		return values.count == names.count ? UniqueKey(entity: snapshot.persistentIdentifier.entityName, names: names, values: values) : nil
	}

	private func uniqueKeys(of snapshot: DefaultSnapshot) throws -> [UniqueKey] {
		guard let unique = constraints[snapshot.persistentIdentifier.entityName] else { throw SwiftDataError.unknownSchema }
		return unique.compactMap { uniqueKey($0, of: snapshot) }
	}

	/// The row holding each unique value.
	private func uniqueIndex() throws -> [UniqueKey: PersistentIdentifier] {
		var index: [UniqueKey: PersistentIdentifier] = [:]
		for row in rows.values.flatMap({ $0.values }) {
			for key in try uniqueKeys(of: row) {
				// guess: a merge that leaves two rows with one value was not measured
				guard index.updateValue(row.persistentIdentifier, forKey: key) == nil else { throw SwiftDataError.modelValidationFailure }
			}
		}
		return index
	}

	/// Merges each updated row that took a value another row keeps into that row, constraint by constraint (P37).
	/// Returns where each merged row went.
	private mutating func mergeDuplicates(previous: inout [PersistentIdentifier: DefaultSnapshot]) throws -> [PersistentIdentifier: PersistentIdentifier] {
		// What each row had before the request. A claim outlives its row's merge, so what moves onto it goes with it.
		var index: [UniqueKey: PersistentIdentifier] = [:]
		for row in rows.values.flatMap({ $0.values }) {
			var held = try uniqueKeys(of: row)
			if let old = previous[row.persistentIdentifier] { held = held.filter(Set(try uniqueKeys(of: old)).contains) }
			for key in held { index[key] = row.persistentIdentifier }
		}
		// What each updated row's own change set; a row merged into it does not overwrite that (P37).
		var own: [PersistentIdentifier: Set<String>] = [:]
		for (identifier, old) in previous {
			own[identifier] = Set((self[identifier]?.values ?? [:]).filter { old.values[$0.key] != $0.value }.keys)
		}
		var merged: [PersistentIdentifier: PersistentIdentifier] = [:]
		func survivor(_ identifier: PersistentIdentifier) -> PersistentIdentifier {
			var last = identifier
			while let next = merged[last] { last = next }
			return last
		}
		for (entity, unique) in constraints {
			for names in unique {
				// Of two rows updated to one new value the smaller primary key stays.
				for identifier in previous.keys.filter({ $0.entityName == entity }).sorted(by: { $0.integerKey! < $1.integerKey! }) {
					guard let row = self[identifier], let key = uniqueKey(names, of: row) else { continue }
					guard let owner = index[key], survivor(owner) != identifier else { index[key] = identifier; continue }
					if let holder = self[owner] {
						let result = holder.absorbing(row, before: previous[identifier], keeping: own[owner] ?? [])
						for stale in try uniqueKeys(of: holder) where uniqueKey(stale.names, of: result) != stale && index[stale] == owner { index[stale] = nil }
						// What the holder took on may make it a duplicate under a later constraint.
						if previous[owner] == nil { previous[owner] = holder }
						self[owner] = result
					} else if let holder = self[survivor(owner)] {
						// The owner was merged away itself: the to-many members still follow it. guess: the to-ones do not
						let members = row.values.filter { if case .refs = $0.value { return true }; return false }
						self[survivor(owner)] = holder.absorbing(DefaultSnapshot(persistentIdentifier: identifier, values: members), before: nil, keeping: [])
					}
					self[identifier] = nil
					merged[identifier] = owner
				}
			}
		}
		return Dictionary(uniqueKeysWithValues: merged.keys.map { ($0, survivor($0)) })
	}

	/// Applies deletes, then updates, then inserts. A row that would duplicate another under a uniqueness constraint merges into it.
	mutating func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>, storeIdentifier: String) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
		// Two objects with one identifier: taking the last would silently lose the other's changes.
		for snapshots in [request.updated, request.inserted] {
			guard Set(snapshots.map { $0.persistentIdentifier }).count == snapshots.count else { throw SwiftDataError.modelValidationFailure }
		}
		for snapshot in request.deleted { self[snapshot.persistentIdentifier] = nil }
		// probe: P57 (macOS skips an update of a row that no longer exists)
		var previous: [PersistentIdentifier: DefaultSnapshot] = [:]
		for snapshot in request.updated {
			guard let old = self[snapshot.persistentIdentifier] else { continue }
			previous[snapshot.persistentIdentifier] = old
			self[snapshot.persistentIdentifier] = snapshot
		}

		var remapped = try mergeDuplicates(previous: &previous)
		var holders = Set(remapped.values)
		var index = try uniqueIndex()
		for snapshot in request.inserted {
			let entity = snapshot.persistentIdentifier.entityName
			let keys = try uniqueKeys(of: snapshot)
			let matches = Set(keys.compactMap { index[$0] })
			// Unlike macOS, which leaves one row (P37): one insert cannot replace two.
			guard matches.count <= 1 else { throw SwiftDataError.modelValidationFailure }
			let identifier: PersistentIdentifier
			// Unlike macOS (P37), the inserted model takes the stored row's identifier, so its later changes are saved.
			if let match = matches.first, let old = self[match] {
				identifier = match
				holders.insert(match)
				for key in try uniqueKeys(of: old) { index[key] = nil }
				self[identifier] = old.absorbing(snapshot, before: nil, keeping: [])
			} else {
				let primaryKey = lastKeys[entity, default: 0] + 1
				lastKeys[entity] = primaryKey
				identifier = try PersistentIdentifier.identifier(for: storeIdentifier, entityName: entity, primaryKey: primaryKey)
				self[identifier] = snapshot.copy(persistentIdentifier: identifier)
			}
			remapped[snapshot.persistentIdentifier] = identifier
			for key in keys { index[key] = identifier }
		}

		try rewriteReferences(remapped, storeIdentifier: storeIdentifier)
		var reregister: [PersistentIdentifier: DefaultSnapshot] = [:]
		for identifier in holders { reregister[identifier] = self[identifier] }
		return DataStoreSaveChangesResult(for: storeIdentifier, remappedIdentifiers: remapped, snapshotsToReregister: reregister)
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
			DefaultSnapshot(persistentIdentifier: row.persistentIdentifier, values: row.values.mapValues { $0.mappingReferences(rewritten).withoutRepeats })
		} }
		// A temporary identifier left here is a model the request should have inserted.
		guard !leftover else { throw SwiftDataError.modelValidationFailure }
	}
}

extension DefaultSnapshot {
	/// This row after another was merged into it, as macOS does (P37). `before` is the other row before the update that
	/// made it a duplicate; nil for an insert, all of whose values are new. `keeping` names what this row's own update set.
	fileprivate func absorbing(_ other: DefaultSnapshot, before: DefaultSnapshot?, keeping own: Set<String>) -> DefaultSnapshot {
		var merged = values
		for (name, new) in other.values {
			switch (merged[name], new) {
			case (.refs(let kept)?, .refs(let added)): merged[name] = .refs(kept + added)
			// guess: a to-many the other row leaves nil adds nothing
			case (.refs?, .ref(nil)): break
			case (.ref(nil)?, .refs): merged[name] = new
			case _ where own.contains(name): break
			// Otherwise a to-one and a nil are taken even when the update left them alone, other values only when it set them.
			case (_, .ref), (_, .null): merged[name] = new
			default: if before?.values[name] != new { merged[name] = new }
			}
		}
		return DefaultSnapshot(persistentIdentifier: persistentIdentifier, values: merged)
	}
}

extension StoredValue {
	/// A to-many holds a model once, also when two rows became one.
	fileprivate var withoutRepeats: StoredValue {
		guard case .refs(let identifiers) = self else { return self }
		var seen: Set<PersistentIdentifier> = []
		return .refs(identifiers.filter { seen.insert($0).inserted })
	}
}
