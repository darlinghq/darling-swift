// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A scratchpad of models over a container's stores. The other members arrive with the tasks that implement them.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public class ModelContext: Equatable, SendableMetatype {
	private unowned let owner: ModelContainer
	/// nil for a container's main context, which the container holds.
	private var retained: ModelContainer?
	var state = ContextState()
	lazy var relationshipPairs: [String: [(relationship: Schema.Relationship, inverse: Schema.Relationship?)]] = owner.schema.relationshipPairs

	public init(_ container: ModelContainer) {
		owner = container
		retained = container
		if #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) { announceEditingState() }
	}

	deinit {
		endEditingState()
	}

	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public var author: String? {
		get { return state.author }
		set { state.author = newValue }
	}

	// In no particular order.
	public var insertedModelsArray: [any PersistentModel] {
		return Array(state.inserted.values)
	}

	/// The saved models with unsaved edits; an inserted or deleted one is not among them.
	public var changedModelsArray: [any PersistentModel] {
		return Array(state.changed.values)
	}

	public var deletedModelsArray: [any PersistentModel] {
		return Array(state.deleted.values)
	}

	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public var editingState: EditingState {
		get { return EditingState(id: state.editingID, author: state.author) }
		set {
			state.editingID = newValue.id
			state.author = newValue.author
		}
	}

	/// guess: a main context used after its container is gone traps.
	public var container: ModelContainer {
		return owner
	}

	// Declared in the class: from an extension Swift 6.3.3 emits no property descriptor, which the .tbd lists.
	// probe: P50 (the names' texts, the object, the keys and the types of their values)
	public static let willSave = Notification.Name("SwiftDataModelContextWillSave")
	public static let didSave = Notification.Name("SwiftDataModelContextDidSave")

	// On for every context, as on macOS (P28). Nothing saves by itself until S19.
	public var autosaveEnabled = true

	func releaseContainer() {
		retained = nil
	}

	public var hasChanges: Bool {
		return !(state.inserted.isEmpty && state.changed.isEmpty && state.deleted.isEmpty)
	}

	/// The registered instance, else one made from the store's cached snapshot. For an identifier with neither, a model
	/// that traps when it is read.
	public func model(for persistentModelID: PersistentIdentifier) -> any PersistentModel {
		return resolvedModel(for: persistentModelID) ?? missingModel(for: persistentModelID)
	}

	public func registeredModel<T>(for persistentModelID: PersistentIdentifier) -> T? where T: PersistentModel {
		return state.model(persistentModelID) as? T
	}

	public func insert<T>(_ model: T) where T: PersistentModel {
		add(model)
	}

	public func delete<T>(_ model: T) where T: PersistentModel {
		remove(model)
	}

	/// Applies the delete rules of the pending deletes and checks what the next save must refuse.
	public func processPendingChanges() {
		applyPendingRules()
	}

	/// Writes the pending changes to the stores; with none it does nothing and posts nothing.
	public func save() throws {
		try savePendingChanges()
	}

	/// Saves after `block`. When it throws, every pending change is rolled back, also those made before it.
	// probe: P39
	public func transaction(block: () throws -> Void) throws {
		let autosave = autosaveEnabled
		autosaveEnabled = false
		defer { autosaveEnabled = autosave }
		do {
			try block()
		} catch {
			rollback()
			throw error
		}
		try save()
	}

	public func rollback() {
		discardPendingChanges()
	}

	/// Rolls back and forgets every registered model, which is then as one whose context is gone.
	@_spi(SwiftDataPrivate)
	public func reset() {
		discardPendingChanges()
		let forgotten = Array(state.registered.keys)
		forgetRegisteredModels()
		// probe: P50, P52 (the notification macOS posts, and what the key holds)
		// Nothing forgotten, nothing posted: a didSave observer may reset.
		if !forgotten.isEmpty { post(ModelContext.didSave, [.invalidatedAllIdentifiers: forgotten]) }
	}

	// probe: P65 (what makes two contexts equal; Darling compares identity)
	public static func == (lhs: ModelContext, rhs: ModelContext) -> Bool {
		return lhs === rhs
	}
}

@available(*, unavailable, message: "contexts cannot be shared across concurrency contexts")
extension ModelContext: @unchecked Sendable {}
