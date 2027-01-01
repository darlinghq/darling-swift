// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// Read-only models over committed rows, for one fetch: predicates and sort descriptors run on them.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
private final class EvaluationModels: BackingHost {
	private let table: SnapshotTable
	private var made: [PersistentIdentifier: any PersistentModel] = [:]

	init(_ table: SnapshotTable) {
		self.table = table
	}

	func model<Model: PersistentModel>(_ type: Model.Type, of row: DefaultSnapshot) -> Model {
		if let model = made[row.persistentIdentifier] as? Model { return model }
		let model = Model(backingData: ModelBackingData<Model>(baseline: row.values, modelID: row.persistentIdentifier, host: self))
		made[row.persistentIdentifier] = model
		return model
	}

	/// What a relationship of one of these models leads to.
	func resolvedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)? {
		if let model = made[identifier] { return model }
		guard let row = table[identifier], let type = Schema.modelType(named: identifier.entityName) else { return nil }
		func open<Model: PersistentModel>(_ type: Model.Type) -> any PersistentModel {
			return model(type, of: row)
		}
		return open(type)
	}

	func registerChange(of source: any SnapshotSource, key: String, previous: [PersistentIdentifier], added: [any PersistentModel]) {
		preconditionFailure("SwiftData: a fetch changed \(key) of \(source.entityName); a predicate must only read")
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension DefaultStore {
	// A store holds committed rows only, so includePendingChanges changes nothing here (P68).
	// Every value of a row is in memory already, so propertiesToFetch has nothing to do.
	final public func fetch<T>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> where T: PersistentModel {
		// A copy: predicates run the model's own code, which must not happen under the lock.
		let table = try current()
		let fetched = try rows(request.descriptor, in: table)
		return DataStoreFetchResult(descriptor: request.descriptor, fetchedSnapshots: fetched,
			relatedSnapshots: try related(request.descriptor.relationshipKeyPathsForPrefetching, of: fetched, in: table))
	}

	// macOS applies the offset and the limit to the count too (P68).
	final public func fetchCount<T>(_ request: DataStoreFetchRequest<T>) throws -> Int where T: PersistentModel {
		return try rows(request.descriptor, in: try current()).count
	}

	final public func fetchIdentifiers<T>(_ request: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier] where T: PersistentModel {
		return try rows(request.descriptor, in: try current()).map { $0.persistentIdentifier }
	}

	/// The rows the prefetched relationships of the fetched rows lead to.
	private func related<T: PersistentModel>(_ paths: [PartialKeyPath<T>], of fetched: [DefaultSnapshot],
		in table: SnapshotTable) throws -> [PersistentIdentifier: DefaultSnapshot] {
		var related: [PersistentIdentifier: DefaultSnapshot] = [:]
		for path in paths {
			// guess: P48 (what macOS does with a path that is not a relationship of the model)
			guard let name = T.schemaMetadata.first(where: { $0.keypath == path })?.name,
				schema.entitiesByName[Schema.entityName(for: T.self)]?.relationshipsByName[name] != nil else { throw SwiftDataError.unsupportedKeyPath }
			for row in fetched {
				_ = row.values[name]?.mappingReferences { related[$0] = table[$0]; return $0 }
			}
		}
		return related
	}

	/// A model's getter cannot throw, so evaluating across an emptied required to-one would end the process. The fetch fails
	/// before that, only when the predicate names the relationship or a sort path may lead to it.
	private func requireWhole<T: PersistentModel>(for descriptor: FetchDescriptor<T>, in table: SnapshotTable) throws {
		var emptied: [(entity: String, path: AnyKeyPath?)] = []
		for entity in schema.entities {
			for relationship in entity.relationships where relationship.isToOneRelationship && !isOptionalType(relationship.valueType)
				&& table.unorderedRows(of: entity.name).contains(where: { $0.values[relationship.name] == .ref(nil) }) {
				emptied.append((entity.name, Schema.modelType(named: entity.name)?.schemaMetadata.first { $0.name == relationship.name }?.keypath))
			}
		}
		guard !emptied.isEmpty else { return }
		var paths: Set<AnyKeyPath> = []
		func collect(_ value: Any) {
			if let path = value as? AnyKeyPath { paths.insert(path) }
			// Not into objects: a captured model is a value the predicate compares, and may refer to itself.
			else if !(type(of: value) is AnyClass) { Mirror(reflecting: value).children.forEach { collect($0.value) } }
		}
		if let predicate = descriptor.predicate { collect(predicate.expression) }
		paths.formUnion(descriptor.sortBy.compactMap { $0.keyPath })
		// A longer sort path cannot be taken apart, so it may cross any relationship T leads to.
		let known = T.schemaMetadata.map { $0.keypath } + [\T.persistentModelID]
		var reached: Set<String> = []
		if descriptor.sortBy.contains(where: { sort in !known.contains { $0 == sort.keyPath } }) {
			var next = [Schema.entityName(for: T.self)]
			while let name = next.popLast() {
				if reached.insert(name).inserted { next += schema.entitiesByName[name]?.relationships.map { $0.destination } ?? [] }
			}
		}
		if emptied.contains(where: { reached.contains($0.entity) || $0.path.map { paths.contains($0) } == true }) { throw SwiftDataError.modelValidationFailure }
	}

	/// The rows a descriptor selects: the predicate, then the sort, then the offset, then the limit.
	func rows<T: PersistentModel>(_ descriptor: FetchDescriptor<T>, in table: SnapshotTable) throws -> [DefaultSnapshot] {
		let entity = Schema.entityName(for: T.self)
		// guess: the error macOS gives for a type the store's schema lacks
		// Another type with the same name is not this entity.
		guard schema.entitiesByName[entity] != nil, Schema.registerModelType(T.self, as: entity) == nil else { throw SwiftDataError.unknownSchema }
		let offset = descriptor.fetchOffset ?? 0
		// macOS fails too, with an error that is not public (P68).
		guard offset >= 0 else { throw DataStoreError.unsupportedFeature }
		// Without a key path a descriptor compares through Objective-C, which models do not support. // probe: P43
		guard descriptor.sortBy.allSatisfy({ $0.keyPath != nil }) else { throw SwiftDataError.unsupportedSortDescriptor }
		var rows = table.orderedRows(of: entity)
		if descriptor.predicate != nil || !descriptor.sortBy.isEmpty {
			try requireWhole(for: descriptor, in: table)
			let models = EvaluationModels(table)
			// The backing data holds its host weakly, so the host has to live as long as the models are read.
			rows = try withExtendedLifetime(models) {
				var found = rows.map { (row: $0, model: models.model(T.self, of: $0)) }
				if let predicate = descriptor.predicate { found = try found.filter { try predicate.evaluate($0.model) } }
				// Ties keep the order above, whichever way the sort goes (P45).
				return found.enumerated().sorted { lhs, rhs in
					for sort in descriptor.sortBy {
						let result = sort.compare(lhs.element.model, rhs.element.model)
						if result != .orderedSame { return result == .orderedAscending }
					}
					return lhs.offset < rhs.offset
				}.map { $0.element.row }
			}
		}
		var window = rows.dropFirst(offset)
		// As macOS: a limit of zero or less is no limit (P68).
		if let limit = descriptor.fetchLimit, limit > 0 { window = window.prefix(limit) }
		return Array(window)
	}
}
