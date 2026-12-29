// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (ModelContext). No Apple binary or private source was read.

import Foundation

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension ModelContext {
	public enum NotificationKey: String {
		case queryGeneration
		case invalidatedAllIdentifiers
		case insertedIdentifiers
		case updatedIdentifiers
		case deletedIdentifiers
	}

	func post(_ name: Notification.Name, _ identifiers: [NotificationKey: [PersistentIdentifier]] = [:]) {
		let info = Dictionary(uniqueKeysWithValues: identifiers.map { ($0.key.rawValue, $0.value) })
		NotificationCenter.default.post(name: name, object: self, userInfo: info.isEmpty ? nil : info)
	}

	/// DESIGN-phase3.md section 7.2. Nothing reaches a store before every request is made. Stores save in the order of
	/// their names; one that throws leaves its models and the later ones pending, and what earlier ones saved stays saved.
	func savePendingChanges() throws {
		// A save asked for by an observer of this one is part of it.
		guard !state.isSaving else { return }
		guard #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) else { throw SwiftDataError.loadIssueModelContainer }
		var done: [NotificationKey: [PersistentIdentifier]] = [:]
		// Declared first, so it runs last: a didSave observer may save again.
		defer { if !done.isEmpty { post(ModelContext.didSave, done) } }
		state.isSaving = true
		defer { state.isSaving = false }
		// A dropped insert is not a pending change, but its delete rules may make some.
		if !state.dropped.isEmpty { processPendingChanges() }
		guard hasChanges else { return }
		post(ModelContext.willSave)

		var attached: Set<PersistentIdentifier> = []
		// Bounded, and low since the inserts can double each round: a snapshot type may report a new backing data every time.
		for _ in 0..<10 {
			processPendingChanges()
			// probe: P38 (the error macOS gives)
			guard state.violations.isEmpty else { throw SwiftDataError.modelValidationFailure }
			var related: [PersistentIdentifier: any BackingData] = [:]
			let writes = try pendingByStore().map { part in
				func prepare<Store: DataStore>(_ store: Store) throws -> () throws -> Void {
					return try write(part, to: store, related: &related) { done.merge($0) { $0 + $1 } }
				}
				return try prepare(part.store)
			}
			if !attach(related, &attached) {
				for write in writes { try write() }
				return
			}
		}
		throw DataStoreError.unsupportedFeature
	}

	/// Inserts the models no context holds that a snapshot reported, each identifier once; false when there is none.
	private func attach(_ related: [PersistentIdentifier: any BackingData], _ attached: inout Set<PersistentIdentifier>) -> Bool {
		func attach<Backing: BackingData>(_ backing: Backing) -> Bool {
			guard let hosted = backing as? any AttachableBacking, hosted.host == nil,
				backing.persistentModelID?.storeIdentifier == nil else { return false }
			add(Backing.Model(backingData: backing))
			return true
		}
		var found = false
		for (identifier, backing) in related where attached.insert(identifier).inserted {
			if attach(backing) { found = true }
		}
		return found
	}
}

private typealias Pending = [(identifier: PersistentIdentifier, model: any PersistentModel)]

