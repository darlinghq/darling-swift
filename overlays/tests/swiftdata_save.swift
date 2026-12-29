// SPDX-License-Identifier: Apache-2.0
// SwiftData: ModelContext's save, transaction and notifications. Store rows are read and seeded through internal request
// initializers, so this uses the -enable-testing build. Marker: SWIFTOVL-SWIFTDATA-S15A
import Darwin
import Foundation
@_spi(SwiftDataPrivate) @testable import SwiftData

let marker = "SWIFTOVL-SWIFTDATA-S15A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// A save that never ends must fail the run rather than hang it.
signal(SIGALRM) { _ in
    puts("FAIL: the test never ended")
    _exit(1)
}
alarm(50)

final class Owner: PersistentModel {
    var persistentBackingData: any BackingData<Owner>
    init(backingData: any BackingData<Owner>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Owner.name, defaultValue: ""),
         .init(name: "nick", keypath: \Owner.nick, defaultValue: ""),
         .init(name: "pets", keypath: \Owner.pets, defaultValue: [Pet](), metadata: Schema.Relationship(deleteRule: .cascade))]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var nick: String { get { getValue(forKey: \.nick) } set { setValue(forKey: \.nick, to: newValue) } }
    var pets: [Pet] { get { getValue(forKey: \.pets) } set { setValue(forKey: \.pets, to: newValue) } }
    convenience init(_ name: String) {
        self.init(backingData: Owner.createBackingData())
        self.name = name
    }
}
final class Pet: PersistentModel {
    var persistentBackingData: any BackingData<Pet>
    init(backingData: any BackingData<Pet>) { persistentBackingData = backingData }
    static var schemaMetadata: [Schema.PropertyMetadata] {
        [.init(name: "name", keypath: \Pet.name, defaultValue: ""),
         .init(name: "owner", keypath: \Pet.owner, defaultValue: nil, metadata: Schema.Relationship())]
    }
    var name: String { get { getValue(forKey: \.name) } set { setValue(forKey: \.name, to: newValue) } }
    var owner: Owner? { get { getValue(forKey: \.owner) } set { setValue(forKey: \.owner, to: newValue) } }
    convenience init(_ name: String) {
        self.init(backingData: Pet.createBackingData())
        self.name = name
    }
}

/// The notifications of one context, in order.
final class Heard: @unchecked Sendable {
    var all: [(name: Notification.Name, info: [AnyHashable: Any]?)] = []
    var tokens: [any NSObjectProtocol] = []
    init(_ context: ModelContext) {
        for name in [ModelContext.willSave, ModelContext.didSave] {
            tokens.append(NotificationCenter.default.addObserver(forName: name, object: context, queue: nil) { [unowned self] note in
                all.append((note.name, note.userInfo))
            })
        }
    }
    deinit { tokens.forEach { NotificationCenter.default.removeObserver($0) } }
    var order: [Notification.Name] { all.map { $0.name } }
    func identifiers(_ key: ModelContext.NotificationKey) -> Set<PersistentIdentifier>? {
        (all.last?.info?[key.rawValue] as? [PersistentIdentifier]).map { Set($0) }
    }
    func forget() { all = [] }
}
let both = [ModelContext.willSave, ModelContext.didSave]

func memory(_ types: [any PersistentModel.Type] = [Owner.self]) throws -> ModelContainer {
    try ModelContainer(for: Schema(types), configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
}
/// What the DefaultStore of `container` holds for a model.
func row(_ container: ModelContainer, _ model: some PersistentModel) throws -> [String: StoredValue]? {
    let identifier = model.persistentModelID
    let store = container.datastoresByIdentifier[identifier.storeIdentifier ?? ""] as? DefaultStore
    return try store?.cachedSnapshots(for: [identifier], editingState: EditingState())[identifier]?.values
}
func quiet(_ context: ModelContext) -> Bool {
    context.insertedModelsArray.isEmpty && context.changedModelsArray.isEmpty && context.deletedModelsArray.isEmpty && !context.hasChanges
}
func id(_ model: some PersistentModel) -> PersistentIdentifier { model.persistentModelID }
func unregistered<T: PersistentModel>(_ context: ModelContext, _ type: T.Type, _ identifier: PersistentIdentifier) -> Bool {
    let found: T? = context.registeredModel(for: identifier)
    if case .none = found { return true }
    return false
}

func inserting() throws {
    let container = try memory()
    let context = ModelContext(container)
    let heard = Heard(context)
    try context.save()
    let dropped = Owner("x")
    context.insert(dropped)
    context.delete(dropped)
    try context.save()
    check(heard.all.isEmpty, "a save with nothing pending posts nothing")

    let ada = Owner("Ada"), rex = Pet("Rex")
    ada.pets = [rex]
    context.insert(ada)
    let temporary = id(ada)
    try context.save()
    check(quiet(context), "a saved insert is no longer pending")
    check(id(ada) != temporary && id(ada).storeIdentifier != nil && id(rex).storeIdentifier != nil, "identifiers become permanent")
    check((context.registeredModel(for: id(ada)) as Owner?) === ada && unregistered(context, Owner.self, temporary), "registered under it alone")
    check(try row(container, ada)?["pets"] == .refs([id(rex)]) && row(container, rex)?["owner"] == .ref(id(ada)), "the store holds both sides")
    check(ada.pets.first === rex && rex.owner === ada && ada.name == "Ada", "and the models read as before")
    check(heard.order == both && heard.all.first?.info == nil, "willSave, then didSave")
    check(heard.identifiers(.insertedIdentifiers) == [id(ada), id(rex)], "the inserted identifiers are the permanent ones")
    check(heard.identifiers(.updatedIdentifiers) == [] && heard.identifiers(.deletedIdentifiers) == [], "and nothing else")

    heard.forget()
    try context.save()
    check(heard.all.isEmpty, "a second save has nothing to do")

    ada.name = "Grace"
    try context.save()
    check(try row(container, ada)?["name"] == .string("Grace") && quiet(context) && ada.name == "Grace", "an edit is stored")
    check(heard.identifiers(.updatedIdentifiers) == [id(ada)] && heard.identifiers(.insertedIdentifiers) == [], "and reported as updated")
    check((ada.persistentBackingData as! ModelBackingData<Owner>).changed.isEmpty, "nothing stays marked changed")
    context.rollback()
    check(ada.name == "Grace", "rollback keeps what was saved")
}

do {
    try inserting()
} catch {
    check(false, "unexpected error: \(error)")
}
if failures == 0 { print("PASS: \(marker)") } else { print("FAILED: \(failures) checks"); exit(1) }
