// SPDX-License-Identifier: Apache-2.0
// SwiftData: DefaultSnapshot (its values are internal, so this uses the -enable-testing build). Marker: SWIFTOVL-SWIFTDATA-D3B8
import Darwin
import Foundation
@testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-D3B8"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

enum Mood: String, Codable { case calm, keen }
struct Point: Codable, Equatable { var x: Int; var y: Int }

final class Sample: PersistentModel {
    var persistentBackingData: any BackingData<Sample>
    init(backingData: any BackingData<Sample>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [
            .init(name: "flag", keypath: \Sample.flag, defaultValue: false),
            .init(name: "count", keypath: \Sample.count, defaultValue: 0),
            .init(name: "ratio", keypath: \Sample.ratio, defaultValue: 0.0),
            .init(name: "title", keypath: \Sample.title, defaultValue: ""),
            .init(name: "when", keypath: \Sample.when, defaultValue: Date(timeIntervalSinceReferenceDate: 0)),
            .init(name: "blob", keypath: \Sample.blob, defaultValue: Data()),
            .init(name: "uuid", keypath: \Sample.uuid, defaultValue: nil),
            .init(name: "link", keypath: \Sample.link, defaultValue: nil),
            .init(name: "price", keypath: \Sample.price, defaultValue: Decimal(0)),
            .init(name: "mood", keypath: \Sample.mood, defaultValue: Mood.calm),
            .init(name: "point", keypath: \Sample.point, defaultValue: Point(x: 0, y: 0)),
            .init(name: "list", keypath: \Sample.list, defaultValue: [Int]()),
            .init(name: "parent", keypath: \Sample.parent, defaultValue: nil, metadata: Schema.Relationship()),
            .init(name: "children", keypath: \Sample.children, defaultValue: [Sample](), metadata: Schema.Relationship()),
        ]
    }
    var flag: Bool { get { getValue(forKey: \.flag) } set { setValue(forKey: \.flag, to: newValue) } }
    var count: Int { get { getValue(forKey: \.count) } set { setValue(forKey: \.count, to: newValue) } }
    var ratio: Double { get { getValue(forKey: \.ratio) } set { setValue(forKey: \.ratio, to: newValue) } }
    var title: String { get { getValue(forKey: \.title) } set { setValue(forKey: \.title, to: newValue) } }
    var when: Date { get { getValue(forKey: \.when) } set { setValue(forKey: \.when, to: newValue) } }
    var blob: Data { get { getValue(forKey: \.blob) } set { setValue(forKey: \.blob, to: newValue) } }
    var uuid: UUID? { get { getValue(forKey: \.uuid) } set { setValue(forKey: \.uuid, to: newValue) } }
    var link: URL? { get { getValue(forKey: \.link) } set { setValue(forKey: \.link, to: newValue) } }
    var price: Decimal { get { getValue(forKey: \.price) } set { setValue(forKey: \.price, to: newValue) } }
    var mood: Mood { get { getValue(forKey: \.mood) } set { setValue(forKey: \.mood, to: newValue) } }
    var point: Point { get { getValue(forKey: \.point) } set { setValue(forKey: \.point, to: newValue) } }
    var list: [Int] { get { getValue(forKey: \.list) } set { setValue(forKey: \.list, to: newValue) } }
    var parent: Sample? { get { getValue(forKey: \.parent) } set { setValue(forKey: \.parent, to: newValue) } }
    var children: [Sample] { get { getValue(forKey: \.children) } set { setValue(forKey: \.children, to: newValue) } }
}

final class Host: BackingHost {
    func resolvedModel(for identifier: PersistentIdentifier) -> (any PersistentModel)? { nil }
    func registerChange(of source: any SnapshotSource, key: String, previous: [PersistentIdentifier], added: [any PersistentModel]) {}
}

func sample() -> Sample { Sample(backingData: Sample.createBackingData()) }
let host = Host()
let attached = Sample(backingData: ModelBackingData<Sample>(baseline: [:], modelID: try PersistentIdentifier.identifier(for: "s", entityName: "Sample", primaryKey: 9), host: host))

