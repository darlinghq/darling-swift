// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelBackingData (internal, so this uses the -enable-testing build). Marker: SWIFTOVL-SWIFTDATA-1F60
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-1F60"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

final class Owner: PersistentModel {
    var persistentBackingData: any BackingData<Owner>
    init(backingData: any BackingData<Owner>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "name", keypath: \Owner.name, defaultValue: ""),
            .init(name: "nick", keypath: \Owner.nick, defaultValue: nil),
            .init(name: "age", keypath: \Owner.age, defaultValue: 7),
            .init(name: "pets", keypath: \Owner.pets, defaultValue: nil, metadata: Schema.Relationship(deleteRule: .cascade)),
            .init(name: "maybePets", keypath: \Owner.maybePets, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "required", keypath: \Owner.required),
            .init(name: "friends", keypath: \Owner.friends, defaultValue: [Critter](), metadata: Schema.Relationship()),
        ]
    }
    var setterCalls = 0
    var name: String { get { getValue(forKey: \.name) } set { setterCalls += 1; setValue(forKey: \.name, to: newValue) } }
    var nick: String? { get { getValue(forKey: \.nick) } set { setValue(forKey: \.nick, to: newValue) } }
    var age: Int { get { getValue(forKey: \.age) } set { setValue(forKey: \.age, to: newValue) } }
    var pets: [Critter] { get { getValue(forKey: \.pets) } set { setValue(forKey: \.pets, to: newValue) } }
    var maybePets: [Critter]? { get { getValue(forKey: \.maybePets) } set { setValue(forKey: \.maybePets, to: newValue) } }
    var friends: [Critter] { get { getValue(forKey: \.friends) } set { setValue(forKey: \.friends, to: newValue) } }
    var required: Int { get { getValue(forKey: \.required) } set { setValue(forKey: \.required, to: newValue) } }
}

final class Critter: PersistentModel {
    var persistentBackingData: any BackingData<Critter>
    init(backingData: any BackingData<Critter>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "owner", keypath: \Critter.owner, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var owner: Owner? { get { getValue(forKey: \.owner) } set { setValue(forKey: \.owner, to: newValue) } }
}

struct Opaque {}  // not Codable, as a transformable type may be

final class Tagged: PersistentModel {
    var persistentBackingData: any BackingData<Tagged>
    init(backingData: any BackingData<Tagged>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "tag", keypath: \Tagged.tag, defaultValue: "new" as String?),
         .init(name: "color", keypath: \Tagged.color, defaultValue: nil, metadata: Schema.Attribute(.transformable(by: "X"))),
         .init(name: "nested", keypath: \Tagged.nested, defaultValue: nil, metadata: Schema.Attribute(.transformable(by: "X")))]
    }
    convenience init(color: Opaque?, nested: Opaque??) {
        self.init(backingData: Tagged.createBackingData())
        self.color = color
        self.nested = nested
    }
    var nested: Opaque?? { get { getTransformableValue(forKey: \.nested) } set { setTransformableValue(forKey: \.nested, to: newValue) } }
    var color: Opaque? { get { getTransformableValue(forKey: \.color) } set { setTransformableValue(forKey: \.color, to: newValue) } }
    var tag: String? { get { getValue(forKey: \.tag) } set { setValue(forKey: \.tag, to: newValue) } }
}

final class Host: BackingHost {
    var models: [PersistentIdentifier: any PersistentModel] = [:]
    var changes: [String] = []
    var hidden: Set<PersistentIdentifier> = []
    func resolvedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)? { hidden.contains(identifier) ? nil : models[identifier] }
    func registerChange(of source: any SnapshotSource, key: String, previous: [PersistentIdentifier], added: [any PersistentModel]) { changes.append("\(source.entityName).\(key)") }
}

func snap(_ model: some PersistentModel) -> [String: StoredValue] { try! backing(model).snapshotValues() }
func backing(_ model: some PersistentModel) -> any SnapshotSource { model.persistentBackingData as! any SnapshotSource }

// Defaults of an unattached model.
let owner = Owner(backingData: Owner.createBackingData())
check(owner.name == "" && owner.age == 7 && owner.nick == nil, "unset properties read as their declared defaults or nil")
check(owner.pets.isEmpty && owner.maybePets == nil, "unset to-many reads as empty, an optional one as nil")
_ = Schema([Owner.self, Critter.self])
check(Schema.modelType(named: "Owner") == Owner.self && Schema.modelType(named: "Critter") == Critter.self, "describing a model registers its type by entity name")

