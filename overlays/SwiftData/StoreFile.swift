// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// The file behind a persistent DefaultStore (DESIGN-phase3.md section 9.1): every committed row in one JSON document,
/// replaced whole by rename. Several stores and processes may share it. The store calls it with its table locked.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
final class StoreFile {
	private struct Contents: Codable {
		var format: String
		var version: Int
		var storeID: String
		var schema: StoredSchema
		var counters: [String: Int64]
		var objects: [String: [DefaultSnapshot]]
	}

	private static let format = "DarlingSwiftData"
	private static let version = 1

	/// What tells one state of the file from another.
	private struct Identity: Equatable {
		let device: dev_t
		let inode: ino_t
		let size: off_t
		let seconds: Int
		let nanoseconds: Int
		let mode: mode_t
		let owner: uid_t
		let group: gid_t

		init(_ info: stat) {
			device = info.st_dev
			inode = info.st_ino
			size = info.st_size
			seconds = info.st_mtimespec.tv_sec
			nanoseconds = info.st_mtimespec.tv_nsec
			mode = info.st_mode
			owner = info.st_uid
			group = info.st_gid
		}
	}

	private let path: String
	private let directory: String
	private let schema: StoredSchema
	private(set) var storeIdentifier = UUID().uuidString
	/// The file as last read or written; nil before there is one.
	private var identity: Identity?
	/// Held open on that file, so that no later file can be given its inode number.
	private var pinned: UnsafeMutablePointer<FILE>?

	/// Opens the store at `url` into `table`, which is empty. A missing or empty file is a new store (as on macOS), written
	/// here unless the store may not save.
	init(url: URL, schema: Schema, allowsSave: Bool, table: inout SnapshotTable) throws {
		guard url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
		// A rename over a symbolic link would replace the link and leave its target behind.
		path = url.resolvingSymlinksInPath().path
		directory = URL(fileURLWithPath: path).deletingLastPathComponent().path
		self.schema = StoredSchema(schema)
		guard allowsSave else {
			guard try state() != nil else { throw CocoaError(.fileReadNoSuchFile) }
			// An empty file does not load. guess: macOS was not asked about one that may not be saved to
			try load(into: &table)
			return
		}
		try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
		try locked {
			let found = try state()
			if let found, found.size > 0 { return try load(into: &table) }
			identity = found
			try replace(with: table)
		}
	}

	deinit {
		if let pinned { fclose(pinned) }
	}

	/// nil when there is nothing at the path.
	private func state() throws -> Identity? {
		var info = stat()
		guard stat(path, &info) == 0 else {
			guard errno == ENOENT else { throw failure(.fileReadUnknown, "stat") }
			// A rename would replace a link that leads nowhere.
			guard lstat(path, &info) != 0 || info.st_mode & S_IFMT != S_IFLNK else { throw failure(.fileReadUnknown, "a dangling link") }
			return nil
		}
		// Opening a pipe would block, and a rename would replace a device.
		guard info.st_mode & S_IFMT == S_IFREG else { throw failure(.fileReadUnknown, "not a regular file") }
		return Identity(info)
	}

	/// Runs `body` while no other store, of this process or another, writes a file of this directory. The directory is
	/// locked because a rename gives the store file a new inode, and this needs no extra file.
	func locked<R>(_ body: () throws -> R) throws -> R {
		guard let handle = opendir(directory) else { throw failure(.fileWriteUnknown, "opendir") }
		// Unlocked by hand: a forked child may hold the descriptor, so closing alone would not release the lock.
		defer {
			flock(dirfd(handle), LOCK_UN)
			closedir(handle)
		}
		while flock(dirfd(handle), LOCK_EX) != 0 {
			guard errno == EINTR else { throw failure(.fileLocking, "flock") }
		}
		return try body()
	}

	/// Reads the file again when it is not the one last seen. A vanished file leaves `table` as it was; `replace` refuses it.
	func refresh(_ table: inout SnapshotTable) throws {
		guard let found = try state(), found != identity else { return }
		do { try load(into: &table) } catch {
			// guess: the error of macOS for a file that stopped being a store while open was not measured
			throw SwiftDataError.loadIssueModelContainer
		}
	}

