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
	enum Provider {
		case immediate(@Sendable () throws -> any Sendable)
		case suspending(@Sendable () async throws -> any Sendable)
	}

	enum Lookup {
		case missing
		case failed
		case value(any Sendable)
		case pending(Task<any Sendable, any Swift.Error>)
	}

	/// One registration. Registering a key again replaces its entry, so a load that began under the old one can only ever
	/// change the old entry. The entry has its own lock, so a provider never runs under the manager's lock.
	final class Entry: @unchecked Sendable {
		private enum State {
			case unloaded
			case loading(Task<any Sendable, any Swift.Error>)
			case loaded(any Sendable)
		}

		private let provider: Provider
		// A dependency cycle (a provider reading its own key, or A reading B reading A) waits on this non-recursive lock
		// forever: that is an error in the app's providers.
		private let lock = NSLock()
		private var state = State.unloaded

		init(_ provider: Provider) { self.provider = provider }

		/// The loaded value; for an immediate provider, loads it (once, holding only this entry's lock); for a suspending
		/// one, starts (once) the task that loads it.
		func lookup() -> Lookup {
			lock.lock()
			defer { lock.unlock() }
			switch state {
			case .loaded(let value): return .value(value)
			case .loading(let task): return .pending(task)
			case .unloaded:
				switch provider {
				case .immediate(let make):
					guard let value = try? make() else { return .failed }
					state = .loaded(value)
					return .value(value)
				case .suspending(let make):
					let task = Task { try await make() }
					state = .loading(task)
					return .pending(task)
				}
			}
		}

		/// Records the outcome of `task`, unless a newer attempt has replaced it. A failed load is tried again on the next read.
		func settle(_ task: Task<any Sendable, any Swift.Error>, value: (any Sendable)?) {
			lock.lock()
			defer { lock.unlock() }
			guard case .loading(let current) = state, current == task else { return }
			state = value.map { .loaded($0) } ?? .unloaded
		}
	}

	// Guards the table only; it is never held while a provider runs.
	private let lock = NSLock()
	// probe: P24 (whether Apple calls a provider once and keeps its value; Darling does, per registration)
	private var entries: [AnyHashable: Entry] = [:]

	private static let sharedManager = AppDependencyManager()
	public static var shared: AppDependencyManager { sharedManager }

	public init() {}

	static func key<Dependency>(_ key: AnyHashable?, _ type: Dependency.Type) -> AnyHashable {
		key ?? AnyHashable(ObjectIdentifier(type))
	}

	private func register(_ key: AnyHashable, _ provider: Provider) {
		lock.lock()
		entries[key] = Entry(provider)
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

	func entry(_ key: AnyHashable) -> Entry? {
		lock.lock()
		defer { lock.unlock() }
		return entries[key]
	}

	fileprivate func isRegistered(_ key: AnyHashable) -> Bool { entry(key) != nil }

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
		try Self.typed(entry(key)?.lookup() ?? .missing, key, type)
	}

	/// The dependency registered under `key`, loading it on first use.
	func resolve<Value: Sendable>(_ key: AnyHashable, as type: Value.Type) async throws -> Value {
		// probe: P29 (a registered provider that throws: Darling reports the failure and never falls back to the default)
		let entry = entry(key)
		let found = entry?.lookup() ?? .missing
		if let ready = try Self.typed(found, key, type) { return ready }
		guard let entry, case .pending(let task) = found else { fatalError("a pending lookup was expected") }
		let value: any Sendable
		do { value = try await task.value } catch {
			entry.settle(task, value: nil)
			throw Error<Value>.failedToLoadDependency(key, type)
		}
		entry.settle(task, value: value)
		guard let typed = value as? Value else { throw Error<Value>.incorrectDependencyType(key, type, Swift.type(of: value)) }
		return typed
	}
}

/// The interface takes some closures that are not `@Sendable` and the registry needs them in `@Sendable` ones; this box carries
/// them. They can run on any thread (the global executor for a suspending provider, whichever thread reads first for an
/// immediate one), which is what the interface's callers must already expect from a provider.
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

	// Convenience, as the interface says. Designated initializers would export the three missing `fc` entry points, but also
	// six dispatch thunks and method descriptors (`Tj`, `Tq`) that Apple's binary does not have.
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