let tagged = Tagged(backingData: Tagged.createBackingData())
check(tagged.tag == "new" && tagged.getTransformableValue(forKey: \.tag) == "new", "an unset Optional property reads as its declared default")
tagged.tag = nil
check(tagged.tag == nil && tagged.getTransformableValue(forKey: \.tag) == nil, "set to nil it reads as nil, not the default")
let stored = Tagged(backingData: ModelBackingData<Tagged>(baseline: ["tag": .string("kept")], modelID: nil, host: nil))
check(stored.getTransformableValue(forKey: \.tag) == "kept", "a transformable read takes the baseline over the default")
stored.tag = "set"
check(stored.getTransformableValue(forKey: \.tag) == "set", "a transformable read takes a set value over the baseline")

let unsetRow = snap(Tagged(backingData: Tagged.createBackingData()))
check(unsetRow["color"] == .null && Tagged(backingData: ModelBackingData<Tagged>(baseline: unsetRow, modelID: nil, host: nil)).color == nil, "an unset Optional of a non-Codable type reloads as nil")

// An assigned nil of a non-Codable Optional saves as null and reloads as nil; a value of such a type cannot be saved.
func saveAndReload(_ model: Tagged, _ label: String) {
    do {
        let row = try backing(model).snapshotValues()
        let saved = try JSONDecoder().decode([String: StoredValue].self, from: JSONEncoder().encode(row))
        let loaded = Tagged(backingData: ModelBackingData<Tagged>(baseline: saved, modelID: nil, host: nil))
        check(saved["color"] == .null && saved["nested"] == .null && loaded.color == nil && loaded.nested == nil, label)
    } catch {
        check(false, "\(label): \(error)")
    }
}
saveAndReload(Tagged(color: nil, nested: nil), "nil assigned by an initializer saves and reloads as nil")
let cleared = Tagged(color: Opaque(), nested: Opaque())
cleared.color = nil
cleared.nested = .some(nil)
saveAndReload(cleared, "nil and a nested nil assigned by a setter save and reload as nil")
do {
    _ = try backing(Tagged(color: Opaque(), nested: nil)).snapshotValues()
    check(false, "a non-nil value of a non-Encodable type fails the snapshot")
} catch {
    check(error as? StoredValueError == .mismatch(stored: "Opaque", requested: "Encodable"), "a non-nil value of a non-Encodable type fails the snapshot")
}

// Setting, and reading back what was set.
owner.name = "Ada"
owner.pets = [Critter(backingData: Critter.createBackingData())]
owner.maybePets = [Critter(backingData: Critter.createBackingData())]
check(owner.name == "Ada" && owner.pets.count == 1 && owner.maybePets?.count == 1, "set values read back, including Optional<[Critter]>")
let data = owner.persistentBackingData as! ModelBackingData<Owner>
check(data.changed == ["name", "pets", "maybePets"], "changed holds exactly the keys that were set")

// The snapshot: changed typed values encoded, defaults for the rest, references by identifier.
do {
    _ = try backing(owner).snapshotValues()
    check(false, "snapshot of a required property with no value fails")
} catch {
    check(error as? StoredValueError == .noValue(property: "required", entity: "Owner"), "snapshot of a required property with no value fails naming it")
}
owner.required = 3
let full = snap(owner)
check(full["name"] == .string("Ada") && full["age"] == .int(7) && full["nick"] == .null, "snapshot: set value, default, nil optional")
check(full["pets"] == .refs([owner.pets[0].persistentModelID]) && full["maybePets"] == .refs([owner.maybePets![0].persistentModelID]), "snapshot: to-many as identifiers")
check(full["required"] == .int(3) && Set(full.keys) == ["name", "nick", "age", "pets", "maybePets", "required", "friends"], "snapshot holds every persisted property")

// Hydration from a baseline: unchanged values come from it, changed ones win, relationships resolve through the host.
let host = Host()
let critter = Critter(backingData: Critter.createBackingData())
host.models[critter.persistentModelID] = critter
let id = try PersistentIdentifier.identifier(for: "s", entityName: "Owner", primaryKey: 1)
let loaded = Owner(backingData: ModelBackingData<Owner>(baseline: [
    "name": .string("Grace"), "nick": .string("G"), "age": .int(40), "pets": .refs([critter.persistentModelID]), "maybePets": .refs([]), "required": .int(1),
], modelID: id, host: host))
check(loaded.name == "Grace" && loaded.nick == "G" && loaded.age == 40 && loaded.required == 1, "attributes read from the baseline")
check(loaded.pets.count == 1 && loaded.pets[0] === critter && loaded.maybePets?.isEmpty == true, "to-many resolves identifiers through the host, Optional<[Critter]> included")
check(loaded.persistentModelID == id && (loaded.persistentBackingData as! any HostedBackingData).host === host, "the identifier and host are kept")
loaded.age = 41
check(loaded.age == 41 && host.changes == ["Owner.age"], "a set value wins over the baseline and tells the host")
let reloaded = try backing(loaded).snapshotValues()
check(reloaded["age"] == .int(41) && reloaded["name"] == .string("Grace") && reloaded["pets"] == .refs([critter.persistentModelID]), "snapshot: changed over baseline, unchanged from baseline")
loaded.nick = nil
check(loaded.nick == nil && snap(loaded)["nick"] == .null, "setting an optional to nil is a change to null")

