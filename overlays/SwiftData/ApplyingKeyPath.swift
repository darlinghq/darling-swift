// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation. No Apple binary or private source was read.

import Foundation

/// A key path that can assign an untyped value to an object (DESIGN-phase3.md section 6.4). Writing through the model's own
/// key path runs the setter the @Model macro generated, so Observation fires; poking the backing data would not.
protocol ApplyingKeyPath {
	/// Assigns `value` (nil for an Optional property's nil) to the property; false when `object` or `value` is the wrong type.
	func apply(to object: AnyObject, value: Any?) -> Bool
}

extension ReferenceWritableKeyPath: ApplyingKeyPath {
	func apply(to object: AnyObject, value: Any?) -> Bool {
		guard let root = object as? Root else { return false }
		if let typed = value as? Value {
			root[keyPath: self] = typed
		} else if value == nil, let nilable = Value.self as? ExpressibleByNilLiteral.Type, let empty = nilable.init(nilLiteral: ()) as? Value {
			root[keyPath: self] = empty
		} else {
			return false
		}
		return true
	}
}

extension ModelBackingData {
	/// Assigns `value` to the property `name` of `model` through its key path with this property's bookkeeping off: the
	/// setter and Observation run, the value is stored, and no change is registered, nothing is marked changed.
	@discardableResult
	func apply(_ value: Any?, forKey name: String, to model: Model) -> Bool {
		guard let keyPath = Model.schemaMetadata.first(where: { $0.name == name })?.keypath else {
			preconditionFailure("SwiftData: \(name) is not in the schemaMetadata of \(Model.self)")
		}
		guard let writer = keyPath as? any ApplyingKeyPath else {
			// A model property is a class property, so its key path is writable; anything else is a programming error.
			NSLog("SwiftData: the key path of %@.%@ is not writable, so a value cannot be applied to it", String(describing: Model.self), name)
			assertionFailure("SwiftData: the key path of \(Model.self).\(name) is not writable")
			return false
		}
		applying.append(name)
		defer { applying.removeLast() }
		return writer.apply(to: model, value: value)
	}

	/// Reads the property back and writes it to itself, so its setter and Observation run for a value the baseline already
	/// changed underneath it (rollback, refresh, reset).
	@discardableResult
	func reapply(forKey name: String, to model: Model) -> Bool {
		guard let keyPath = Model.schemaMetadata.first(where: { $0.name == name })?.keypath else {
			preconditionFailure("SwiftData: \(name) is not in the schemaMetadata of \(Model.self)")
		}
		return apply(model[keyPath: keyPath], forKey: name, to: model)
	}
}
