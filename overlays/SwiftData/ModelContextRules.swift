// SPDX-License-Identifier: Apache-2.0
// Written for Darling from the declarations in the macOS 26 SDK's SwiftData.swiftinterface and Apple's public
// documentation (ModelContext, Schema.Relationship). No Apple binary or private source was read.

import Foundation

/// A to-one that cannot be nil.
private func isRequired(_ relationship: Schema.Relationship) -> Bool {
	return relationship.isToOneRelationship && !isOptionalType(relationship.valueType)
}

/// Inverse maintenance, delete rules and the checks of relationships (DESIGN-phase3.md section 7.2).
extension ModelContext {
	private func relationships(of model: any PersistentModel) -> [(relationship: Schema.Relationship, inverse: Schema.Relationship?)] {
		return relationshipPairs[attachable(model).entityName] ?? []
	}

	private func holds(_ model: any PersistentModel, _ name: String, _ other: any PersistentModel) -> Bool {
		return attachable(model).targets(of: name).contains { $0.persistentModelID == other.persistentModelID }
	}

	/// Makes one side of a relationship hold `others`, or not; a model this context does not hold is left alone.
	private func edit(_ model: any PersistentModel, _ name: String, _ others: [any PersistentModel], holds wanted: Bool) {
		let backing = attachable(model)
		guard backing.host === self else { return }
		let held = Set(backing.targets(of: name).map { $0.persistentModelID })
		let due = others.filter { held.contains($0.persistentModelID) != wanted }
		guard !due.isEmpty else { return }
		backing.relate(name, due, holds: wanted, of: model)
		// Noted also when a required to-one kept its value, so that the check finds it.
		noteChange(model)
	}

	/// `model` holds `other` in `relationship`: the other side follows, and a to-one there leaves its former partner.
	private func link(_ model: any PersistentModel, _ relationship: Schema.Relationship, _ inverse: Schema.Relationship,
		_ other: any PersistentModel) {
		if inverse.isToOneRelationship {
			for partner in attachable(other).targets(of: inverse.name) where partner.persistentModelID != model.persistentModelID {
				edit(partner, relationship.name, [other], holds: false)
			}
		}
		edit(other, inverse.name, [model], holds: true)
	}

	// probe: P35 (whether macOS updates the other side at once)
	func maintainInverse(of model: any PersistentModel, _ name: String, previous: [PersistentIdentifier]) {
		guard let pair = relationships(of: model).first(where: { $0.relationship.name == name }), let inverse = pair.inverse else { return }
		let current = attachable(model).targets(of: name)
		let kept = Set(current.map { $0.persistentModelID })
		for identifier in previous where !kept.contains(identifier) {
			if let other = resolvedModel(for: identifier) { edit(other, inverse.name, [model], holds: false) }
		}
		let old = Set(previous)
		for other in current where !old.contains(other.persistentModelID) { link(model, pair.relationship, inverse, other) }
	}

	// guess: of two values that contradict each other, the one linked last wins
	func linkRelationships(of model: any PersistentModel) {
		for (relationship, inverse) in relationships(of: model) {
			guard let inverse else { continue }
			for other in attachable(model).targets(of: relationship.name) { link(model, relationship, inverse, other) }
		}
	}

	func applyPendingRules() {
		var handled: Set<PersistentIdentifier> = []
		// Cascades, and observers of the edits, delete more, so this goes on until nothing is left.
		while true {
			let waiting = (Array(state.deleted) + Array(state.dropped)).filter { !handled.contains($0.key) }
			if !waiting.isEmpty {
				for (identifier, model) in waiting {
					// An observer may have taken the delete back since the list was made.
					guard state.deleted[identifier] != nil || state.dropped[identifier] != nil else { continue }
					handled.insert(identifier)
					// A dropped insert that was inserted elsewhere since is no longer this context's.
					guard state.deleted[identifier] != nil || attachable(model).host == nil else { continue }
					applyDeleteRules(of: model)
				}
			} else if !state.dropped.isEmpty {
				takeOutDropped()
			} else {
				break
			}
		}
		state.violations = brokenRules()
	}

