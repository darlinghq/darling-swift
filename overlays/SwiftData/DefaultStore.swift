// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// SwiftData's own store (DESIGN-phase3.md section 9).
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
final public class DefaultStore: DataStore, DataStoreBatching {
	public typealias Configuration = ModelConfiguration
	public typealias Snapshot = DefaultSnapshot
	final public let name: String
	final public let schema: Schema
	final public let configuration: ModelConfiguration
	final public var identifier: String { return storeIdentifier }
	private let storeIdentifier: String
	private let table: NSLock_Box<SnapshotTable>
	/// nil in memory. Used only with the table locked.
	private let file: StoreFile?

	// An in-memory store starts empty, so a migration plan has nothing to migrate.
	convenience public init(_ configuration: ModelConfiguration, migrationPlan: (any SchemaMigrationPlan.Type)? = nil) throws {
		try self.init(opening: configuration)
	}

	init(opening configuration: ModelConfiguration) throws {
		// probe: P38 (what macOS does with a configuration that names no schema)
		guard let schema = configuration.schema else { throw SwiftDataError.loadIssueModelContainer }
		self.configuration = configuration
		self.name = configuration.name
		self.schema = schema
		var table = try SnapshotTable(schema)
		if configuration.isStoredInMemoryOnly {
			file = nil
		} else {
			do {
				file = try StoreFile(url: configuration.url, schema: schema, allowsSave: configuration.allowsSave, table: &table)
			} catch {
				throw SwiftDataError.loadIssueModelContainer
			}
		}
		storeIdentifier = file?.storeIdentifier ?? UUID().uuidString
		self.table = NSLock_Box(table)
	}

	/// Throws what opening would, without creating or writing anything: a file that is no store of this schema, or none
	/// where the store may not save. A missing or empty file that may be saved to passes.
	static func check(_ configuration: ModelConfiguration) throws {
		guard let schema = configuration.schema else { throw SwiftDataError.loadIssueModelContainer }
		var table = try SnapshotTable(schema)
		guard !configuration.isStoredInMemoryOnly else { return }
		guard configuration.url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
		if configuration.allowsSave {
			var info = stat()
			// lstat tells a missing file from a link; an empty file may be reached through one.
			guard lstat(configuration.url.path, &info) == 0 else {
				if errno == ENOENT { return }
				throw CocoaError(.fileReadUnknown)
			}
			if stat(configuration.url.path, &info) == 0 && info.st_mode & S_IFMT == S_IFREG && info.st_size == 0 { return }
		}
		_ = try StoreFile(url: configuration.url, schema: schema, allowsSave: false, table: &table)
	}

	/// The committed rows as of now: read again first when another store replaced the file.
	func current() throws -> SnapshotTable {
		return try table.withLock { table in
			try file?.refresh(&table)
			return table
		}
	}

	/// Runs `body` on a copy of the current rows, which are kept once they are in the file, so a change or a write that
	/// throws changes nothing. A body that does not touch the rows writes nothing.
	private func change<R>(_ body: (inout SnapshotTable) throws -> R) throws -> R {
		return try table.withLock { table in
			func apply() throws -> R {
				try file?.refresh(&table)
				var next = table
				let result = try body(&next)
				if next.generation != table.generation { try file?.replace(with: next) }
				table = next
				return result
			}
			guard let file else { return try apply() }
			return try file.locked { try apply() }
		}
	}

	// The table is shared by every editing state and keeps nothing for one. // probe: P49
	final public func initializeState(for editingState: EditingState) {}
	final public func invalidateState(for editingState: EditingState) {}

	// probe: P38 (macOS gives code 513 for a save through a context)
	private func requireSaving() throws {
		guard configuration.allowsSave else { throw CocoaError(.fileWriteNoPermission) }
	}

	/// Throws, writing nothing, when erase() is bound to fail.
	func requireErasable() throws {
		try requireSaving()
		// Under the file's lock too: a save elsewhere in the middle would look like a changed file.
		try table.withLock { table in
			guard let file else { return }
			try file.locked { try file.requireWritable(&table) }
		}
	}

	// probe: P52
	final public func erase() throws {
		try requireSaving()
		try change { $0.removeAll() }
	}

	final public func save(_ request: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
		try requireSaving()
		return try change { try $0.save(request, storeIdentifier: storeIdentifier) }
	}

	// includeSubclasses changes nothing: the store takes no entity that has subclasses.
	// Delete rules apply, as to a context's batch delete on macOS (P40).
	final public func delete<T>(_ request: DataStoreBatchDeleteRequest<T>) throws where T: PersistentModel {
		try requireSaving()
		// Bounded: a predicate that saves, or a thread that saves faster than one selection, would keep it going for ever.
		for _ in 0..<100 {
			// Selected on a copy, since predicates run the model's own code; selected again when the rows changed meanwhile.
			let seen = try current()
			let selected = try rows(FetchDescriptor<T>(predicate: request.predicate), in: seen)
			let done = try change { table in
				guard table.generation == seen.generation else { return false }
				// A save of deletes alone, so references to these rows are dropped as there.
				let deleted = try table.applyingDeleteRules(to: selected)
				_ = try table.save(DataStoreSaveChangesRequest(inserted: [], updated: [], deleted: deleted, editingState: request.editingState),
					storeIdentifier: storeIdentifier)
				return true
			}
			if done { return }
		}
		// guess: macOS has no such limit that was measured
		throw DataStoreError.unsupportedFeature
	}

	final public func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: DefaultSnapshot] {
		let table = try current()
		var found: [PersistentIdentifier: DefaultSnapshot] = [:]
		for identifier in persistentIdentifiers { found[identifier] = table[identifier] }
		return found
	}
}
