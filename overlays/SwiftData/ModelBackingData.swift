// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (BackingData). No Apple binary or private source was read.

import Foundation

/// What a backing data asks of the context that holds it (DESIGN-phase3.md section 6.2).
protocol BackingHost: AnyObject {
	/// The model for an identifier, when this host holds or can fetch it.
	func resolvedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)?
	/// A property of `source` was set. `previous` names what its relationship held before, and `added` are the models it holds
	/// now and did not hold in the value set before.
	func registerChange(of source: any SnapshotSource, key: String, previous: [PersistentIdentifier], added: [any PersistentModel])
}

/// A backing data that can report its values for a store.
protocol SnapshotSource: AnyObject {
	var modelID: PersistentIdentifier? { get }
	var entityName: String { get }
	/// Every persisted property: the values set since the baseline, else the baseline, else the declared default.
	func snapshotValues() throws -> [String: StoredValue]
	/// The model objects held by the relationships set since the baseline.
	func relatedModels() throws -> [any PersistentModel]
}

/// A backing data attached to a host.
protocol HostedBackingData {
	var host: (any BackingHost)? { get }
}

private struct ClearedReference {}

/// The backing data of every model: values the model set or read, over the last snapshot the store gave it. A model nobody
/// attached holds real objects for its relationships; one a context holds resolves identifiers through the host.
final class ModelBackingData<Model: PersistentModel>: BackingData, SnapshotSource, HostedBackingData {
	var persistentModelID: PersistentIdentifier?
	var metadata: Any { return Model.schemaMetadata }
	weak var host: (any BackingHost)?
	var baseline: [String: StoredValue]
	private(set) var changed: Set<String> = []
	var touched: Set<String> = []
	var isGone = false
	/// The properties the framework is assigning through the model's setters: those stores are not user changes.
	var applying: [String] = []
	/// Set for a model made for an identifier nothing is stored under: any read or write of it traps.
	var isMissing = false
	private var typed: [String: Any] = [:]
	private lazy var names: [AnyKeyPath: String] = {
		Dictionary(Model.schemaMetadata.map { ($0.keypath, $0.name) }, uniquingKeysWith: { first, _ in first })
	}()
	private lazy var entity = Schema.entity(describing: Model.self)

	var entityName: String { return entity.name }
	var modelID: PersistentIdentifier? { return persistentModelID }

	convenience init(for modelType: Model.Type) {
		self.init(baseline: [:], modelID: nil, host: nil)
	}

	init(baseline: [String: StoredValue], modelID: PersistentIdentifier?, host: (any BackingHost)?) {
		self.baseline = baseline
		self.persistentModelID = modelID
		self.host = host
	}

	private func name<Value>(_ keyPath: KeyPath<Model, Value>) -> String {
		// probe: P33 (what macOS does with a model for an unknown identifier)
		precondition(!isMissing, "SwiftData: no stored \(Model.self) has the identifier this model was made for")
		guard let name = names[keyPath] else {
			preconditionFailure("SwiftData: \(keyPath) is not in the schemaMetadata of \(Model.self)")
		}
		return name
	}

	private func isRelationship(_ name: String) -> Bool {
		return entity.relationshipsByName[name] != nil
	}

	// MARK: Reading

	/// False when the baseline of a relationship refers to a model its host cannot find.
	private func canRead(_ name: String) -> Bool {
		switch baseline[name] {
		case .ref(let identifier?)?: return (try? resolve([identifier])) != nil
		case .refs(let identifiers)?: return (try? resolve(identifiers)) != nil
		default: return true
		}
	}

	private func declaredDefault<Value>(_ name: String, _ keyPath: KeyPath<Model, Value>) -> Value {
		let declared = Model.schemaMetadata.first { $0.name == name }?.defaultValue
		if let value = declared as? Value { return value }
		if let nilable = Value.self as? ExpressibleByNilLiteral.Type, let value = nilable.init(nilLiteral: ()) as? Value {
			return value
		}
		if let empty = Value.self as? any RelationshipCollection.Type, let value = emptyCollection(empty) as? Value {
			return value
		}
		// probe: P7 (what macOS does when a property with no default is read before it is set)
		preconditionFailure("SwiftData: no value for \(keyPath) of \(Model.self)")
	}