	// probe: P34 (when macOS applies each rule, and what noAction and nullify leave)
	private func applyDeleteRules(of model: any PersistentModel) {
		for (relationship, inverse) in relationships(of: model) {
			switch relationship.deleteRule {
			case .cascade:
				// A dropped insert may have been inserted elsewhere since, with what it holds.
				for other in attachable(model).targets(of: relationship.name) where attachable(other).host === self {
					// A dropped insert hears of no later change, so the other side says whether its value still holds.
					if let inverse, !holds(other, inverse.name, model) { continue }
					remove(other)
				}
			case .nullify:
				// A required to-one cannot be emptied: both sides stay, for the check.
				guard let inverse, !isRequired(inverse) else { continue }
				let others = attachable(model).targets(of: relationship.name)
				for other in others { edit(other, inverse.name, [model], holds: false) }
				// All at once, so its setter runs once. A dropped insert keeps its values, to be inserted again with them.
				edit(model, relationship.name, others, holds: false)
			case .deny, .noAction:
				break
			}
		}
	}

	/// Takes the dropped inserts out of the relationships of pending models, or a save would insert them again.
	private func takeOutDropped() {
		let dropped = Set(state.dropped.values.map { ObjectIdentifier($0) })
		state.dropped = [:]
		for model in Array(state.inserted.values) + Array(state.changed.values) + Array(state.deleted.values) {
			for (relationship, _) in relationships(of: model) {
				let held: [any PersistentModel]
				do {
					held = try attachable(model).relatedModels(of: relationship.name)
				} catch {
					preconditionFailure("SwiftData: \(relationship.name) holds no model: \(error)")
				}
				edit(model, relationship.name, held.filter { dropped.contains(ObjectIdentifier($0)) }, holds: false)
			}
		}
	}

	private func remaining(_ model: any PersistentModel, _ name: String) -> [any PersistentModel] {
		return attachable(model).targets(of: name).filter { attachable($0).host === self && state.deleted[$0.persistentModelID] == nil }
	}

	// probe: P34, P38 (which of these macOS refuses at save)
	private func brokenRules() -> [String] {
		var broken: Set<String> = []
		// Read once for each partner: a to-many may be asked about by each of its members.
		// By identifier, since nothing holds a partner here and another may get its address.
		var members: [PersistentIdentifier: [String: Set<PersistentIdentifier>]] = [:]
		func listed(_ model: any PersistentModel, by other: any PersistentModel, _ name: String) -> Bool {
			let key = other.persistentModelID
			if members[key]?[name] == nil {
				members[key, default: [:]][name] = Set(attachable(other).targets(of: name).map { $0.persistentModelID })
			}
			return members[key]?[name]?.contains(model.persistentModelID) == true
		}
		for model in state.deleted.values {
			let entity = attachable(model).entityName
			for (relationship, inverse) in relationships(of: model) {
				let denies = relationship.deleteRule == .deny
				let required = inverse.map(isRequired) ?? false
				guard denies || required, !remaining(model, relationship.name).isEmpty else { continue }
				if denies { broken.insert("\(entity).\(relationship.name) denies the delete") }
				if required, let inverse { broken.insert("\(relationship.destination).\(inverse.name) is required") }
			}
		}
		for model in Array(state.inserted.values) + Array(state.changed.values) {
			let backing = attachable(model)
			let isInserted = state.inserted[model.persistentModelID] != nil
			for (relationship, inverse) in relationships(of: model) {
				let name = "\(backing.entityName).\(relationship.name)"
				if !relationship.isToOneRelationship {
					guard isInserted || backing.changed.contains(relationship.name) else { continue }
					let count = remaining(model, relationship.name).count
					// guess: an Optional collection that is nil counts as empty
					if let least = relationship.minimumModelCount, count < least { broken.insert("\(name) holds fewer than \(least)") }
					// Zero, the default, sets no limit.
					if let most = relationship.maximumModelCount, most > 0, count > most { broken.insert("\(name) holds more than \(most)") }
				} else if isRequired(relationship) {
					if let other = backing.targets(of: relationship.name).first {
						// The other side let go of it, or it was deleted: the value is only there because it cannot be nil.
						var gone = attachable(other).host !== self
						if let inverse, !gone { gone = state.deleted[other.persistentModelID] != nil || !listed(model, by: other, inverse.name) }
						if gone { broken.insert("\(name) is required") }
					} else if inverse != nil {
						broken.insert("\(name) is required")
					}
				}
			}
		}
		return broken.sorted()
	}
}
