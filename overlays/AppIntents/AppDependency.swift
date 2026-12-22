// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's AppIntents.swiftinterface and Apple's public
// documentation (AppDependencyManager, AppDependency). No Apple binary or private source was read.

import Foundation

/// A type that can use `@Dependency` properties.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
public protocol _SupportsAppDependencies {}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension _SupportsAppDependencies {
	public typealias Dependency = AppDependency
}

/// A registry of the objects an app makes available to its intents, by key or by type.
@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
final public class AppDependencyManager {
	fileprivate enum Provider {
		case immediate(@Sendable () throws -> any Sendable)
		case suspending(@Sendable () async throws -> any Sendable)
	}

	private enum State {
		case unloaded
		case loading(Task<any Sendable, any Swift.Error>)
		case loaded(any Sendable)
	}

	/// One registration. A new `add` for the same key makes a new entry with a new generation, so a load that began under
	/// the old one can never store its result under the new one.
	private struct Entry {
		let generation: UInt64
		let provider: Provider
		var state = State.unloaded
	}

	fileprivate enum Lookup {
		case missing
		case failed
		case value(any Sendable)
		case pending(Task<any Sendable, any Swift.Error>, generation: UInt64)
	}

	// Recursive: an immediate provider runs under the lock (so it runs once) and may read another dependency.
	private let lock = NSRecursiveLock()
	// probe: P24 (whether Apple calls a provider once and keeps its value; Darling does, per registration)
	private var entries: [AnyHashable: Entry] = [:]
	private var lastGeneration: UInt64 = 0

	private static let sharedManager = AppDependencyManager()
	public static var shared: AppDependencyManager { sharedManager }

	public init() {}

	static func key<Dependency>(_ key: AnyHashable?, _ type: Dependency.Type) -> AnyHashable {
		key ?? AnyHashable(ObjectIdentifier(type))
	}

	private func register(_ key: AnyHashable, _ provider: Provider) {
		lock.lock()
		lastGeneration += 1
		entries[key] = Entry(generation: lastGeneration, provider: provider)
		lock.unlock()
	}

	// The names are the ones the SDK interface gives: without them the compiler adds the Sendable markers to the mangling.
	@_silgen_name("$s10AppIntents0A17DependencyManagerC3add3key10dependencyys11AnyHashableVSg_xyXAts8SendableRzlF")
	@_disfavoredOverload
	final public func add<Dependency>(key: AnyHashable? = nil, dependency dependencyProvider: @autoclosure @escaping @Sendable () -> Dependency) where Dependency: Sendable {
		register(Self.key(key, Dependency.self), .immediate { dependencyProvider() })
	}

	@_silgen_name("$s10AppIntents0A17DependencyManagerC3add3key10dependencyys11AnyHashableVSg_xyKcyXAts8SendableRzlF")
	final public func add<Dependency>(key: AnyHashable? = nil, dependency dependencyProvider: @autoclosure @escaping () -> @Sendable () throws -> Dependency) where Dependency: Sendable {
		let provider = UncheckedSendable(dependencyProvider)
		register(Self.key(key, Dependency.self), .immediate { try provider.value()() })
	}

	@_silgen_name("$s10AppIntents0A17DependencyManagerC3add3key10dependencyys11AnyHashableVSg_xyYaKcts8SendableRzlF")
	final public func add<Dependency>(key: AnyHashable? = nil, dependency dependencyProvider: @escaping @Sendable () async throws -> Dependency) where Dependency: Sendable {
		register(Self.key(key, Dependency.self), .suspending { try await dependencyProvider() })
	}

	fileprivate func isRegistered(_ key: AnyHashable) -> Bool {
		lock.lock()
		defer { lock.unlock() }
		return entries[key] != nil
	}

	/// Finds the registration and, for an immediate provider, loads it; for a suspending one, starts (once) the task that loads it.
	private func lookup(_ key: AnyHashable) -> Lookup {
		lock.lock()
		defer { lock.unlock() }
		guard var entry = entries[key] else { return .missing }
		switch entry.state {
		case .loaded(let value): return .value(value)
		case .loading(let task): return .pending(task, generation: entry.generation)
		case .unloaded:
			switch entry.provider {
			case .immediate(let make):
				guard let value = try? make() else { return .failed }
				// The provider may have registered again; only the registration it was called for keeps the value.
				if entries[key]?.generation == entry.generation {
					entry.state = .loaded(value)
					entries[key] = entry
				}
				return .value(value)
			case .suspending(let make):
				let task = Task { try await make() }
				entry.state = .loading(task)
				entries[key] = entry
				return .pending(task, generation: entry.generation)
			}
		}
	}

	/// Records the outcome of a load, if its registration is still the current one. A failed load is tried again on the next read.
	private func settle(_ key: AnyHashable, generation: UInt64, value: (any Sendable)?) {
		lock.lock()
		defer { lock.unlock() }
		guard var entry = entries[key], entry.generation == generation else { return }
		entry.state = value.map { .loaded($0) } ?? .unloaded
		entries[key] = entry
	}

	private static func typed<Value: Sendable>(_ lookup: Lookup, _ key: AnyHashable, _ type: Value.Type) throws -> Value? {
		let value: any Sendable
		switch lookup {
		case .missing: throw Error<Value>.failedToRetrieveDependency(key, type)
		case .failed: throw Error<Value>.failedToLoadDependency(key, type)
		case .pending: return nil
		case .value(let found): value = found
		}
		guard let typed = value as? Value else { throw Error<Value>.incorrectDependencyType(key, type, Swift.type(of: value)) }
		return typed
	}

