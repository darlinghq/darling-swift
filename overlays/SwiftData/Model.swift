// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (PersistentModel, BackingData, RelationshipCollection). No Apple binary or private source was read.

import Foundation
@_exported import Observation

/// A collection a to-many relationship can have as its type.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol RelationshipCollection {
	associatedtype PersistentElement: PersistentModel
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Array: RelationshipCollection where Element: PersistentModel {
	public typealias PersistentElement = Element
}

#if compiler(>=5.3) && $NonescapableTypes
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Optional: RelationshipCollection where Wrapped: Sequence, Wrapped.Element: PersistentModel {
	public typealias PersistentElement = Wrapped.Element
}
#endif

/// The storage behind a model's properties.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol BackingData<Model> {
	associatedtype Model: PersistentModel
	init(for modelType: Self.Model.Type)
	#if compiler(>=5.3) && $NonescapableTypes
	var persistentModelID: PersistentIdentifier? { get set }
	#endif
	var metadata: Any { get }
	@_disfavoredOverload func getValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value where Value: Decodable
	func getValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value where Value: PersistentModel
	#if compiler(>=5.3) && $NonescapableTypes
	func getValue<Value>(forKey: KeyPath<Self.Model, Value?>) -> Value? where Value: PersistentModel
	#endif
	func getValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func getValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>) -> Value
	where Value: Decodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func getTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value
	@_disfavoredOverload func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to newValue: Value) where Value: Encodable
	func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to newValue: Value) where Value: PersistentModel
	#if compiler(>=5.3) && $NonescapableTypes
	func setValue<Value>(forKey: KeyPath<Self.Model, Value?>, to newValue: Value?) where Value: PersistentModel
	#endif
	func setValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>, to newValue: Value)
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func setValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>, to newValue: Value)
	where Value: Encodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func setTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>, to newValue: Value)
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol PersistentModel: AnyObject, Observable, Hashable, Identifiable, SendableMetatype {
	init(backingData: any BackingData<Self>)
	var persistentBackingData: any BackingData<Self> { get set }
	static var schemaMetadata: [Schema.PropertyMetadata] { get }
	@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
	associatedtype Root: PersistentModel = Self
}

/// The backing data of a model that no store holds: values live in memory, keyed by key path, and a property nobody set
/// reads as the default the model's metadata declares.
final class TransientBackingData<Model: PersistentModel>: BackingData {
	private var values: [AnyKeyPath: Any] = [:]
	var persistentModelID: PersistentIdentifier?
	var metadata: Any { return Model.schemaMetadata }

	init(for modelType: Model.Type) {}

	private func stored<Value>(_ keyPath: KeyPath<Model, Value>) -> Value {
		if let value = values[keyPath] as? Value { return value }
		let declared = Model.schemaMetadata.first { $0.keypath == keyPath }?.defaultValue
		if let value = declared as? Value { return value }
		if let nilable = Value.self as? ExpressibleByNilLiteral.Type, let value = nilable.init(nilLiteral: ()) as? Value {
			return value
		}
		if let empty = Value.self as? any RelationshipCollection.Type, let value = emptyCollection(empty) as? Value {
			return value
		}
		// probe: P7 (what macOS does when a property with no default is read before it is set)
		preconditionFailure("SwiftData: no value for \(keyPath) of \(Model.self)")
	}

	private func emptyCollection<C: RelationshipCollection>(_ type: C.Type) -> Any? {
		return [C.PersistentElement]()
	}