	private func emptyCollection<C: RelationshipCollection>(_ type: C.Type) -> Any? {
		return [C.PersistentElement]()
	}

	// `typed[name] as? Value` would succeed with nil for a name never set when Value is Optional.
	private func assigned<Value>(_ name: String, as type: Value.Type) -> Value? {
		guard let set = typed[name] else { return nil }
		return set as? Value
	}

	/// The value set, else the baseline's, else the declared default.
	private func value<Value>(_ keyPath: KeyPath<Model, Value>) -> Value {
		let name = name(keyPath)
		if let value = assigned(name, as: Value.self) { return value }
		if let stored = baseline[name] { return decoded(stored, name) }
		return declaredDefault(name, keyPath)
	}

	private func decoded<Value>(_ stored: StoredValue, _ name: String) -> Value {
		// A nil Optional, unset or assigned, is stored as null whatever it wraps, so this comes before the Decodable check.
		if case .null = stored, let nilable = Value.self as? ExpressibleByNilLiteral.Type,
			let value = nilable.init(nilLiteral: ()) as? Value { return value }
		// A transformable type that is not Decodable has no stored form yet.
		guard let type = Value.self as? any Decodable.Type else {
			preconditionFailure("SwiftData: \(name) of \(Model.self) has a stored value, but \(Value.self) is not Decodable")
		}
		do {
			let decoded: Any = try stored.decoded(type)
			if let value = decoded as? Value { return value }
		} catch {
			preconditionFailure("SwiftData: \(name) of \(Model.self) is stored as \(stored), not \(Value.self): \(error)")
		}
		preconditionFailure("SwiftData: \(name) of \(Model.self) does not decode to \(Value.self)")
	}

	/// The models for stored identifiers. With a live host every one must resolve: dropping one would lose the link on the next
	/// assignment. With no host (unattached, or its context died) nothing can resolve and the result is empty (probe: P58).
	func resolve(_ identifiers: [PersistentIdentifier]) throws -> [any PersistentModel] {
		guard let host else { return [] }
		return try identifiers.map { identifier in
			guard let model = host.resolvedModel(for: identifier) else { throw StoredValueError.unresolved(identifier) }
			return model
		}
	}

	private func resolved(_ identifiers: [PersistentIdentifier]) -> [any PersistentModel] {
		do { return try resolve(identifiers) } catch {
			preconditionFailure("SwiftData: a relationship of \(Model.self) refers to a model its context cannot find: \(error)")
		}
	}

	private func toOne<Value>(_ keyPath: KeyPath<Model, Value>) -> Value? {
		let name = name(keyPath)
		if let set = typed[name] { return set is ClearedReference ? nil : set as? Value }
		if case .ref(let identifier?)? = baseline[name] { return resolved([identifier]).first as? Value }
		return nil
	}

	private func toMany<Value, OtherModel>(_ keyPath: KeyPath<Model, Value>, _ other: OtherModel.Type) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement {
		let name = name(keyPath)
		if let value = assigned(name, as: Value.self) { return value }
		switch baseline[name] {
		case .refs(let identifiers)?:
			if let value = resolved(identifiers).compactMap({ $0 as? OtherModel }) as? Value { return value }
		case .ref(nil)?:
			// nil is .ref(nil) and empty is .refs([]), so an Optional collection keeps the difference.
			if let nilable = Value.self as? ExpressibleByNilLiteral.Type, let value = nilable.init(nilLiteral: ()) as? Value { return value }
			if let value = emptyCollection(Value.self) as? Value { return value }
		default:
			break
		}
		return declaredDefault(name, keyPath)
	}

