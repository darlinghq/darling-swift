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
		guard hasChanges, !state.isSaving else { return }
		guard #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) else { throw SwiftDataError.loadIssueModelContainer }
		var done: [NotificationKey: [PersistentIdentifier]] = [:]
		// Declared first, so it runs last: a didSave observer may save again.
		defer { if !done.isEmpty { post(ModelContext.didSave, done) } }
		state.isSaving = true
		defer { state.isSaving = false }
		post(ModelContext.willSave)

		var writes: [() throws -> Void] = []
		var related: [PersistentIdentifier: any BackingData] = [:]
		repeat {
			processPendingChanges()
			// probe: P38 (the error macOS gives)
			guard state.violations.isEmpty else { throw SwiftDataError.modelValidationFailure }
			related = [:]
			writes = try pendingByStore().map { part in
				func prepare<Store: DataStore>(_ store: Store) -> () throws -> Void {
					return write(part, to: store, related: &related) { done.merge($0) { $0 + $1 } }
				}
				return prepare(part.store)
			}
		} while attach(related)
		for write in writes { try write() }
	}

	/// Inserts the models no context holds that a snapshot reported; false when there is none.
	private func attach(_ related: [PersistentIdentifier: any BackingData]) -> Bool {
		func attach<Backing: BackingData>(_ backing: Backing) -> Bool {
			guard let hosted = backing as? any AttachableBacking, hosted.host == nil,
				backing.persistentModelID?.storeIdentifier == nil else { return false }
			add(Backing.Model(backingData: backing))
			return true
		}
		// Every one of them, not only up to the first.
		return related.values.map { attach($0) }.contains(true)
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
private func snapshot<Snapshot: DataStoreSnapshot, Model: PersistentModel>(of model: Model,
	_ related: inout [PersistentIdentifier: any BackingData]) -> Snapshot {
	return Snapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
}

/// The pending models of one store.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
private struct Part {
	let store: any DataStore
	var inserted: [(identifier: PersistentIdentifier, model: any PersistentModel)] = []
	var changed: [(identifier: PersistentIdentifier, model: any PersistentModel)] = []
	var deleted: [(identifier: PersistentIdentifier, model: any PersistentModel)] = []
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
		func collect(_ models: [PersistentIdentifier: any PersistentModel],
			into list: WritableKeyPath<Part, [(identifier: PersistentIdentifier, model: any PersistentModel)]>) throws {
			for (identifier, model) in models {
				// guess: the error for a container that was invalidated
				guard let name = storeIdentifier(of: identifier), let store = container.datastoresByIdentifier[name] else {
					throw SwiftDataError.loadIssueModelContainer
				}
				parts[name, default: Part(store: store)][keyPath: list].append((identifier, model))
			}
		}
		try collect(state.inserted, into: \.inserted)
		try collect(state.changed, into: \.changed)
		try collect(state.deleted, into: \.deleted)
		let ordered = parts.values.sorted { $0.store.configuration.name < $1.store.configuration.name }
		for part in ordered {
			func rebase<Store: DataStore>(_ store: Store) throws {
				try rebaseChanged(part, on: store)
			}
			try rebase(part.store)
			for (_, model) in part.inserted + part.changed { try check(model, in: part.store.identifier) }
			for (_, model) in part.deleted { _ = try attachable(model).snapshotValues() }
		}
		return ordered
	}

	/// A store replaces whole rows, so what a changed model did not set is taken from the row as it is now.
	// probe: P57 (macOS may report a conflict instead). Models that are not saved here keep what they read before (S16).
	private func rebaseChanged<Store: DataStore>(_ part: Part, on store: Store) throws {
		guard !part.changed.isEmpty else { return }
		let rows = try store.cachedSnapshots(for: part.changed.map { $0.identifier }, editingState: editingState)
		for (identifier, model) in part.changed {
			guard let row = rows[identifier] as? DefaultSnapshot else { continue }
			attachable(model).baseline.merge(row.values) { $1 }
		}
	}

	/// Refuses what a store cannot keep: a reference into another store, and a required to-one that was never given.
	private func check(_ model: any PersistentModel, in store: String) throws {
		let backing = attachable(model)
		let values = try backing.snapshotValues()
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
		}
	}

	/// Builds the request for one store now; the result saves it and takes its models out of the pending sets.
	private func write<Store: DataStore>(_ part: Part, to store: Store, related: inout [PersistentIdentifier: any BackingData],
		report: @escaping ([NotificationKey: [PersistentIdentifier]]) -> Void) -> () throws -> Void {
		var values: [(model: any PersistentModel, written: [String: StoredValue])] = []
		var inserted: [Store.Snapshot] = [], updated: [Store.Snapshot] = [], deleted: [Store.Snapshot] = []
		var unused: [PersistentIdentifier: any BackingData] = [:]
		for (_, model) in part.inserted {
			inserted.append(snapshot(of: model, &related))
		}
		for (_, model) in part.changed {
			updated.append(snapshot(of: model, &related))
		}
		for (_, model) in part.deleted {
			deleted.append(snapshot(of: model, &unused))
		}
		for (_, model) in part.inserted + part.changed {
			// Checked by pendingByStore, so it does not throw here.
			values.append((model, try! attachable(model).snapshotValues()))
		}
		let request = DataStoreSaveChangesRequest(inserted: inserted, updated: updated, deleted: deleted, editingState: editingState)
		return {
			let result = try store.save(request)
			let remapped = result.remappedIdentifiers
			self.settle(part, remapped)
			// With no row to read a relationship back from, the objects it was given stay.
			for (model, written) in values { attachable(model).saved(written, keepingRelated: !(store is DefaultStore)) }
			self.follow(remapped, deleted: Set(part.deleted.map { $0.identifier }))
			for (identifier, row) in result.snapshotsToReregister {
				if let model = self.state.model(identifier), let row = row as? DefaultSnapshot { attachable(model).baseline.merge(row.values) { $1 } }
			}
			func identifiers(_ entries: [(identifier: PersistentIdentifier, model: any PersistentModel)]) -> [PersistentIdentifier] {
				return Array(Set(entries.map { remapped[$0.identifier] ?? $0.identifier }))
			}
			report([.insertedIdentifiers: identifiers(part.inserted), .updatedIdentifiers: identifiers(part.changed),
				.deletedIdentifiers: identifiers(part.deleted)])
		}
	}

	/// Takes saved models out of the pending sets and gives each the identifier of the row it now is.
	private func settle(_ part: Part, _ remapped: [PersistentIdentifier: PersistentIdentifier]) {
		for (identifier, model) in part.deleted {
			state.deleted[identifier] = nil
			state.registered[identifier] = nil
			attachable(model).host = nil
		}
		for (identifier, model) in part.inserted + part.changed {
			state.inserted[identifier] = nil
			state.changed[identifier] = nil
			guard let row = remapped[identifier], row != identifier else { continue }
			let backing = attachable(model)
			backing.persistentModelID = row
			state.registered[identifier] = nil
			// probe: P37. An upsert or merge can leave two objects for one row: the one just saved takes it, and the other
			// is then as one whose context is gone.
			if let other = state.model(row), other !== model { attachable(other).host = nil }
			state.registered[row] = ContextState.WeakModel(model: model)
		}
	}

	/// What the store did to references, done to what the registered models have stored.
	private func follow(_ remapped: [PersistentIdentifier: PersistentIdentifier], deleted: Set<PersistentIdentifier>) {
		for entry in state.registered.values {
			guard let model = entry.model else { continue }
			let backing = attachable(model)
			backing.baseline = backing.baseline.mapValues { value in
				value.mappingReferences { deleted.contains($0) ? nil : remapped[$0] ?? $0 }.withoutRepeats
			}
		}
	}
}
