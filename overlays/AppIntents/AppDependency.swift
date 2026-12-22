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

	private let lock = NSLock()
	private var providers: [AnyHashable: Provider] = [:]
	// probe: P24 (whether Apple calls a provider once and keeps its value; Darling does)
	private var loaded: [AnyHashable: any Sendable] = [:]

	private static let sharedManager = AppDependencyManager()
	public static var shared: AppDependencyManager { sharedManager }

	public init() {}

	static func key<Dependency>(_ key: AnyHashable?, _ type: Dependency.Type) -> AnyHashable {
		key ?? AnyHashable(ObjectIdentifier(type))
	}

	private func register(_ key: AnyHashable, _ provider: Provider) {
		lock.lock()
		providers[key] = provider
		loaded[key] = nil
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
		register(Self.key(key, Dependency.self), .immediate { try dependencyProvider()() })
	}

	@_silgen_name("$s10AppIntents0A17DependencyManagerC3add3key10dependencyys11AnyHashableVSg_xyYaKcts8SendableRzlF")
	final public func add<Dependency>(key: AnyHashable? = nil, dependency dependencyProvider: @escaping @Sendable () async throws -> Dependency) where Dependency: Sendable {
		register(Self.key(key, Dependency.self), .suspending { try await dependencyProvider() })
	}

	fileprivate func isRegistered(_ key: AnyHashable) -> Bool {
		lock.lock()
		defer { lock.unlock() }
		return providers[key] != nil
	}

	/// The dependency registered under `key`, loading it on first use.
	func resolve<Value: Sendable>(_ key: AnyHashable, as type: Value.Type) async throws -> Value {
		lock.lock()
		let cached = loaded[key]
		let provider = providers[key]
		lock.unlock()
		let value: any Sendable
		if let cached {
			value = cached
		} else {
			guard let provider else { throw Error<Value>.failedToRetrieveDependency(key, type) }
			do {
				switch provider {
				case .immediate(let make): value = try make()
				case .suspending(let make): value = try await make()
				}
			} catch {
				throw Error<Value>.failedToLoadDependency(key, type)
			}
			lock.lock()
			loaded[key] = value
			lock.unlock()
		}
		guard let typed = value as? Value else { throw Error<Value>.incorrectDependencyType(key, type, Swift.type(of: value)) }
		return typed
	}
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
	private let fallback: (@Sendable () async throws -> Value)?
	private let lock = NSLock()
	private var override: Value?

	private init(key: AnyHashable?, manager: AppDependencyManager, fallback: (@Sendable () async throws -> Value)?) {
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
				let value = try Self.wait { [self] in try await load() }
				return value
			} catch {
				fatalError("\(error.localizedDescription)")
			}
		}
		set {
			lock.lock()
			override = newValue
			lock.unlock()
		}
	}

	private func load() async throws -> Value {
		if manager.isRegistered(key) || fallback == nil { return try await manager.resolve(key, as: Value.self) }
		return try await fallback!()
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
		self.init(key: key, manager: manager, fallback: { defaultValueProvider() })
	}

	convenience public init(key: AnyHashable? = nil, manager: AppDependencyManager = .shared, default defaultValueProvider: @escaping () async throws -> Value) {
		self.init(key: key, manager: manager, fallback: defaultValueProvider)
	}
}

/// The result of an asynchronous load that a synchronous caller waits for.
final private class WaitBox<Value>: @unchecked Sendable {
	var result: Result<Value, any Error>?
}