let model = sample()
model.flag = true
model.count = -7
model.ratio = 0.1
model.title = "title"
model.when = Date(timeIntervalSinceReferenceDate: 1234.5)
model.blob = Data([0, 255])
model.uuid = UUID()
model.link = URL(string: "https://example.org/a")
model.price = Decimal(string: "12345678901234567890.123456789")!
model.mood = .keen
model.point = Point(x: 1, y: 2)
model.list = [3, 1, 2]
let parent = sample(), child = sample()
model.parent = parent
model.children = [child, attached]

var related: [PersistentIdentifier: any BackingData] = [:]
let snapshot = DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &related)
check(snapshot.persistentIdentifier == model.persistentModelID && snapshot.persistentIdentifier.storeIdentifier == nil, "an unattached model keeps the temporary identifier its snapshot got")
check(Set(related.keys) == [parent.persistentModelID, child.persistentModelID], "related backing datas are the targets no context holds")
check((related[child.persistentModelID] as AnyObject) === (child.persistentBackingData as AnyObject), "a related backing data is the target's own")
check(snapshot.values["parent"] == .ref(parent.persistentModelID) && snapshot.values["children"] == .refs([child.persistentModelID, attached.persistentModelID]), "relationships are identifiers, in order")
check(snapshot.values.count == Sample.schemaMetadata.count, "every persisted property is in the snapshot")

let coded = try JSONEncoder().encode(snapshot)
let decoded = try JSONDecoder().decode(DefaultSnapshot.self, from: coded)
check(decoded.persistentIdentifier == snapshot.persistentIdentifier && decoded.values == snapshot.values, "a snapshot survives JSON")
let object = try JSONSerialization.jsonObject(with: coded) as! [String: Any]
check(Set(object.keys) == Set(snapshot.values.keys).union(["persistentIdentifier"]), "the coded keys are the identifier and the property names")
let back = Sample(backingData: ModelBackingData<Sample>(baseline: decoded.values, modelID: nil, host: nil))
check(back.flag && back.count == -7 && back.ratio == 0.1 && back.title == "title" && back.when == model.when && back.blob == model.blob, "scalars read back from a decoded snapshot")
check(back.uuid == model.uuid && back.link == model.link && back.price == model.price && back.mood == .keen && back.point == model.point && back.list == [3, 1, 2], "other attribute kinds read back from a decoded snapshot")

let moved = try PersistentIdentifier.identifier(for: "s", entityName: "Sample", primaryKey: 1)
let movedParent = try PersistentIdentifier.identifier(for: "s", entityName: "Sample", primaryKey: 2)
let copy = snapshot.copy(persistentIdentifier: moved, remappedIdentifiers: [parent.persistentModelID: movedParent])
check(copy.persistentIdentifier == moved && copy.values["parent"] == .ref(movedParent), "copy takes the new identifier and remaps a to-one")
check(copy.values["children"] == .refs([child.persistentModelID, attached.persistentModelID]), "copy keeps identifiers the map does not name")
check(snapshot.copy(persistentIdentifier: moved, remappedIdentifiers: [child.persistentModelID: movedParent]).values["children"] == .refs([movedParent, attached.persistentModelID]), "copy remaps inside a to-many")
let relations: Set = ["parent", "children"]
check(copy.values.filter { !relations.contains($0.key) } == snapshot.values.filter { !relations.contains($0.key) }, "copy leaves attributes alone")
check(snapshot.copy(persistentIdentifier: moved, remappedIdentifiers: nil).values == snapshot.values, "copy with no map keeps every reference")

var none: [PersistentIdentifier: any BackingData] = [:]
model.parent = nil
let cleared = DefaultSnapshot(from: model.persistentBackingData, relatedBackingDatas: &none)
check(cleared.values["parent"] == .ref(nil) && Set(none.keys) == [child.persistentModelID], "a cleared to-one has no related backing data")
check(cleared.persistentIdentifier == snapshot.persistentIdentifier, "a second snapshot has the same identifier")

let clash = DefaultSnapshot(persistentIdentifier: moved, values: ["persistentIdentifier": .int(1)])
check((try? JSONEncoder().encode(clash)) == nil, "a property named persistentIdentifier cannot be coded")

if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