// To-one, set and cleared.
let pet = Critter(backingData: Critter.createBackingData())
check(pet.owner == nil, "an unset to-one reads as nil")
pet.owner = loaded
check(pet.owner === loaded && snap(pet)["owner"] == .ref(id), "a to-one reads back and snapshots as its identifier")
pet.owner = nil
check(pet.owner == nil && snap(pet)["owner"] == .ref(nil), "a cleared to-one reads nil and snapshots as an empty reference")
let attached = Critter(backingData: ModelBackingData<Critter>(baseline: ["owner": .ref(id)], modelID: nil, host: host))
host.models[id] = loaded
check(attached.owner === loaded, "a to-one resolves through the host")
host.hidden = [id]
do { _ = try (attached.persistentBackingData as! ModelBackingData<Critter>).resolve([id]); check(false, "an id a live host cannot find throws") } catch { check(error as? StoredValueError == .unresolved(id), "an id a live host cannot find throws instead of being dropped") }
host.hidden = []
let orphan = ModelBackingData<Critter>(baseline: ["owner": .ref(id)], modelID: nil, host: nil)
check(try orphan.resolve([id]).isEmpty, "with no host nothing resolves and the result is empty")

// Applying a value runs the model's own setter and registers no change (S6b).
let applied = Owner(backingData: ModelBackingData<Owner>(baseline: ["name": .string("Old")], modelID: nil, host: host))
let appliedBacking = applied.persistentBackingData as! ModelBackingData<Owner>
host.changes = []
check(appliedBacking.apply("New", forKey: "name", to: applied), "apply accepts a value of the property's type")
check(applied.setterCalls == 1 && applied.name == "New", "apply runs the model's setter once and the value reads back")
check(appliedBacking.changed.isEmpty && host.changes.isEmpty && appliedBacking.applying.isEmpty, "applying marks nothing changed and tells no host")
check(!appliedBacking.apply(5, forKey: "name", to: applied) && applied.name == "New" && applied.setterCalls == 1, "a value of the wrong type is refused before the setter runs")
check(appliedBacking.apply(nil, forKey: "nick", to: applied) && applied.nick == nil, "apply sets an Optional property to nil")
check(appliedBacking.apply([Critter](), forKey: "pets", to: applied) && applied.pets.isEmpty, "apply sets a to-many")
appliedBacking.reapply(forKey: "name", to: applied)
check(applied.setterCalls == 2 && applied.name == "New" && appliedBacking.changed.isEmpty, "a read-then-write refresh fires the setter once and registers nothing")
applied.name = "Typed"
check(applied.setterCalls == 3 && appliedBacking.changed == ["name"] && host.changes == ["Owner.name"], "an ordinary set afterwards is a change again")

// Findings 1 and 2: nil and empty differ for an Optional to-many, and a defaulted relationship snapshots without a baseline value.
let optionalHost = Host()
// A snapshot needs `required`, which has no default.
func unsaved() -> Owner {
    let owner = Owner(backingData: Owner.createBackingData())
    owner.required = 1
    return owner
}
let nilled = unsaved()
nilled.maybePets = nil
check(snap(nilled)["maybePets"] == .ref(nil), "an Optional to-many set to nil snapshots as an empty reference")
nilled.maybePets = []
check(snap(nilled)["maybePets"] == .refs([]), "set to an empty array it snapshots as no references")
check(snap(unsaved())["maybePets"] == .ref(nil), "an unset Optional to-many snapshots as nil, like it reads")
check(snap(unsaved())["pets"] == .refs([]), "an unset non-optional to-many snapshots as empty")
func reloaded(_ values: [String: StoredValue]) -> Owner { Owner(backingData: ModelBackingData<Owner>(baseline: values, modelID: nil, host: optionalHost)) }
check(reloaded(snap(nilled)).maybePets?.isEmpty == true, "empty reloads as empty")
nilled.maybePets = nil
check(reloaded(snap(nilled)).maybePets == nil, "nil reloads as nil")
check(reloaded(snap(unsaved())).maybePets == nil, "unset reloads as nil")
let hydratedWithout = reloaded(["name": .string("n"), "required": .int(1)])
check(snap(hydratedWithout)["friends"] == .refs([]) && hydratedWithout.friends.isEmpty, "a relationship added after a row was written snapshots from its declared default")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