	func getValue<Value>(forKey: KeyPath<Model, Value>) -> Value where Value: Decodable { return stored(forKey) }
	func getValue<Value>(forKey: KeyPath<Model, Value>) -> Value where Value: PersistentModel { return stored(forKey) }
	func getValue<Value>(forKey: KeyPath<Model, Value?>) -> Value? where Value: PersistentModel { return stored(forKey) }
	func getValue<Value, OtherModel>(forKey: KeyPath<Model, Value>) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement { return stored(forKey) }
	func getValue<Value, OtherModel>(forKey: KeyPath<Model, Value>) -> Value
	where Value: Decodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement { return stored(forKey) }
	func getTransformableValue<Value>(forKey: KeyPath<Model, Value>) -> Value { return stored(forKey) }
	func setValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) where Value: Encodable { values[forKey] = newValue }
	func setValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) where Value: PersistentModel { values[forKey] = newValue }
	func setValue<Value>(forKey: KeyPath<Model, Value?>, to newValue: Value?) where Value: PersistentModel { values[forKey] = newValue }
	func setValue<Value, OtherModel>(forKey: KeyPath<Model, Value>, to newValue: Value)
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement { values[forKey] = newValue }
	func setValue<Value, OtherModel>(forKey: KeyPath<Model, Value>, to newValue: Value)
	where Value: Encodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement { values[forKey] = newValue }
	func setTransformableValue<Value>(forKey: KeyPath<Model, Value>, to newValue: Value) { values[forKey] = newValue }
}

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension PersistentModel {
	public static func createBackingData<P>() -> some BackingData<P> where P: PersistentModel {
		return TransientBackingData(for: P.self)
	}

	@_disfavoredOverload public func getValue<Value>(forKey: KeyPath<Self, Value>) -> Value where Value: Decodable {
		return persistentBackingData.getValue(forKey: forKey)
	}
	public func getValue<Value>(forKey: KeyPath<Self, Value>) -> Value where Value: PersistentModel {
		return persistentBackingData.getValue(forKey: forKey)
	}
	#if compiler(>=5.3) && $NonescapableTypes
	public func getValue<Value>(forKey: KeyPath<Self, Value?>) -> Value? where Value: PersistentModel {
		return persistentBackingData.getValue(forKey: forKey)
	}
	#endif
	public func getValue<Value, OtherModel>(forKey: KeyPath<Self, Value>) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement {
		return persistentBackingData.getValue(forKey: forKey)
	}
	public func getValue<Value, OtherModel>(forKey: KeyPath<Self, Value>) -> Value
	where Value: Decodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement {
		return persistentBackingData.getValue(forKey: forKey)
	}
	public func getTransformableValue<Value>(forKey: KeyPath<Self, Value>) -> Value {
		return persistentBackingData.getTransformableValue(forKey: forKey)
	}
	@_disfavoredOverload public func setValue<Value>(forKey: KeyPath<Self, Value>, to newValue: Value) where Value: Encodable {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
	public func setValue<Value>(forKey: KeyPath<Self, Value>, to newValue: Value) where Value: PersistentModel {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
	#if compiler(>=5.3) && $NonescapableTypes
	public func setValue<Value>(forKey: KeyPath<Self, Value?>, to newValue: Value?) where Value: PersistentModel {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
	#endif
	public func setValue<Value, OtherModel>(forKey: KeyPath<Self, Value>, to newValue: Value)
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
	public func setValue<Value, OtherModel>(forKey: KeyPath<Self, Value>, to newValue: Value)
	where Value: Encodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
	public func setTransformableValue<Value>(forKey: KeyPath<Self, Value>, to newValue: Value) {
		persistentBackingData.setTransformableValue(forKey: forKey, to: newValue)
	}

	public var persistentModelID: PersistentIdentifier {
		if let identifier = persistentBackingData.persistentModelID { return identifier }
		let temporary = PersistentIdentifier.temporary(entityName: Schema.entityName(for: Self.self))
		var backing = persistentBackingData
		backing.persistentModelID = temporary
		persistentBackingData = backing
		return temporary
	}

	public static func == (lhs: Self, rhs: Self) -> Bool {
		return lhs.persistentModelID == rhs.persistentModelID
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(persistentModelID)
	}

	public var id: PersistentIdentifier {
		return persistentModelID
	}
}