	/// Changes nothing, `table` included, unless the whole file is a store of this schema.
	private func load(into table: inout SnapshotTable) throws {
		guard let handle = fopen(path, "rb") else { throw failure(.fileReadUnknown, "open") }
		var keep = false
		defer { if !keep { fclose(handle) } }
		guard fcntl(fileno(handle), F_SETFD, FD_CLOEXEC) != -1 else { throw failure(.fileReadUnknown, "fcntl") }
		var info = stat()
		guard fstat(fileno(handle), &info) == 0 else { throw failure(.fileReadUnknown, "fstat") }
		var data = Data()
		var buffer = [UInt8](repeating: 0, count: 1 << 16)
		while true {
			let count = fread(&buffer, 1, 1 << 16, handle)
			if count == 0 { break }
			data.append(contentsOf: buffer[0..<count])
		}
		guard ferror(handle) == 0 else { throw failure(.fileReadUnknown, "read") }
		let contents = try JSONDecoder().decode(Contents.self, from: data)
		guard contents.format == StoreFile.format, contents.version == StoreFile.version else {
			throw failure(.fileReadCorruptFile, "another format or version")
		}
		// Once read, the identifier stays: another one means the path now holds another store.
		guard identity == nil || contents.storeID == storeIdentifier else { throw failure(.fileReadCorruptFile, "another store") }
		guard contents.schema.readShape == schema.readShape else { throw failure(.fileReadCorruptFile, "another schema") }
		var next = table
		try next.restore(try rows(of: contents), counters: contents.counters)
		table = next
		storeIdentifier = contents.storeID
		identity = Identity(info)
		if let pinned { fclose(pinned) }
		pinned = handle
		keep = true
	}

