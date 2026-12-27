// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// SwiftData's own store (DESIGN-phase3.md section 9). Its DataStore conformance arrives with fetching.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
final public class DefaultStore {
	final public let name: String
	final public let schema: Schema
	final public let configuration: ModelConfiguration
	final public var identifier: String { return storeIdentifier }
	private let storeIdentifier = UUID().uuidString
	private let table: NSLock_Box<SnapshotTable>

	// An in-memory store starts empty, so a migration plan has nothing to migrate.
	convenience public init(_ configuration: ModelConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)? = nil) throws {
		try self.init(opening: configuration)
	}

	init(opening configuration: ModelConfiguration) throws {
		// Store files are not written yet: keeping a persistent store's rows in memory would lose them.
		guard configuration.isStoredInMemoryOnly else { throw DataStoreError.unsupportedFeature }
		// probe: P38 (what macOS does with a configuration that names no schema)
		guard let schema = configuration.schema else { throw SwiftDataError.loadIssueModelContainer }
		self.configuration = configuration
		self.name = configuration.name
		self.schema = schema
		self.table = NSLock_Box(try SnapshotTable(schema))
	}

	// The table is shared by every editing state and keeps nothing for one. // probe: P49
	final public func initializeState(for editingState: EditingState) {}
	final public func invalidateState(for editingState: EditingState) {}

	// probe: P38 (the error macOS gives for a change to a store that does not allow saving)
	private func requireSaving() throws {
		guard configuration.allowsSave else { throw DataStoreError.unsupportedFeature }
	}

	// probe: P52
	final public func erase() throws {
		try requireSaving()
		table.withLock { $0.removeAll() }
	}

	final public func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
		try requireSaving()
		return try table.withLock { table in
			// Changed as a copy, so a save that throws changes nothing.
			var next = table
			let result = try next.save(request, storeIdentifier: storeIdentifier)
			table = next
			return result
		}
	}

	final public func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: DefaultSnapshot] {
		return table.withLock { table in
			var found: [PersistentIdentifier: DefaultSnapshot] = [:]
			for identifier in persistentIdentifiers { found[identifier] = table[identifier] }
			return found
		}
	}
}
