// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// The stores a schema is kept in (DESIGN-phase3.md section 8.1).
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public class ModelContainer: Equatable, @unchecked Sendable {
	fileprivate struct State {
		var configurations: Set<ModelConfiguration>
		var stores: [String: any DataStore]
		/// Entity name to the identifier of its store, as the container was opened.
		let routes: [String: String]
		var isInvalidated = false
	}

	public final let schema: Schema
	public final let migrationPlan: (any SchemaMigrationPlan.Type)?
	private let state: NSLock_Box<State>
	/// Made on first use.
	private var main: ModelContext?

	// Before the stores are released: the main context's editing state ends while they are still there to be told.
	deinit {
		main?.endEditingState()
	}

	public init(for givenSchema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: [ModelConfiguration]) throws {
		schema = givenSchema
		self.migrationPlan = migrationPlan
		state = NSLock_Box(try ModelContainer.open(givenSchema, migrationPlan, configurations))
	}

	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public init(for givenSchema: Schema, configurations: [any DataStoreConfiguration]) throws {
		schema = givenSchema
		migrationPlan = nil
		state = NSLock_Box(try ModelContainer.open(givenSchema, nil, configurations))
	}

	public convenience init(for forTypes: any PersistentModel.Type..., migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws {
		try self.init(for: Schema(forTypes), migrationPlan: migrationPlan, configurations: configurations)
	}

	public convenience init(for givenSchema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws {
		try self.init(for: givenSchema, migrationPlan: migrationPlan, configurations: configurations)
	}

	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public convenience init(for forTypes: any PersistentModel.Type..., configurations: any DataStoreConfiguration...) throws {
		try self.init(for: Schema(forTypes), configurations: configurations)
	}

	// probe: P65 (identity, also for two containers on one file)
	public static func == (lhs: ModelContainer, rhs: ModelContainer) -> Bool {
		return lhs === rhs
	}

	// Setting either property opens nothing. erase() goes over the stores, whatever the configurations say.
	// guess: macOS was not asked what setting them does
	public var configurations: Set<ModelConfiguration> {
		get { return state.withLock { $0.configurations } }
		set { state.withLock { $0.configurations = newValue } }
	}

	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	@_spi(SwiftDataPrivate)
	public var datastoresByIdentifier: [String: any DataStore] {
		get { return state.withLock { $0.stores } }
		set { state.withLock { $0.stores = newValue } }
	}

	@MainActor
	public var mainContext: ModelContext {
		if let main { return main }
		let context = ModelContext(self)
		// Held by this container, so it must not hold the container: macOS frees one whose main context is still in use (P65).
		context.releaseContainer()
		main = context
		return context
	}

	/// The former name of erase(), which reports nothing.
	@available(macOS, introduced: 14.0, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	@available(iOS, introduced: 17.0, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	@available(watchOS, introduced: 10.0, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	@available(tvOS, introduced: 17.0, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	@available(visionOS, introduced: 1.0, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	@available(*, deprecated: 100000.0, renamed: "erase", message: "Call erase(), which reports what went wrong.")
	public func deleteAllData() {
		try? erase()
	}

	/// Removes every row of every store, in the order of their names. None is touched unless every DefaultStore can be
	/// erased; a custom store, or a write that fails or is overtaken, can still leave earlier stores erased.
	@available(swift 5.9)
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	public func erase() throws {
		let (stores, isInvalidated) = state.withLock { ($0.stores, $0.isInvalidated) }
		// guess: the case for a container that was invalidated
		guard !isInvalidated else { throw SwiftDataError.loadIssueModelContainer }
		let ordered = stores.values.sorted { $0.configuration.name < $1.configuration.name }
		for case let store as DefaultStore in ordered { try store.requireErasable() }
		for store in ordered { try store.erase() }
	}

	/// Lets go of the stores, and so of their files. erase() throws from now on.
	@_spi(SwiftDataPrivate)
	public func invalidate() {
		state.withLock {
			$0.stores = [:]
			$0.isInvalidated = true
		}
	}

	// guess: the name. Nothing posts it until a store can change from outside.
	@_spi(SwiftDataPrivate)
	public static let remoteChange = Notification.Name("SwiftDataModelContainerRemoteChange")
}

@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
extension ModelContainer {
	/// The store that keeps an entity, or nil.
	func store(for entityName: String) -> (any DataStore)? {
		return state.withLock { state in state.routes[entityName].flatMap { state.stores[$0] } }
	}
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
private extension ModelContainer {
	/// Checks everything that can be checked, in the order of macOS (P51), before the first store is opened.
	static func open(_ schema: Schema, _ migrationPlan: (any SchemaMigrationPlan.Type)?, _ given: [Any]) throws -> State {
		guard #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) else { throw SwiftDataError.loadIssueModelContainer }
		var configurations = given.map { $0 as! any DataStoreConfiguration }
		if configurations.isEmpty { configurations = [ModelConfiguration()] }
		configurations = configurations.map { filled($0, schema) }

		// Equal names, or one file twice: macOS crashes by the first save (P51).
		var names: Set<String> = []
		var paths: Set<String> = []
		for configuration in configurations {
			guard names.insert(configuration.name).inserted else { throw SwiftDataError.duplicateConfiguration }
			if let own = configuration as? ModelConfiguration, !own.isStoredInMemoryOnly {
				guard paths.insert(resolved(own.url)).inserted else { throw SwiftDataError.duplicateConfiguration }
			}
		}
		var covered: Set<String> = []
		for configuration in configurations {
			for entity in configuration.schema?.entities ?? [] {
				guard schema.entitiesByName[entity.name] != nil else { throw SwiftDataError.configurationSchemaNotFoundInContainerSchema }
				covered.insert(entity.name)
			}
		}
		for configuration in configurations { try configuration.validate() }
		// macOS opens such a container and crashes at the first insert of that entity.
		guard schema.entities.allSatisfy({ covered.contains($0.name) }) else { throw SwiftDataError.loadIssueModelContainer }

		var stores: [String: any DataStore] = [:]
		var routes: [String: String] = [:]
		var routedSizes: [String: Int] = [:]
		do {
			for case let own as ModelConfiguration in configurations { try DefaultStore.check(own) }
			for configuration in configurations {
				let store = try opened(configuration, migrationPlan)
				// Two files that are copies of each other carry one identifier.
				guard stores.updateValue(store, forKey: store.identifier) == nil else { throw SwiftDataError.duplicateConfiguration }
				// An entity of several goes to the one with most entities: macOS chose it in either order (P51).
				// guess: that the size decides, and the first given among equals.
				let size = configuration.schema?.entities.count ?? 0
				for entity in configuration.schema?.entities ?? [] where routedSizes[entity.name, default: 0] < size {
					routedSizes[entity.name] = size
					routes[entity.name] = store.identifier
				}
			}
		} catch let error as SwiftDataError where error == .duplicateConfiguration {
			throw error
		} catch {
			// The case carries nothing, so what went wrong is lost.
			throw SwiftDataError.loadIssueModelContainer
		}
		return State(configurations: Set(configurations.compactMap { $0 as? ModelConfiguration }), stores: stores, routes: routes)
	}

	/// The path of a store file through its links, also when only its directory exists yet.
	static func resolved(_ url: URL) -> String {
		let file = url.resolvingSymlinksInPath()
		return file.deletingLastPathComponent().resolvingSymlinksInPath().appendingPathComponent(file.lastPathComponent).path
	}

	/// A configuration that names no schema gets the container's.
	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	static func filled(_ configuration: any DataStoreConfiguration, _ schema: Schema) -> any DataStoreConfiguration {
		func fill<C: DataStoreConfiguration>(_ configuration: C) -> any DataStoreConfiguration {
			var result = configuration
			if result.schema == nil { result.schema = schema }
			return result
		}
		return fill(configuration)
	}

	@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
	static func opened(_ configuration: any DataStoreConfiguration, _ migrationPlan: (any SchemaMigrationPlan.Type)?) throws -> any DataStore {
		func open<C: DataStoreConfiguration>(_ configuration: C) throws -> any DataStore {
			return try C.Store(configuration, migrationPlan: migrationPlan)
		}
		return try open(configuration)
	}
}
