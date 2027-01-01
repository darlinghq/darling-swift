// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (ModelConfiguration). No Apple binary or private source was read.

import Foundation

/// Where and how a container keeps its models.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public struct ModelConfiguration: Identifiable, Hashable {
	public let url: URL
	public let name: String
	public let groupAppContainerIdentifier: String?
	public let cloudKitContainerIdentifier: String?
	public let groupContainer: ModelConfiguration.GroupContainer
	public let cloudKitDatabase: ModelConfiguration.CloudKitDatabase
	public var schema: Schema?
	public let allowsSave: Bool
	public let isStoredInMemoryOnly: Bool
	/// Whether the store belongs to a document (the document-based app scene sets it). // probe: P25 (what it changes)
	@_spi(SwiftDataPrivate)
	public let _isDocumentSource: Bool

	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	public struct CloudKitDatabase {
		enum Kind: Hashable {
			case automatic
			case none
			case privateDatabase(String)
		}
		let kind: Kind

		// .automatic is the entitlement's container and nil without one (documented), so no identifier is set.
		public static var automatic: ModelConfiguration.CloudKitDatabase { return CloudKitDatabase(kind: .automatic) }
		public static var none: ModelConfiguration.CloudKitDatabase { return CloudKitDatabase(kind: .none) }
		public static func `private`(_ privateDBName: String) -> ModelConfiguration.CloudKitDatabase {
			return CloudKitDatabase(kind: .privateDatabase(privateDBName))
		}
	}

	@available(swift 5.9)
	@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
	public struct GroupContainer {
		enum Kind: Hashable {
			case automatic
			case none
			case identifier(String)
		}
		let kind: Kind

		// .automatic is the entitlement's container and nil without one (documented), so no identifier is set.
		public static var automatic: ModelConfiguration.GroupContainer { return GroupContainer(kind: .automatic) }
		public static var none: ModelConfiguration.GroupContainer { return GroupContainer(kind: .none) }
		public static func identifier(_ groupName: String) -> ModelConfiguration.GroupContainer {
			return GroupContainer(kind: .identifier(groupName))
		}
	}

	public init(isStoredInMemoryOnly: Bool = false) {
		self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
	}

	public init(for forTypes: any PersistentModel.Type..., isStoredInMemoryOnly: Bool = false) {
		self.init(nil, schema: Schema(forTypes), isStoredInMemoryOnly: isStoredInMemoryOnly)
	}

	public init(_ name: String? = nil, schema: Schema? = nil, isStoredInMemoryOnly: Bool = false, allowsSave: Bool = true, groupContainer: ModelConfiguration.GroupContainer = .automatic, cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .automatic) {
		let storeName = name ?? "default"
		// An in-memory store has no file; the documented default store is Application Support/default.store.
		let url = isStoredInMemoryOnly
			? URL(fileURLWithPath: "/dev/null")
			: ModelConfiguration.directory(for: groupContainer).appendingPathComponent("\(storeName).store")
		self.init(storeName, schema: schema, url: url, isStoredInMemoryOnly: isStoredInMemoryOnly, allowsSave: allowsSave,
			groupContainer: groupContainer, cloudKitDatabase: cloudKitDatabase)
	}

	public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true, cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .automatic) {
		// macOS names it as it names any unnamed one, not after the file (P23).
		self.init(name ?? "default", schema: schema, url: url, isStoredInMemoryOnly: false,
			allowsSave: allowsSave, groupContainer: .none, cloudKitDatabase: cloudKitDatabase)
	}

	@_spi(SwiftDataPrivate)
	public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true, cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .automatic, isDocument: Bool) {
		// guess: an unnamed document configuration is named as the public one is
		self.init(name ?? "default", schema: schema, url: url, isStoredInMemoryOnly: false,
			allowsSave: allowsSave, groupContainer: .none, cloudKitDatabase: cloudKitDatabase, isDocument: isDocument)
	}

	private init(_ name: String, schema: Schema?, url: URL, isStoredInMemoryOnly: Bool, allowsSave: Bool, groupContainer: GroupContainer, cloudKitDatabase: CloudKitDatabase, isDocument: Bool = false) {
		self._isDocumentSource = isDocument
		self.url = url
		self.name = name
		self.schema = schema
		self.isStoredInMemoryOnly = isStoredInMemoryOnly
		self.allowsSave = allowsSave
		self.groupContainer = groupContainer
		self.cloudKitDatabase = cloudKitDatabase
		if case .identifier(let group) = groupContainer.kind { self.groupAppContainerIdentifier = group } else { self.groupAppContainerIdentifier = nil }
		if case .privateDatabase(let database) = cloudKitDatabase.kind { self.cloudKitContainerIdentifier = database } else { self.cloudKitContainerIdentifier = nil }
	}

	/// `.identifier(group)` keeps the store in the group's container, where macOS keeps application group data. Without an
	/// entitlement `.automatic` has no container (the documentation says the group container is the entitlement's), so the
	/// store goes to Application Support. // probe: P26 (the exact directory under the group container)
	private static func directory(for group: GroupContainer) -> URL {
		guard case .identifier(let name) = group.kind else { return defaultDirectory }
		return URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Group Containers/\(name)/Library/Application Support")
	}

	private static var defaultDirectory: URL {
		return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
			?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
	}

	public var id: URL {
		return url
	}

	// probe: P24 (which fields macOS compares and hashes; Darling uses all of them but the schema's identity)
	public func hash(into hasher: inout Hasher) {
		hasher.combine(url)
		hasher.combine(name)
		hasher.combine(allowsSave)
		hasher.combine(isStoredInMemoryOnly)
		hasher.combine(groupContainer.kind)
		hasher.combine(cloudKitDatabase.kind)
		hasher.combine(schema)
	}

	public static func == (lhs: ModelConfiguration, rhs: ModelConfiguration) -> Bool {
		return lhs.url == rhs.url && lhs.name == rhs.name && lhs.allowsSave == rhs.allowsSave
			&& lhs.isStoredInMemoryOnly == rhs.isStoredInMemoryOnly && lhs.groupContainer.kind == rhs.groupContainer.kind
			&& lhs.cloudKitDatabase.kind == rhs.cloudKitDatabase.kind && lhs.schema == rhs.schema
	}

	@available(swift 5.9)
	@available(iOS 17, tvOS 17, watchOS 10, macOS 14, *)
	public typealias ID = URL

	public var hashValue: Int {
		var hasher = Hasher()
		hash(into: &hasher)
		return hasher.finalize()
	}
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension ModelConfiguration: DataStoreConfiguration {
	public typealias Store = DefaultStore

	// As macOS (P51): only the name is checked, its length first, also for a store that has no file.
	public func validate() throws {
		// What counts as one of the 255 is a Character, however many scalars it has.
		guard name.count <= 255 else { throw SwiftDataError.configurationFileNameTooLong }
		let forbidden: Set<Unicode.Scalar> = ["\"", "*", "/", ":", "<", ">", "?", "\\", "|"]
		guard !name.unicodeScalars.contains(where: forbidden.contains) else { throw SwiftDataError.configurationFileNameContainsInvalidCharacters }
	}
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension ModelConfiguration: CustomDebugStringConvertible {
	// probe: P11
	public var debugDescription: String {
		return "ModelConfiguration(name: \(name), url: \(url.path), inMemory: \(isStoredInMemoryOnly), allowsSave: \(allowsSave))"
	}
}

@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension ModelConfiguration: Sendable {}
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension ModelConfiguration.GroupContainer: Sendable {}
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, visionOS 1, *)
extension ModelConfiguration.CloudKitDatabase: Sendable {}