	func getValue<Value>(forKey: KeyPath<Model, Value>) -> Value where Value: Decodable { return value(forKey) }
	func getValue<Value>(forKey: KeyPath<Model, Value>) -> Value where Value: PersistentModel {
		return toOne(forKey) ?? declaredDefault(name(forKey), forKey)
	}
	func getValue<Value>(forKey: KeyPath<Model, Value?>) -> Value? where Value: PersistentModel { return toOne(forKey) ?? nil }
	func getValue<Value, OtherModel>(forKey: KeyPath<Model, Value>) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement { return toMany(forKey, OtherModel.self) }
	func getValue<Value, OtherModel>(forKey: KeyPath<Model, Value>) -> Value
	where Value: Decodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement { return toMany(forKey, OtherModel.self) }
	func getTransformableValue<Value>(forKey: KeyPath<Model, Value>) -> Value { return value(forKey) }

	// MARK: Writing

	private func store<Value>(_ keyPath: KeyPath<Model, Value>, _ value: Any) {
		let name = name(keyPath)
		// Only what is new: a dropped insert that stayed in the value must not come back with an unrelated change of it.
		let applied = applying.contains(name)
		let watched = !applied && host != nil
		let held = watched ? Set(related(name).map(ObjectIdentifier.init)) : []
		let previous = watched && isRelationship(name) ? identifiers(of: name) : []
		typed[name] = value
		if applied { return }
		changed.insert(name)
		touched.insert(name)
		host?.registerChange(of: self, key: name, previous: previous,
			added: watched ? related(name).filter { !held.contains(ObjectIdentifier($0)) } : [])
	}

	private func related(_ name: String) -> [any PersistentModel] {
		do { return try relatedModels(of: name) } catch {
			preconditionFailure("SwiftData: \(name) of \(Model.self) holds no model: \(error)")
		}
	}

	private func identifiers(of name: String) -> [PersistentIdentifier] {
		if typed[name] != nil { return related(name).map { $0.persistentModelID } }
		switch baseline[name] {
		case .ref(let identifier?)?: return [identifier]
		case .refs(let identifiers)?: return identifiers
		default: return []
		}
	}

	/// The models a relationship holds now. One that is only stored and cannot be found is left out.
	func targets(of name: String) -> [any PersistentModel] {
		if typed[name] != nil { return related(name) }
		return identifiers(of: name).compactMap { host?.resolvedModel(for: $0) }
	}

	/// Puts `others` into the relationship `name` of `model`, or takes them out, without registering a change with the host.
	/// A required to-one cannot be emptied: it keeps its value, and is marked changed all the same.
	func relate(_ name: String, _ others: [any PersistentModel], holds: Bool, of model: any PersistentModel) {
		guard let model = model as? Model, let relationship = entity.relationshipsByName[name] else {
			preconditionFailure("SwiftData: \(name) is not a relationship of \(type(of: model)) over \(Model.self)")
		}
		let value: Any?
		if relationship.isToOneRelationship {
			value = holds ? others.first : nil
		} else {
			let named = Set(others.map { $0.persistentModelID })
			let kept = targets(of: name).filter { !named.contains($0.persistentModelID) }
			value = holds ? kept + others : kept
		}
		apply(value, forKey: name, to: model)
		changed.insert(name)
		touched.insert(name)
	}

