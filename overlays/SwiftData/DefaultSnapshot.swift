// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A model's persisted values at one moment: what DefaultStore is given and keeps.
@available(swift 5.9)
@available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *)
public struct DefaultSnapshot: DataStoreSnapshot {
	public let persistentIdentifier: PersistentIdentifier
	let values: [String: StoredValue]

	init(persistentIdentifier: PersistentIdentifier, values: [String: StoredValue]) {
		self.persistentIdentifier = persistentIdentifier
		self.values = values
	}

	// probe: P48 (what macOS collects; Darling collects the related models no context holds yet)
	public init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) {
		guard let source = backingData as? any SnapshotSource else {
			preconditionFailure("SwiftData: DefaultSnapshot cannot read a \(type(of: backingData))")
		}
		// A model nobody asked for an identifier gets its temporary one here, and keeps it.
		var backing = backingData
		let identifier = backing.persistentModelID ?? .temporary(entityName: source.entityName)
		backing.persistentModelID = identifier
		persistentIdentifier = identifier
		do {
			values = try source.snapshotValues()
			for model in try source.relatedModels() { Self.collect(model, into: &relatedBackingDatas) }
		} catch {
			preconditionFailure("SwiftData: no snapshot of \(source.entityName): \(error)")
		}
	}

	private static func collect<Model: PersistentModel>(_ model: Model, into related: inout [PersistentIdentifier: any BackingData]) {
		let identifier = model.persistentModelID
		if (model.persistentBackingData as? any HostedBackingData)?.host == nil { related[identifier] = model.persistentBackingData }
	}

	public func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]? = [:]) -> DefaultSnapshot {
		let remapped = remappedIdentifiers ?? [:]
		return DefaultSnapshot(persistentIdentifier: persistentIdentifier,
			values: values.mapValues { $0.mappingReferences { remapped[$0] ?? $0 } })
	}

	// probe: P47 (the coded shape macOS gives each value)
	public init(from decoder: any Decoder) throws {
		let container = try decoder.container(keyedBy: DataStoreSnapshotCodingKey.self)
		persistentIdentifier = try container.decode(PersistentIdentifier.self, forKey: .persistentIdentifier)
		var values: [String: StoredValue] = [:]
		for case .modeledProperty(let name) in container.allKeys {
			values[name] = try container.decode(StoredValue.self, forKey: .modeledProperty(name))
		}
		self.values = values
	}

	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: DataStoreSnapshotCodingKey.self)
		try container.encode(persistentIdentifier, forKey: .persistentIdentifier)
		for (name, value) in values {
			// It would overwrite the identifier.
			guard name != DataStoreSnapshotCodingKey.persistentIdentifier.stringValue else {
				throw EncodingError.invalidValue(value, .init(codingPath: container.codingPath, debugDescription: "a property cannot be named \(name)"))
			}
			try container.encode(value, forKey: .modeledProperty(name))
		}
	}
}

extension StoredValue {
	/// The same value with each relationship identifier replaced by `transform`'s answer; nil drops it.
	func mappingReferences(_ transform: (PersistentIdentifier) -> PersistentIdentifier?) -> StoredValue {
		switch self {
		case .ref(let identifier): return .ref(identifier.flatMap(transform))
		case .refs(let identifiers): return .refs(identifiers.compactMap(transform))
		default: return self
		}
	}
}