	/// The rows by entity, after checking every identifier and reference of them.
	private func rows(of contents: Contents) throws -> [String: [PersistentIdentifier: DefaultSnapshot]] {
		func require(_ condition: Bool, _ what: String) throws {
			guard condition else { throw failure(.fileReadCorruptFile, what) }
		}
		// A schema may name an entity or a property twice; the first counts, as in Schema.
		let entities = Dictionary(schema.entities.map { entity in
			(entity.name, Dictionary(entity.properties.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first }))
		}, uniquingKeysWith: { first, _ in first })
		// The last value would overflow at the next insert.
		try require(contents.counters.allSatisfy { entities[$0.key] != nil && $0.value >= 0 && $0.value < Int64.max }, "counters")
		var rows: [String: [PersistentIdentifier: DefaultSnapshot]] = [:]
		for (entity, snapshots) in contents.objects {
			try require(entities[entity] != nil, "an unknown entity")
			for snapshot in snapshots {
				let identifier = snapshot.persistentIdentifier
				guard let key = identifier.integerKey, key > 0, key <= contents.counters[entity, default: 0],
					identifier == (try PersistentIdentifier.identifier(for: contents.storeID, entityName: entity, primaryKey: key)),
					rows[entity, default: [:]].updateValue(snapshot, forKey: identifier) == nil else {
					throw failure(.fileReadCorruptFile, "an identifier")
				}
			}
		}
		for (entity, found) in rows {
			for row in found.values {
				for (name, value) in row.values {
					guard let property = entities[entity]?[name] else { throw failure(.fileReadCorruptFile, "an unknown property") }
					let targets: [PersistentIdentifier]
					switch value {
					case .ref(let target):
						try require(property.kind == .relationship && (target == nil || property.isToMany == false), "a to-one")
						targets = target.map { [$0] } ?? []
					case .refs(let members):
						try require(property.isToMany == true, "a to-many")
						targets = members
					case .null: targets = []
					default:
						try require(property.kind == .attribute, "an attribute")
						targets = []
					}
					// A reference into another store is kept, as a save keeps it.
					try require(targets.allSatisfy { target in
						guard target.storeIdentifier == contents.storeID else { return target.storeIdentifier != nil }
						return target.entityName == property.destination && rows[target.entityName]?[target] != nil
					}, "a reference")
				}
			}
		}
		return rows
	}

	private func requireUnchanged() throws {
		// guess: 134030 is what macOS gave after the files of an open store were removed
		guard try state() == identity else { throw failure(CocoaError.Code(rawValue: 134030), "the store file is gone or changed") }
	}

	/// Throws unless the file last seen, read again if another store replaced it, is there and can be written over. Call inside `locked`.
	func requireWritable(_ table: inout SnapshotTable) throws {
		try refresh(&table)
		try requireReplaceable()
		// The new file is renamed into the directory.
		if access(directory, W_OK) != 0 { throw failure(.fileWriteNoPermission, "access") }
	}

	private func requireReplaceable() throws {
		// Under the lock this differs only when the file vanished, or a program that takes no lock wrote it.
		try requireUnchanged()
		// A rename would succeed on a read-only file; macOS refuses the save.
		if identity != nil, access(path, W_OK) != 0 { throw failure(.fileWriteNoPermission, "access") }
	}

	/// Puts `table` in place of the file last seen, through a temporary file beside it. Call inside `locked`.
	func replace(with table: SnapshotTable) throws {
		try requireReplaceable()
		var objects: [String: [DefaultSnapshot]] = [:]
		for entity in schema.entities {
			let rows = table.orderedRows(of: entity.name)
			if !rows.isEmpty { objects[entity.name] = rows }
		}
		let encoder = JSONEncoder()
		encoder.outputFormatting = [.sortedKeys]
		let data = try encoder.encode(Contents(format: StoreFile.format, version: StoreFile.version, storeID: storeIdentifier,
			schema: schema, counters: table.counters, objects: objects))

		let temporary = directory + "/.swiftdata-" + UUID().uuidString
		// A new store has no rows, so it takes the usual mode; a rewrite is closed to others until it has the old one.
		let descriptor = open(temporary, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, identity == nil ? 0o666 : 0o600)
		guard descriptor >= 0 else { throw failure(.fileWriteUnknown, "create") }
		guard let handle = fdopen(descriptor, "w") else {
			close(descriptor)
			unlink(temporary)
			throw failure(.fileWriteUnknown, "fdopen")
		}
		var renamed = false
		defer {
			if !renamed {
				fclose(handle)
				unlink(temporary)
			}
		}
		let written = data.withUnsafeBytes { fwrite($0.baseAddress, 1, $0.count, handle) }
		guard written == data.count, fflush(handle) == 0 else { throw failure(.fileWriteUnknown, "write") }
		var info = stat()
		guard fstat(fileno(handle), &info) == 0 else { throw failure(.fileWriteUnknown, "fstat") }
		if let identity {
			// The owner first: changing it can clear bits of the mode.
			if info.st_uid != identity.owner || info.st_gid != identity.group, fchown(fileno(handle), identity.owner, identity.group) != 0 {
				throw failure(.fileWriteNoPermission, "fchown")
			}
			guard fchmod(fileno(handle), identity.mode & 0o7777) == 0 else { throw failure(.fileWriteUnknown, "fchmod") }
		}
		guard fsync(fileno(handle)) == 0, fstat(fileno(handle), &info) == 0 else { throw failure(.fileWriteUnknown, "fsync") }
		// Again, to narrow the time in which a program that takes no lock is overwritten.
		try requireUnchanged()
		guard rename(temporary, path) == 0 else { throw failure(.fileWriteUnknown, "rename") }
		renamed = true
		identity = Identity(info)
		if let pinned { fclose(pinned) }
		pinned = handle
		// The new file is in place, so a failure here cannot be reported as a failed save.
		if let parent = opendir(directory) {
			fsync(dirfd(parent))
			closedir(parent)
		}
	}

	private func failure(_ code: CocoaError.Code, _ what: String) -> CocoaError {
		let reason = errno
		return CocoaError(code, userInfo: [NSFilePathErrorKey: path, NSDebugDescriptionErrorKey: "SwiftData: \(what) (errno \(reason))"])
	}
}