	func setValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) where Value: Encodable { store(forKey, newValue) }
	func setValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) where Value: PersistentModel { store(forKey, newValue) }
	func setValue<Value>(forKey: KeyPath<Model, Value?>, to newValue: Value?) where Value: PersistentModel {
		store(forKey, newValue.map { $0 as Any } ?? ClearedReference())
	}
	func setValue<Value, OtherModel>(forKey: KeyPath<Model, Value>, to newValue: Value)
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement { store(forKey, newValue) }
	func setValue<Value, OtherModel>(forKey: KeyPath<Model, Value>, to newValue: Value)
	where Value: Encodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement { store(forKey, newValue) }
	func setTransformableValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) { store(forKey, newValue) }

	// MARK: Snapshot

	func snapshotValues() throws -> [String: StoredValue] {
		var values: [String: StoredValue] = [:]
		for metadata in Model.schemaMetadata where entity.attributesByName[metadata.name] != nil || entity.relationshipsByName[metadata.name] != nil {
			let name = metadata.name
			if changed.contains(name), let value = typed[name] {
				values[name] = try encode(value, relationship: isRelationship(name))
			} else if let stored = baseline[name] {
				values[name] = stored
			} else if let declared = metadata.defaultValue {
				values[name] = try encode(declared, relationship: isRelationship(name))
			} else if let relationship = entity.relationshipsByName[name] {
				values[name] = !relationship.isToOneRelationship && !isOptionalType(relationship.valueType) ? .refs([]) : .ref(nil)
			} else if entity.attributesByName[name]?.isOptional == true {
				values[name] = .null
			} else {
				throw StoredValueError.noValue(property: name, entity: entity.name)
			}
		}
		return values
	}

	func relatedModels() throws -> [any PersistentModel] {
		return try changed.flatMap { try relatedModels(of: $0) }
	}

	func relatedModels(of name: String) throws -> [any PersistentModel] {
		guard isRelationship(name), let value = typed[name] else { return [] }
		return try targets(value).models
	}

	/// Drops what was set since the baseline. The setters of `model` run with the values it has again, for Observation.
	func discardChanges(of model: any PersistentModel) {
		guard let model = model as? Model else { preconditionFailure("SwiftData: \(type(of: model)) does not own this backing data") }
		let names = changed
		changed = []
		for name in names { typed[name] = nil }
		for name in names {
			// The getter would trap for a row the store no longer has (erased), so nothing is applied; a later read still does.
			if canRead(name) { reapply(forKey: name, to: model) }
			// A kept related model could keep this one alive through its own relationship back.
			typed[name] = nil
		}
	}

	/// A store holds `values` now: they are the baseline, and only what is `pending` stays changed. No setter runs, so
	/// observers do not hear of a value that another context or the store changed in the row.
	func saved(_ values: [String: StoredValue], keepingRelated: Bool, pending: Set<String>) {
		baseline = values
		for name in changed.subtracting(pending) where !(keepingRelated && isRelationship(name)) { typed[name] = nil }
		changed = pending
	}

	/// Merges `other`'s saved baseline and any mid-save edits into this backing data when two objects share a row.
	func absorb(_ other: any AttachableBacking) {
		guard let other = other as? ModelBackingData<Model> else {
			preconditionFailure("SwiftData: \(type(of: other)) cannot merge into \(Self.self)")
		}
		for (name, value) in other.baseline {
			baseline[name] = value
			if !changed.contains(name) { typed[name] = other.typed[name] }
		}
		for name in other.changed {
			typed[name] = other.typed[name]
			changed.insert(name)
			touched.insert(name)
		}
	}

	/// Detaches a deleted model, scrubs references to deleted rows, and drops dirty typed caches.
	func markGone(dropping deleted: Set<PersistentIdentifier>) {
		host = nil
		isGone = true
		baseline = baseline.mapValues { value in
			value.mappingReferences { deleted.contains($0) ? nil : $0 }
		}
		typed = [:]
		changed = []
		touched = []
	}

	private func encode(_ value: Any, relationship: Bool) throws -> StoredValue {
		guard relationship else { return try StoredValue.encoded(value) }
		let (models, isToMany) = try targets(value)
		return isToMany ? .refs(models.map { $0.persistentModelID }) : .ref(models.first?.persistentModelID)
	}

	/// The models in a relationship's value: a to-one or a nil collection has no more than one.
	private func targets(_ value: Any) throws -> (models: [any PersistentModel], isToMany: Bool) {
		if value is ClearedReference { return ([], false) }
		var inner = value
		if Mirror(reflecting: value).displayStyle == .optional {
			guard let wrapped = Mirror(reflecting: value).children.first?.value else { return ([], false) }
			inner = wrapped
		}
		if let model = inner as? any PersistentModel { return ([model], false) }
		if let models = inner as? [any PersistentModel] { return (models, true) }
		throw StoredValueError.mismatch(stored: String(describing: Swift.type(of: value)), requested: "a model or models")
	}
}
