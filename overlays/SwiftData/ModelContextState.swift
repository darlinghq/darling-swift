// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (ModelContext). No Apple binary or private source was read.

import Foundation

/// What a context knows of its models (DESIGN-phase3.md section 7.1). Only pending changes hold a model strongly.
struct ContextState {
	struct WeakModel {
		weak var model: (any PersistentModel)?
	}

	var registered: [PersistentIdentifier: WeakModel] = [:]
	/// Extra instances sharing a row's backing data after an upsert or merge, kept weakly.
	var aliases: [PersistentIdentifier: [WeakModel]] = [:]
	var inserted: [PersistentIdentifier: any PersistentModel] = [:]
	var changed: [PersistentIdentifier: any PersistentModel] = [:]
	var deleted: [PersistentIdentifier: any PersistentModel] = [:]
	/// Unsaved inserts deleted since the last processPendingChanges, which may still be named by relationships.
	var dropped: [PersistentIdentifier: any PersistentModel] = [:]
	/// What the last processPendingChanges found that a save must refuse.
	var violations: [String] = []
	var isSaving = false
	/// The order of the unsaved inserts.
	var sequence: [PersistentIdentifier: Int] = [:]
	var inserts = 0
	var editingID = UUID()
	var author: String?
	var invalidateEditingState: (() -> Void)?

	func model(_ identifier: PersistentIdentifier) -> (any PersistentModel)? {
		if let primary = registered[identifier]?.model { return primary }
		return aliases[identifier]?.first(where: { $0.model != nil })?.model
	}
}

/// What a context asks of a model's backing data.
protocol AttachableBacking: SnapshotSource, HostedBackingData {
	var host: (any BackingHost)? { get set }
	var persistentModelID: PersistentIdentifier? { get set }
	var baseline: [String: StoredValue] { get set }
	var changed: Set<String> { get }
	/// The properties set since the last request took this model's values.
	var touched: Set<String> { get set }
	/// Deleted by a save.
	var isGone: Bool { get set }
	func relatedModels(of name: String) throws -> [any PersistentModel]
	func targets(of name: String) -> [any PersistentModel]
	func relate(_ name: String, _ others: [any PersistentModel], holds: Bool, of model: any PersistentModel)
	var isMissing: Bool { get }
	func discardChanges(of model: any PersistentModel)
	func saved(_ values: [String: StoredValue], keepingRelated: Bool, pending: Set<String>)
	func absorb(_ other: any AttachableBacking)
	func markGone(dropping deleted: Set<PersistentIdentifier>)
}

extension ModelBackingData: AttachableBacking {}

func attachable<Model: PersistentModel>(_ model: Model) -> any AttachableBacking {
	guard let backing = model.persistentBackingData as? any AttachableBacking else {
		preconditionFailure("SwiftData: a context cannot hold \(Model.self) over a \(type(of: model.persistentBackingData))")
	}
	return backing
}