/// The pending models of one store.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
private struct Part {
	let store: any DataStore
	var inserted: Pending = []
	var changed: Pending = []
	var deleted: Pending = []
	/// What to write for a changed model the store gave a row of: that row with this context's changes.
	var rebased: [PersistentIdentifier: [String: StoredValue]] = [:]
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
private func snapshot<Snapshot: DataStoreSnapshot, Model: PersistentModel>(of model: Model,
	_ related: inout [PersistentIdentifier: any BackingData]) -> Snapshot {
	return Snapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
}

/// A to-many as this context changed it: what it added and removed since its baseline, done to the list of the row.
private func rebased(_ mine: StoredValue, from base: StoredValue?, onto row: StoredValue?) -> StoredValue {
	guard case .refs(let local) = mine, case .refs(let current)? = row else { return mine }
	var before: [PersistentIdentifier] = []
	if case .refs(let identifiers)? = base { before = identifiers }
	// Nobody else touched it, so this context's order stands.
	guard current != before else { return mine }
	let removed = Set(before).subtracting(local), known = Set(before).union(current)
	return .refs(current.filter { !removed.contains($0) } + local.filter { !known.contains($0) })
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension ModelContext {
	private func storeIdentifier(of identifier: PersistentIdentifier) -> String? {
		return identifier.storeIdentifier ?? container.store(for: identifier.entityName)?.identifier
	}

	/// The pending models by store, each checked, so that building a snapshot of one cannot fail.
	private func pendingByStore() throws -> [Part] {
		var parts: [String: Part] = [:]
		func collect(_ models: [(key: PersistentIdentifier, value: any PersistentModel)], into list: WritableKeyPath<Part, Pending>) throws {
			for (identifier, model) in models {
				// guess: the error for a container that was invalidated
				guard let name = storeIdentifier(of: identifier), let store = container.datastoresByIdentifier[name] else {
					throw SwiftDataError.loadIssueModelContainer
				}
				parts[name, default: Part(store: store)][keyPath: list].append((identifier, model))
			}
		}
		// Inserts in the order they were made: of two with one unique value the later one's values stay (P37).
		try collect(state.inserted.sorted { state.sequence[$0.key]! < state.sequence[$1.key]! }, into: \.inserted)
		try collect(Array(state.changed), into: \.changed)
		try collect(Array(state.deleted), into: \.deleted)
		var ordered = parts.values.sorted { $0.store.configuration.name < $1.store.configuration.name }
		for index in ordered.indices {
			func rebase<Store: DataStore>(_ store: Store) throws -> [PersistentIdentifier: [String: StoredValue]] {
				return try rebasedChanges(ordered[index], on: store)
			}
			ordered[index].rebased = try rebase(ordered[index].store)
			let part = ordered[index]
			for (identifier, model) in part.inserted + part.changed {
				try check(model, writing: part.rebased[identifier], in: part.store.identifier)
			}
			for (_, model) in part.deleted { _ = try attachable(model).snapshotValues() }
		}
		return ordered
	}

	/// A store replaces whole rows, so what a changed model did not set is taken from the row as it is now. The models keep
	/// their baselines until the save succeeds.
	// probe: P57 (macOS may report a conflict instead). Models that are not saved here keep what they read before (S16).
	private func rebasedChanges<Store: DataStore>(_ part: Part, on store: Store) throws -> [PersistentIdentifier: [String: StoredValue]] {
		guard !part.changed.isEmpty else { return [:] }
		let rows = try store.cachedSnapshots(for: part.changed.map { $0.identifier }, editingState: editingState)
		var result: [PersistentIdentifier: [String: StoredValue]] = [:]
		for (identifier, model) in part.changed {
			guard let row = rows[identifier] as? DefaultSnapshot else { continue }
			let backing = attachable(model)
			let mine = try backing.snapshotValues()
			var values = mine.merging(row.values) { $1 }
			for name in backing.changed {
				if let value = mine[name] { values[name] = rebased(value, from: backing.baseline[name], onto: row.values[name]) }
			}
			result[identifier] = values
		}
		return result
	}

	/// Refuses what a store cannot keep: a reference into another store, and a required to-one that was never given.
	private func check(_ model: any PersistentModel, writing row: [String: StoredValue]?, in store: String) throws {
		let backing = attachable(model)
		let values = try row ?? backing.snapshotValues()
		for value in values.values {
			var foreign = false
			_ = value.mappingReferences { identifier in
				if storeIdentifier(of: identifier) != store { foreign = true }
				return identifier
			}
			// probe: P69 (macOS ends the process)
			guard !foreign else { throw SwiftDataError.modelValidationFailure }
		}
		// Those with an inverse are among the violations; an emptied one in a stored row stays as it is (P69).
		let isInserted = state.inserted[model.persistentModelID] != nil
		for (relationship, _) in relationshipPairs[backing.entityName] ?? [] {
			guard relationship.isToOneRelationship, !isOptionalType(relationship.valueType),
				isInserted || backing.changed.contains(relationship.name) else { continue }
			// guess: macOS was not asked about one without an inverse
			guard values[relationship.name] != .ref(nil) else { throw SwiftDataError.modelValidationFailure }
			if case .ref(let target?) = values[relationship.name], state.deleted[target] != nil {
				throw SwiftDataError.modelValidationFailure
			}
		}
	}

	/// Builds the request for one store now; the result saves it and takes its models out of the pending sets.
	private func write<Store: DataStore>(_ part: Part, to store: Store, related: inout [PersistentIdentifier: any BackingData],
		report: @escaping ([NotificationKey: [PersistentIdentifier]]) -> Void) throws -> () throws -> Void {
		var written: [(identifier: PersistentIdentifier, model: any PersistentModel, values: [String: StoredValue])] = []
		var inserted: [Store.Snapshot] = [], updated: [Store.Snapshot] = [], deleted: [Store.Snapshot] = []
		var unused: [PersistentIdentifier: any BackingData] = [:]
		for (_, model) in part.inserted {
			inserted.append(snapshot(of: model, &related))
		}
		for (identifier, model) in part.changed {
			// A row was only taken from a store whose snapshots are DefaultSnapshot.
			if let values = part.rebased[identifier] {
				updated.append(DefaultSnapshot(persistentIdentifier: identifier, values: values) as! Store.Snapshot)
			} else {
				updated.append(snapshot(of: model, &related))
			}
		}
		for (_, model) in part.deleted {
			deleted.append(snapshot(of: model, &unused))
		}
		for (identifier, model) in part.inserted + part.changed {
			let backing = attachable(model)
			// From here on, what is set is not in the request.
			backing.touched = []
			// Checked by pendingByStore, so it does not throw here.
			written.append((identifier, model, try part.rebased[identifier] ?? backing.snapshotValues()))
		}
		let request = DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: deleted, editingState: editingState)
		return {
			let result = try store.save(request)
			let remapped = result.remappedIdentifiers
			// Its model would be left with a temporary identifier and no pending change.
			guard part.inserted.allSatisfy({ remapped[$0.identifier]?.storeIdentifier != nil }) else {
				throw SwiftDataError.modelValidationFailure
			}
			var rows = result.snapshotsToReregister.compactMapValues { $0 as? DefaultSnapshot }
			// Read back: the store drops references to rows that are gone. The save is made, so an error here is no error of it.
			let saved = written.map { remapped[$0.identifier] ?? $0.identifier } + Array(rows.keys)
			let cached = (try? store.cachedSnapshots(for: saved, editingState: self.editingState)) ?? [:]
			rows.merge(cached.compactMapValues { $0 as? DefaultSnapshot }) { $1 }
			var edited: [PersistentIdentifier] = []
			for (identifier, model, values) in written {
				let backing = attachable(model)
				let row = remapped[identifier] ?? identifier
				if !backing.touched.isEmpty { edited.append(row) }
				// With no row to read a relationship back from, the objects it was given stay.
				backing.saved(values, keepingRelated: cached[row] == nil, pending: backing.touched)
			}
			let deletedIDs = Set(part.deleted.map { $0.identifier })
			self.settle(part, remapped, deleted: deletedIDs)
			self.follow(remapped, deleted: deletedIDs)
			for (identifier, row) in rows {
				if let model = self.state.model(identifier) { attachable(model).baseline.merge(row.values) { $1 } }
			}
			// Set while the store was saving.
			for identifier in edited {
				if let model = self.state.model(identifier) { self.noteChange(model) }
			}
			func identifiers(_ entries: Pending) -> [PersistentIdentifier] {
				return Array(Set(entries.map { remapped[$0.identifier] ?? $0.identifier }))
			}
			report([.insertedIdentifiers: identifiers(part.inserted), .updatedIdentifiers: identifiers(part.changed),
				.deletedIdentifiers: identifiers(part.deleted)])
		}
	}

	/// Takes saved models out of the pending sets and gives each the identifier of the row it now is.
	private func settle(_ part: Part, _ remapped: [PersistentIdentifier: PersistentIdentifier],
		deleted: Set<PersistentIdentifier>) {
		for (identifier, model) in part.deleted {
			state.deleted[identifier] = nil
			state.registered[identifier] = nil
			state.aliases[identifier] = nil
			// Inserted again it is a new row, without stale dirty caches or references to the rows that went.
			attachable(model).markGone(dropping: deleted)
		}
		for (identifier, model) in part.inserted + part.changed {
			state.inserted[identifier] = nil
			state.changed[identifier] = nil
			state.sequence[identifier] = nil
			guard let row = remapped[identifier], row != identifier else { continue }
			state.registered[identifier] = nil
			let prior = state.aliases.removeValue(forKey: identifier)?.compactMap(\.model) ?? []
			// probe: P37. An upsert or merge can leave two objects for one row: the registered one stays, and the other
			// works on its backing data, so that nothing set through either is lost.
			if let registered = state.model(row), registered !== model {
				share(model, with: registered, for: row, prior: prior)
			} else {
				attachable(model).persistentModelID = row
				state.registered[row] = ContextState.WeakModel(model: model)
				if !prior.isEmpty {
					var list = (state.aliases[row] ?? []).filter { $0.model != nil }
					list.append(contentsOf: prior.map { ContextState.WeakModel(model: $0) })
					state.aliases[row] = list
				}
			}
		}
	}

	private func share<Model: PersistentModel>(_ model: Model, with registered: any PersistentModel,
		for row: PersistentIdentifier, prior: [any PersistentModel]) {
		guard let registered = registered as? Model else {
			preconditionFailure("SwiftData: a \(Model.self) cannot share the row of a \(type(of: registered))")
		}
		// Also where the store gives no row to read the registered one's values from, or model had mid-save edits.
		attachable(registered).absorb(attachable(model))
		model.persistentBackingData = registered.persistentBackingData
		var list = (state.aliases[row] ?? []).filter { $0.model != nil }
		list.append(ContextState.WeakModel(model: model))
		for other in prior where other !== registered {
			guard let alias = other as? Model else {
				preconditionFailure("SwiftData: a \(type(of: other)) cannot share the row of a \(Model.self)")
			}
			alias.persistentBackingData = registered.persistentBackingData
			list.append(ContextState.WeakModel(model: alias))
		}
		state.aliases[row] = list
	}

	/// What the store did to references, done to what the registered models have stored.
	private func follow(_ remapped: [PersistentIdentifier: PersistentIdentifier], deleted: Set<PersistentIdentifier>) {
		for identifier in state.registered.keys {
			guard let model = state.model(identifier) else { continue }
			let backing = attachable(model)
			backing.baseline = backing.baseline.mapValues { value in
				value.mappingReferences { deleted.contains($0) ? nil : remapped[$0] ?? $0 }.withoutRepeats
			}
		}
	}
}
