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

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension Optional: RelationshipCollection where Wrapped: Sequence, Wrapped.Element: PersistentModel {
	public typealias PersistentElement = Wrapped.Element
}

/// The storage behind a model's properties.
@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
public protocol BackingData<Model> {
	associatedtype Model: PersistentModel
	init(for modelType: Self.Model.Type)
	var persistentModelID: PersistentIdentifier? { get set }
	var metadata: Any { get }
	@_disfavoredOverload func getValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value where Value: Decodable
	func getValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value where Value: PersistentModel
	func getValue<Value>(forKey: KeyPath<Self.Model, Value?>) -> Value? where Value: PersistentModel
	func getValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>) -> Value
	where Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func getValue<Value, OtherModel>(forKey: KeyPath<Self.Model, Value>) -> Value
	where Value: Decodable, Value: RelationshipCollection, OtherModel == Value.PersistentElement
	func getTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value
	@_disfavoredOverload func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to newValue: Value) where Value: Encodable
	func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to newValue: Value) where Value: PersistentModel
	func setValue<Value>(forKey: KeyPath<Self.Model, Value?>, to newValue: Value?) where Value: PersistentModel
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

@available(swift 5.9)
@available(macOS 14, iOS 17, tvOS 17, watchOS 10, *)
extension PersistentModel {
	public static func createBackingData<P>() -> some BackingData<P> where P: PersistentModel {
		return ModelBackingData(for: P.self)
	}

	@_disfavoredOverload public func getValue<Value>(forKey: KeyPath<Self, Value>) -> Value where Value: Decodable {
		return persistentBackingData.getValue(forKey: forKey)
	}
	public func getValue<Value>(forKey: KeyPath<Self, Value>) -> Value where Value: PersistentModel {
		return persistentBackingData.getValue(forKey: forKey)
	}
	public func getValue<Value>(forKey: KeyPath<Self, Value?>) -> Value? where Value: PersistentModel {
		return persistentBackingData.getValue(forKey: forKey)
	}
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
	public func setValue<Value>(forKey: KeyPath<Self, Value?>, to newValue: Value?) where Value: PersistentModel {
		persistentBackingData.setValue(forKey: forKey, to: newValue)
	}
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