extension ModelContext: BackingHost {
	func resolvedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)? {
		if let model = state.model(identifier) { return model }
		guard #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) else { return nil }
		return storedModel(for: identifier)
	}

	func registerChange(of source: any SnapshotSource, key: String, previous: [PersistentIdentifier], added: [any PersistentModel]) {
		// The reference is weak, so only the model's own deinit can set a value and find none.
		guard let identifier = source.modelID, let model = state.model(identifier) else { return }
		noteChange(model)
		// probe: P36 (a model assigned to a relationship of a held one is inserted)
		for related in added { addGraph(related) }
		maintainInverse(of: model, key, previous: previous)
	}

	func noteChange(_ model: any PersistentModel) {
		let identifier = model.persistentModelID
		if state.inserted[identifier] == nil && state.deleted[identifier] == nil { state.changed[identifier] = model }
	}

	/// Inserts a model, or takes back the pending delete of one.
	func add(_ model: any PersistentModel) {
		let identifier = model.persistentModelID
		let backing = attachable(model)
		// guess: inserting a deleted model before the save undoes the delete
		guard backing.host === self, state.deleted.removeValue(forKey: identifier) != nil else { return addGraph(model) }
		if !backing.changed.isEmpty { state.changed[identifier] = model }
	}

	/// Inserts `first` and every model no context holds that its relationships lead to.
	private func addGraph(_ first: any PersistentModel) {
		var pending = [first]
		var attached: [any PersistentModel] = []
		while let model = pending.popLast() {
			let backing = attachable(model)
			if backing.isGone {
				backing.persistentModelID = .temporary(entityName: backing.entityName)
				backing.isGone = false
			}
			let identifier = model.persistentModelID
			if let host = backing.host {
				// probe: P36
				precondition(host === self, "SwiftData: a \(backing.entityName) of another context cannot be inserted")
				continue
			}
			// guess: a saved model that a reset or a released context left behind would be saved a second time
			precondition(identifier.storeIdentifier == nil && !backing.isMissing,
				"SwiftData: a \(backing.entityName) cannot be inserted: it was read from a store, or made for an identifier nothing was found under")
			precondition(container.schema.entitiesByName[backing.entityName] != nil,
				"SwiftData: \(backing.entityName) is not in the schema of this context's container")
			backing.host = self
			state.registered[identifier] = ContextState.WeakModel(model: model)
			state.inserted[identifier] = model
			state.sequence[identifier] = state.inserts
			state.inserts += 1
			state.dropped[identifier] = nil
			attached.append(model)
			do {
				pending += try backing.relatedModels()
			} catch {
				preconditionFailure("SwiftData: a relationship of \(backing.entityName) holds no model: \(error)")
			}
		}
		// What they were given while no context held them has one side only.
		for model in attached { linkRelationships(of: model) }
	}

	func remove(_ model: any PersistentModel) {
		let identifier = model.persistentModelID
		let backing = attachable(model)
		// probe: P33 (macOS may trap for a model no context holds)
		guard let host = backing.host else { return }
		precondition(host === self, "SwiftData: a \(backing.entityName) of another context cannot be deleted")
		if state.inserted.removeValue(forKey: identifier) != nil {
			// Never saved, so there is nothing to delete.
			state.registered[identifier] = nil
			state.aliases[identifier] = nil
			state.sequence[identifier] = nil
			backing.host = nil
			state.dropped[identifier] = model
		} else {
			state.changed[identifier] = nil
			state.deleted[identifier] = model
		}
	}

	/// Tells the stores, once, that this context's editing state is over.
	func endEditingState() {
		state.invalidateEditingState?()
		state.invalidateEditingState = nil
	}

	func discardPendingChanges() {
		for (identifier, model) in state.inserted {
			state.registered[identifier] = nil
			attachable(model).host = nil
		}
		let edited = Array(state.changed.values) + Array(state.deleted.values)
		state.inserted = [:]
		state.changed = [:]
		state.deleted = [:]
		state.dropped = [:]
		state.sequence = [:]
		state.violations = []
		for model in edited { attachable(model).discardChanges(of: model) }
	}

	func forgetRegisteredModels() {
		for entry in state.registered.values {
			if let model = entry.model { attachable(model).host = nil }
		}
		for entries in state.aliases.values {
			for entry in entries {
				if let model = entry.model { attachable(model).host = nil }
			}
		}
		state.registered = [:]
		state.aliases = [:]
	}

	/// A model for an identifier the context cannot find.
	func missingModel(for identifier: PersistentIdentifier) -> any PersistentModel {
		guard let type = Schema.modelType(named: identifier.entityName) else {
			preconditionFailure("SwiftData: no model type is known for the entity \(identifier.entityName)")
		}
		func make<Model: PersistentModel>(_ type: Model.Type) -> any PersistentModel {
			let backing = ModelBackingData<Model>(baseline: [:], modelID: identifier, host: nil)
			backing.isMissing = true
			return Model(backingData: backing)
		}
		return make(type)
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension ModelContext {
	// probe: P49 (when macOS calls the two)
	func announceEditingState() {
		let announced = editingState
		var invalidations: [() -> Void] = []
		for store in container.datastoresByIdentifier.values {
			store.initializeState(for: announced)
			// Weakly: an invalidated container lets go of its stores and their files.
			invalidations.append { [weak store] in store?.invalidateState(for: announced) }
		}
		state.invalidateEditingState = { invalidations.forEach { $0() } }
	}

	/// The model made from the row its store has cached, registered; nil when the store has none.
	private func storedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)? {
		guard let storeIdentifier = identifier.storeIdentifier,
			let store = container.datastoresByIdentifier[storeIdentifier] else { return nil }
		func cached<Store: DataStore>(_ store: Store) throws -> (any DataStoreSnapshot)? {
			return try store.cachedSnapshots(for: [identifier], editingState: editingState)[identifier]
		}
		let snapshot: (any DataStoreSnapshot)?
		do {
			snapshot = try cached(store)
		} catch {
			preconditionFailure("SwiftData: the store failed to give a \(identifier.entityName): \(error)")
		}
		guard let snapshot else { return nil }
		// probe: P47 (only DefaultSnapshot, which custom stores may use too, has values the context can read)
		guard let row = snapshot as? DefaultSnapshot else {
			preconditionFailure("SwiftData: a context cannot read a \(type(of: snapshot))")
		}
		guard let type = Schema.modelType(named: identifier.entityName) else {
			preconditionFailure("SwiftData: no model type is known for a stored \(identifier.entityName)")
		}
		func make<Model: PersistentModel>(_ type: Model.Type) -> any PersistentModel {
			return Model(backingData: ModelBackingData<Model>(baseline: row.values, modelID: identifier, host: self))
		}
		let model = make(type)
		state.registered[identifier] = ContextState.WeakModel(model: model)
		return model
	}
}