	/// The dependency under `key` if it needs no waiting (already loaded, or an immediate provider); nil if a suspending provider is still to run.
	func resolveWithoutWaiting<Value: Sendable>(_ key: AnyHashable, as type: Value.Type) throws -> Value? {
		try Self.typed(lookup(key), key, type)
	}

	/// The dependency registered under `key`, loading it on first use.
	func resolve<Value: Sendable>(_ key: AnyHashable, as type: Value.Type) async throws -> Value {
		// probe: P29 (a registered provider that throws: Darling reports the failure and never falls back to the default)
		let found = lookup(key)
		if let ready = try Self.typed(found, key, type) { return ready }
		guard case .pending(let task, let generation) = found else { fatalError("a pending lookup was expected") }
		let value: any Sendable
		do { value = try await task.value } catch {
			settle(key, generation: generation, value: nil)
			throw Error<Value>.failedToLoadDependency(key, type)
		}
		settle(key, generation: generation, value: value)
		guard let typed = value as? Value else { throw Error<Value>.incorrectDependencyType(key, type, Swift.type(of: value)) }
		return typed
	}
}

/// The interface takes some closures that are not `@Sendable` and the registry needs them in `@Sendable` ones; this box carries
/// them. Darling calls them only from the thread that reads the dependency, as the interface's callers expect.
private struct UncheckedSendable<Value>: @unchecked Sendable {
	let value: Value
	init(_ value: Value) { self.value = value }
}

@available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
extension AppDependencyManager {
	public enum Error<Value>: LocalizedError, @unchecked Sendable {
		case failedToRetrieveDependency(AnyHashable, Value.Type)
		case failedToLoadDependency(AnyHashable, Value.Type)
		case incorrectDependencyType(AnyHashable, Value.Type, any Any.Type)

		// probe: P25 (the wording of each error)
		public var errorDescription: String? {
			switch self {
			case .failedToRetrieveDependency(let key, let type): return "No dependency is registered for \(key) of type \(type)."
			case .failedToLoadDependency(let key, let type): return "The dependency for \(key) of type \(type) failed to load."
			case .incorrectDependencyType(let key, let type, let found): return "The dependency for \(key) is a \(found), not a \(type)."
			}
		}
	}
}

/// A property wrapper that reads a dependency from an `AppDependencyManager`.
@_hasMissingDesignatedInitializers @available(macOS 13.0, iOS 16.0, watchOS 9.0, tvOS 16.0, *)
@propertyWrapper final public class AppDependency<Value>: @unchecked Sendable where Value: Sendable {
	private let key: AnyHashable
	private let manager: AppDependencyManager
	private enum Fallback {
		case immediate(@Sendable () -> Value)
		case suspending(@Sendable () async throws -> Value)
	}

	private let fallback: Fallback?
	private let lock = NSLock()
	private var override: Value?

	private init(key: AnyHashable?, manager: AppDependencyManager, fallback: Fallback?) {
		self.key = AppDependencyManager.key(key, Value.self)
		self.manager = manager
		self.fallback = fallback
	}

	final public var projectedValue: AppDependency<Value> { self }

	// probe: P26 (what reading an unregistered dependency does; Darling stops with the error's description)
	final public var wrappedValue: Value {
		get {
			lock.lock()
			let local = override
			lock.unlock()
			if let local { return local }
			do {
				if manager.isRegistered(key) || fallback == nil {
					if let value = try manager.resolveWithoutWaiting(key, as: Value.self) { return value }
				} else if case .immediate(let make)? = fallback {
					return make()
				}
				// probe: P27 (what reading a dependency with a suspending provider does synchronously; Darling blocks until it finishes)
				return try Self.wait { [self] in try await load() }
			} catch {
				fatalError("\(error.localizedDescription)")
			}
		}
		// probe: P28 (whether Apple's setter also writes through to the manager; Darling overrides this wrapper only)
		set {
			lock.lock()
			override = newValue
			lock.unlock()
		}
	}

	private func load() async throws -> Value {
		switch fallback {
		case .immediate(let make)? where !manager.isRegistered(key): return make()
		case .suspending(let make)? where !manager.isRegistered(key): return try await make()
		default: return try await manager.resolve(key, as: Value.self)
		}
	}

	private static func wait(_ body: @escaping @Sendable () async throws -> Value) throws -> Value {
		let box = WaitBox<Value>()
		let done = DispatchSemaphore(value: 0)
		Task {
			do { box.result = .success(try await body()) } catch { box.result = .failure(error) }
			done.signal()
		}
		done.wait()
		return try box.result!.get()
	}

	convenience public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared) {
		self.init(key: key, manager: manager, fallback: nil)
	}

	convenience public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared, default defaultValueProvider: @autoclosure @escaping () -> Value) {
		let provider = UncheckedSendable(defaultValueProvider)
		self.init(key: key, manager: manager, fallback: .immediate { provider.value() })
	}

	convenience public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared, default defaultValueProvider: @escaping () async throws -> Value) {
		let provider = UncheckedSendable(defaultValueProvider)
		self.init(key: key, manager: manager, fallback: .suspending { try await provider.value() })
	}
}

/// The result of an asynchronous load that a synchronous caller waits for.
final private class WaitBox<Value>: @unchecked Sendable {
	var result: Result<Value, any Error>?
}
