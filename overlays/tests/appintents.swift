// SPDX-License-Identifier: Apache-2.0
// AppIntents: modes, display representations, descriptions, dialogs and the display and identifier protocols.
// States Darling's behaviour where overlays/AppIntents/PROBES.md is open.
// Marker: SWIFTOVL-APPINTENTS-4C1A
import Darwin
import Foundation
@testable import AppIntents

let marker = "SWIFTOVL-APPINTENTS-4C1A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s10AppIntents25TypeDisplayRepresentationVMa"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
} else {
    check(false, "the library that defines TypeDisplayRepresentation is found")
}

// Small enums.
let policies: [IntentAuthenticationPolicy] = [.alwaysAllowed, .requiresAuthentication, .requiresLocalDeviceAuthentication]
check(Set(policies).count == 3, "the three authentication policies are distinct")
check(policies.allSatisfy { $0 == $0 && $0.hashValue == $0.hashValue }, "a policy equals itself and hashes stably")
check(EntityQueryComparatorMode.and != EntityQueryComparatorMode.or, "comparator modes differ")

check(IntentCollectionSize(exactly: 3) == 3, "an exact size equals the integer literal")
check(IntentCollectionSize(min: 1, max: 3) != IntentCollectionSize(min: 1, max: 4), "sizes with different maxima differ")
check(IntentCollectionSize(min: 2, max: 2) == IntentCollectionSize(exactly: 2), "min == max is the exact size")

// IntentModes.
let background = IntentModes.background
let foreground = IntentModes.foreground
check(background != foreground, "background and foreground differ")
check(!background.contains(foreground) && !foreground.contains(background), "neither mode contains the other")
let both: IntentModes = [.background, .foreground]
check(both.contains(background) && both.contains(foreground), "an option set of both contains each")
check(both.subtracting(.background) == foreground, "removing background leaves foreground")
check(IntentModes.foreground(.immediate) != IntentModes.foreground(.deferred), "foreground modes differ by ForegroundMode")
check(IntentModes.foreground == IntentModes.foreground(.immediate), "plain foreground is the immediate mode")
check(IntentModes.foreground(.dynamic).rawValue != IntentModes.foreground(.deferred).rawValue, "dynamic and deferred have different raw values")
check(IntentModes.Current.background != IntentModes.Current.foreground, "current modes differ")
check(!IntentModes.Current.background.canContinueInForeground && IntentModes.Current.foreground.canContinueInForeground,
      "nothing can bring the app forward on Darling: background is false, foreground true")
check(IntentModes.Current.background.debugDescription != IntentModes.Current.foreground.debugDescription, "current modes describe differently")
// IntentCollectionSize traps on min > max (precondition); a trap cannot be checked without ending the run, so it is documented here.
check(Set([IntentModes.ForegroundMode.immediate, .deferred, .dynamic]).count == 3, "three distinct ForegroundMode values")
check(IntentModes(rawValue: both.rawValue) == both, "rawValue round trips")

// TypeDisplayRepresentation and IntentDescription.
let typeName: TypeDisplayRepresentation = "Note"
check(typeName.name.key == "Note" && typeName.numericFormat == nil && typeName.synonyms.isEmpty, "string literal sets only the name")
let typeFull = TypeDisplayRepresentation(name: "Note", numericFormat: "\("n") notes", synonyms: ["Memo"])
check(typeFull.numericFormat != nil && typeFull.synonyms.count == 1 && typeFull.synonyms[0].key == "Memo", "name, numeric format and synonyms are kept")

let description: IntentDescription = "Adds a note"
check(description.descriptionText.key == "Adds a note" && description.categoryName == nil && description.searchKeywords.isEmpty
    && description.resultValueName == nil, "string literal sets only the description")
let describedFully = IntentDescription("Adds", categoryName: "Notes", searchKeywords: ["add", "new"], resultValueName: "Note")
check(describedFully.categoryName?.key == "Notes" && describedFully.searchKeywords.count == 2
    && describedFully.resultValueName?.key == "Note", "category, keywords and result name are kept")

let basic = TypeDisplayRepresentation(name: "Tag", numericFormat: "\("n") tags")
check(basic.name.key == "Tag" && basic.numericFormat != nil && basic.synonyms.isEmpty, "name and numeric format init leaves synonyms empty")
let threeArg = IntentDescription("Adds", categoryName: "Notes", searchKeywords: ["add"])
check(threeArg.categoryName?.key == "Notes" && threeArg.searchKeywords.count == 1 && threeArg.resultValueName == nil,
      "three-argument description has no result name")

// IntentDialog keeps its parts (read by reflection; the stored properties are internal).
func parts(_ dialog: IntentDialog) -> [String: Any] {
    Dictionary(uniqueKeysWithValues: Mirror(reflecting: dialog).children.compactMap { child in child.label.map { ($0, child.value) } })
}
// The property is stored and holds nil. `parts[name] as? T? == .some(nil)` is false for a nil Optional held in Any.
func isNil(_ parts: [String: Any], _ name: String) -> Bool {
    guard let value = parts[name] else { return false }
    let mirror = Mirror(reflecting: value)
    return mirror.displayStyle == .optional && mirror.children.isEmpty
}
let plain = parts("Done")
check((plain["full"] as? LocalizedStringResource)?.key == "Done", "a literal dialog is the full text")
check(isNil(plain, "supporting") && isNil(plain, "systemImageName"),
      "a literal dialog has no supporting text or image")
let spoken = parts(IntentDialog(full: "Saved note", supporting: "Saved", systemImageName: "checkmark"))
check((spoken["supporting"] as? LocalizedStringResource?)??.key == "Saved" && spoken["systemImageName"] as? String? == .some("checkmark"),
      "full, supporting text and symbol are kept")
let fullOnly = parts(IntentDialog(full: "Saved", supporting: "S"))
check((fullOnly["full"] as? LocalizedStringResource)?.key == "Saved" && (fullOnly["supporting"] as? LocalizedStringResource?)??.key == "S"
    && isNil(fullOnly, "systemImageName"), "full and supporting without a symbol")
let withSymbol = parts(IntentDialog(full: "Saved", systemImageName: "star"))
check(isNil(withSymbol, "supporting") && withSymbol["systemImageName"] as? String? == .some("star"),
      "full and symbol without supporting text")
let interpolated: IntentDialog = "Saved \("three") notes"
check((parts(interpolated)["full"] as? LocalizedStringResource)?.key == "Saved %@ notes", "interpolation builds a localization key")

// DisplayRepresentation and its image.
let title: DisplayRepresentation = "Groceries"
check(title.title.key == "Groceries" && title.subtitle == nil && title.image == nil && title.synonyms.isEmpty, "string literal sets only the title")
check(title == DisplayRepresentation(title: "Groceries"), "equal titles are equal")
check(title != DisplayRepresentation(title: "Groceries", subtitle: "List"), "a subtitle changes equality")
check(title != DisplayRepresentation(title: "Groceries", synonyms: ["Food"]), "synonyms change equality")
let symbol = DisplayRepresentation.Image(systemName: "cart")
check(symbol == DisplayRepresentation.Image(systemName: "cart"), "the same symbol is equal")
check(symbol != DisplayRepresentation.Image(named: "cart"), "a symbol and a named image differ")
check(symbol != DisplayRepresentation.Image(systemName: "cart", isTemplate: true), "isTemplate changes equality")
check(DisplayRepresentation.Image(data: Data([1, 2]), displayStyle: .circular) != DisplayRepresentation.Image(data: Data([1, 2])),
      "a circular style differs from the default")
check(DisplayRepresentation.Image(data: Data([1, 2]), displayStyle: .default) == DisplayRepresentation.Image(data: Data([1, 2])),
      "the default style is the plain initializer")
let location = URL(string: "https://example.com/a.png")!
check(DisplayRepresentation.Image(url: location) != DisplayRepresentation.Image(url: location, width: 8, height: 8), "a size changes equality")
check(DisplayRepresentation.Image(url: location, width: 8, height: 8) == DisplayRepresentation.Image(url: location, width: 8, height: 8),
      "equal sizes are equal")
check(DisplayRepresentation(title: "A", image: symbol) != title && DisplayRepresentation(title: "Groceries", image: symbol) != title,
      "an image changes equality")

for style in [DisplayRepresentation.Image.DisplayStyle.circular, .default] {
    let plainData = DisplayRepresentation.Image(data: Data([9]))
    let styledData = DisplayRepresentation.Image(data: Data([9]), displayStyle: style)
    check((styledData == plainData) == (style == .default), "data image with style equals plain only for default")
    check((DisplayRepresentation.Image(named: "n", displayStyle: style) == DisplayRepresentation.Image(named: "n")) == (style == .default),
          "named image style")
    check((DisplayRepresentation.Image(url: location, displayStyle: style) == DisplayRepresentation.Image(url: location)) == (style == .default),
          "url image style")
    check((DisplayRepresentation.Image(url: location, width: 1, height: 2, displayStyle: style)
        == DisplayRepresentation.Image(url: location, width: 1, height: 2)) == (style == .default), "sized url image style")
}
let sources = [symbol, DisplayRepresentation.Image(named: "x", isTemplate: false, displayStyle: .circular),
               DisplayRepresentation.Image(data: Data([1, 2, 3])), DisplayRepresentation.Image(url: location, width: 4, height: 5, isTemplate: true)]
for source in sources {
    let decoded = try? JSONDecoder().decode(DisplayRepresentation.Image.self, from: JSONEncoder().encode(source))
    check(decoded == source, "an image round trips through JSON")
}

// Protocols.
struct Folder: DisplayRepresentable, PersistentlyIdentifiable {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Folder" }
    var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}
let folder = Folder(name: "Inbox")
check(folder.localizedStringResource == folder.displayRepresentation.title, "an instance resource is its display title")
check(Folder.persistentIdentifier.hasSuffix("Folder"), "the default persistent identifier names the type")
check(Folder.typeDisplayRepresentation.name.key == "Folder", "the type representation is read through the protocol")

enum Priority: String, StaticDisplayRepresentable {
    case low, high, unlisted
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Priority" }
    static var caseDisplayRepresentations: [Priority: DisplayRepresentation] { [.low: "Low", .high: "High"] }
}
struct Both: InstanceDisplayRepresentable, CaseDisplayRepresentable {
    static var caseDisplayRepresentations: [Both: DisplayRepresentation] { [Both(): "from case"] }
    var displayRepresentation: DisplayRepresentation { "from instance" }
    static var allCases: [Both] { [Both()] }
}
extension Both: Hashable {}
check(Both().localizedStringResource.key == "from instance", "a type that is both uses its instance representation")
check(Priority.low.localizedStringResource.key == "Low" && Priority.high.localizedStringResource.key == "High", "a case resource is its display title")
check(Priority.unlisted.localizedStringResource.key == "unlisted", "a case without a representation is named by its description")

check("abc".entityIdentifierString == "abc" && String.entityIdentifier(for: "abc") == "abc", "String identifiers are the string")
let uuid = UUID()
check(uuid.entityIdentifierString == uuid.uuidString && UUID.entityIdentifier(for: uuid.uuidString) == uuid, "UUID identifiers round trip")
check(UUID.entityIdentifier(for: "not a uuid") == nil, "a malformed UUID gives nil")
check(42.entityIdentifierString == "42" && Int.entityIdentifier(for: "42") == 42 && Int.entityIdentifier(for: "4x") == nil, "Int identifiers round trip")
check(Float.entityIdentifier(for: (1.5 as Float).entityIdentifierString) == 1.5 && Float.entityIdentifier(for: "x") == nil, "Float identifiers round trip")

// BEGIN errors-confirmation
func fields(_ value: Any) -> [String: Any] {
    Dictionary(uniqueKeysWithValues: Mirror(reflecting: value).children.compactMap { child in child.label.map { ($0, child.value) } })
}
func key(_ resource: Any?) -> String? { (resource as? LocalizedStringResource)?.key }

// AppIntentError.
let errors2: [(String, AppIntentError)] = [
    ("restartPerform", .restartPerform),
    ("signin", AppIntentError.UserActionRequired.signin), ("accountSetup", AppIntentError.UserActionRequired.accountSetup),
    ("confirmation", AppIntentError.UserActionRequired.confirmation),
    ("siri", AppIntentError.PermissionRequired.siri), ("localNetwork", AppIntentError.PermissionRequired.localNetwork),
    ("bluetooth", AppIntentError.PermissionRequired.bluetooth), ("photos", AppIntentError.PermissionRequired.photos),
    ("contacts", AppIntentError.PermissionRequired.contacts), ("location", AppIntentError.PermissionRequired.location()),
    ("locationPrecise", AppIntentError.PermissionRequired.location(precise: true)),
    ("networkFailure", AppIntentError.Unrecoverable.networkFailure), ("partialFailure", AppIntentError.Unrecoverable.partialFailure),
    ("notAllowed", AppIntentError.Unrecoverable.notAllowed), ("unknown", AppIntentError.Unrecoverable.unknown),
    ("unsupportedOnDevice", AppIntentError.Unrecoverable.unsupportedOnDevice),
    ("featureCurrentlyRestricted", AppIntentError.Unrecoverable.featureCurrentlyRestricted),
    ("entityNotFound", AppIntentError.Unrecoverable.entityNotFound),
]
check(errors2.allSatisfy { $0.1 == $0.1 }, "each error equals itself")
var allDistinct = true
for (i, a) in errors2.enumerated() { for (j, b) in errors2.enumerated() where i != j && a.1 == b.1 { allDistinct = false } }
check(allDistinct, "the 17 error constants are pairwise distinct")
check(errors2.allSatisfy { $0.1.description == "AppIntentError.\($0.0)" }, "each description names its constant")
check(errors2.allSatisfy { $0.1.localizedStringResource.key == $0.1.description }, "the resource is the description")
check(AppIntentError.PermissionRequired.location() == AppIntentError.PermissionRequired.location(precise: false), "location defaults to imprecise")
check(AppIntentError.PermissionRequired.location(precise: true) != AppIntentError.PermissionRequired.location(precise: false), "precise location differs")
var caught = false
do { throw AppIntentError.restartPerform } catch let error as AppIntentError { caught = error == .restartPerform } catch {}
check(caught, "a thrown error is caught as AppIntentError and still equals the constant")

// ConfirmationActionName.
let named: [ConfirmationActionName] = [.add, .addData, .book, .buy, .call, .checkIn, .continue, .create, .do, .download, .filter, .find, .get,
    .go, .log, .open, .order, .pay, .play, .playSound, .post, .request, .run, .search, .send, .set, .share, .start, .startNavigation, .toggle,
    .turnOff, .turnOn, .view]
let accepts = named.compactMap { key(fields($0)["acceptLabel"]) }
check(accepts.count == named.count && Set(accepts).count == named.count, "the 33 named actions have distinct accept labels")
check(key(fields(ConfirmationActionName.turnOn)["acceptLabel"]) == "Turn On" && key(fields(ConfirmationActionName.checkIn)["acceptLabel"]) == "Check In",
      "multi-word actions are spaced")
check(named.allSatisfy { key(fields($0)["denyLabel"]) == "Cancel" && fields($0)["destructive"] as? Bool == false }, "named actions cancel and are not destructive")
let custom = ConfirmationActionName.custom(acceptLabel: "Erase", acceptAlternatives: ["Wipe", "Clear"], denyLabel: "Keep", denyAlternatives: ["Stay"], destructive: true)
let customFields = fields(custom)
check(key(customFields["acceptLabel"]) == "Erase" && key(customFields["denyLabel"]) == "Keep" && customFields["destructive"] as? Bool == true,
      "custom keeps labels and the destructive flag")
check((customFields["acceptAlternatives"] as? [LocalizedStringResource])?.map(\.key) == ["Wipe", "Clear"]
    && (customFields["denyAlternatives"] as? [LocalizedStringResource])?.map(\.key) == ["Stay"], "custom keeps both alternative lists")
check(fields(ConfirmationActionName.custom(acceptLabel: "A", acceptAlternatives: [], denyLabel: "B", denyAlternatives: []))["destructive"] as? Bool == false,
      "custom is not destructive by default")

// ConfirmationConditions and InputConnectionBehavior.
check(ConfirmationConditions.lowConfidenceSource.rawValue == 1 && ConfirmationConditions([]).isEmpty, "the condition is bit 0 and the empty set is empty")
check(ConfirmationConditions([.lowConfidenceSource]).contains(.lowConfidenceSource) && ConfirmationConditions(rawValue: 1) == .lowConfidenceSource,
      "the option set contains its condition and rebuilds from the raw value")
check(ConfirmationConditions([.lowConfidenceSource]).subtracting(.lowConfidenceSource).isEmpty, "removing the condition empties the set")
let behaviors: [InputConnectionBehavior] = [.default, .never, .connectToPreviousIntentResult]
check(Set(behaviors.map { String(describing: $0) }).count == 3 && InputConnectionBehavior.default == .default && InputConnectionBehavior.never != .default,
      "the three behaviors are distinct")
// END errors-confirmation

// BEGIN resolvers
func blocking<T: Sendable>(_ body: @escaping @Sendable () async -> T) -> T {
    let box = ResultBox<T>()
    let done = DispatchSemaphore(value: 0)
    Task { box.value = await body(); done.signal() }
    done.wait()
    return box.value!
}
final class ResultBox<T>: @unchecked Sendable { var value: T? }
func specificationCount<V: _IntentValue>(_ type: V.Type) -> Int { var n = 0; for _ in V.defaultResolverSpecification { n += 1 }; return n }
func context<V: _IntentValue & Sendable>(_ type: V.Type, optional: Bool = false) -> IntentParameterContext<V> {
    IntentParameterContext<V>(isOptional: optional, title: "Title")
}

check(EmptyResolverSpecification<Int>() == EmptyResolverSpecification<Int>(), "empty specifications are equal")
check(Set([EmptyResolverSpecification<Int>(), EmptyResolverSpecification<Int>()]).count == 1, "empty specifications hash alike")
check(Array(EmptyResolverSpecification<String>()).isEmpty, "an empty specification has no resolvers")
check(specificationCount(Bool.self) == 0 && specificationCount(Int.self) == 0 && specificationCount(Date.self) == 0
    && specificationCount(Measurement<UnitLength>.self) == 0 && specificationCount([Int].self) == 0 && specificationCount(Set<Int>.self) == 0,
      "default specifications of the standard types are empty (P18)")
check(specificationCount(Calendar.RecurrenceRule.self) == 0 && Calendar.RecurrenceRule.ValueType.self == Calendar.RecurrenceRule.self,
      "a recurrence rule is an intent value")
check(Optional<Int>.UnwrappedType.self == Int.self && Optional<Int>.ValueType.self == Int.self, "an optional unwraps to its wrapped type")
check([Int].ValueType.self == Int.self && [Int].UnwrappedType.self == [Int].self, "an array's value type is its element")
check([1, 2, 3].sequence == [1, 2, 3] && Set([4]).sequence == Set([4]), "a sequence value is its own sequence")
check(Bool.ValueType.self == Bool.self && URL.UnwrappedType.self == URL.self && AttributedString.ValueType.self == AttributedString.self,
      "standard types are their own value types")
func lower<V: RangeComparableProperty>(_ a: V, _ b: V) -> Bool { a < b }
check(lower(3, 4) && !lower(4, 3) && lower(1.5, 2.5) && !lower(2.5, 1.5), "Int and Double are range comparable")

let boolContext = context(Bool.self)
check(!boolContext.isOptional && boolContext.title.key == "Title", "a context keeps its flag and title")
check(context(Bool.self, optional: true).isOptional, "a context can be optional")
check(blocking { try? await BoolFromStringResolver().resolve(from: " YES ", context: boolContext) } == .some(true), "yes reads as true")
check(blocking { try? await BoolFromStringResolver().resolve(from: "0", context: boolContext) } == .some(false), "0 reads as false")
enum Outcome<T: Sendable>: Sendable { case value(T?), thrown }
func outcome<T: Sendable>(_ body: @escaping @Sendable () async throws -> T?) -> Outcome<T> {
    blocking { do { return .value(try await body()) } catch { return .thrown } }
}
func isNilWithoutThrow<T: Sendable>(_ result: Outcome<T>) -> Bool { if case .value(let v) = result { return v == nil } else { return false } }
check(isNilWithoutThrow(outcome { try await BoolFromStringResolver().resolve(from: "maybe", context: boolContext) }), "unknown text is nil and does not throw")
// The URL resolver is defined as Foundation's own parse (P22), so it is checked against URL(string:) and not against fixed text.
for text in ["https://example.com/a", "no scheme", "a b", "", "http://exa mple.com", "file:///tmp/x"] {
    let resolved = outcome { try await URLFromStringResolver().resolve(from: text, context: context(URL.self)) }
    var matches = false
    if case .value(let url) = resolved { matches = url == URL(string: text) }
    check(matches, "URL resolver matches URL(string:) for \(text.debugDescription)")
}
check(blocking { try? await AttributedStringFromStringResolver().resolve(from: "hi", context: context(AttributedString.self)) }
    == .some(AttributedString("hi")), "text becomes an attributed string")
check(blocking { try? await StringFromDoubleResolver().resolve(from: 1.5, context: context(String.self)) } == .some("1.5"), "a double becomes text")
check(blocking { try? await StringFromIntResolver<Int, String>().resolve(from: 42, context: context(String.self)) } == .some("42"), "an int becomes text")
check(BoolFromStringResolver() == BoolFromStringResolver() && Set([URLFromStringResolver(), URLFromStringResolver()]).count == 1,
      "resolvers are equal and hash alike")
// END resolvers

// BEGIN appenum
enum Fruit: String, AppEnum {
    case apple, pear
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Fruit" }
    static var caseDisplayRepresentations: [Fruit: DisplayRepresentation] { [.apple: "Apple", .pear: "Pear"] }
}
check(Fruit.persistentIdentifier.hasSuffix("Fruit"), "an AppEnum is persistently identified by its type name")
check(Fruit.typeDisplayRepresentation.name.key == "Fruit" && Fruit.apple.localizedStringResource.key == "Apple", "an AppEnum is displayed by its cases")
check(Fruit.ValueType.self == Fruit.self && Fruit.UnwrappedType.self == Fruit.self, "an AppEnum is its own value type")
check(specificationCount(Fruit.self) == 0, "an AppEnum's default specification is empty (P23)")
check(Fruit(rawValue: "pear") == .pear && Fruit.apple.rawValue == "apple" && Fruit.allCases.count == 2, "an AppEnum is raw representable and iterable")
check(Optional<Fruit>.UnwrappedType.self == Fruit.self && [Fruit].ValueType.self == Fruit.self, "optionals and arrays of an AppEnum are intent values")
struct Count: AppValue {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Count" }
    static var defaultResolverSpecification: some ResolverSpecification { EmptyResolverSpecification<Count>() }
}
check(Count.persistentIdentifier.hasSuffix("Count") && Count.ValueType.self == Count.self, "a plain AppValue gets the defaults")
// END appenum

// BEGIN dependencies
struct Service: Sendable, Equatable { let id: Int }
final class CallCounter: @unchecked Sendable { var calls = 0 }
let manager = AppDependencyManager()
manager.add(dependency: Service(id: 1))
manager.add(key: "named", dependency: Service(id: 2))
let counter = CallCounter()
manager.add(key: "counted", dependency: { counter.calls += 1; return Service(id: 5) }() as Service)
manager.add(key: "async", dependency: { () async throws -> Service in Service(id: 4) })
manager.add(key: "failing", dependency: { () async throws -> Service in throw CocoaError(.fileNoSuchFile) })
manager.add(key: "wrongType", dependency: 7 as Int)
check(AppDependency<Service>(manager: manager).wrappedValue == Service(id: 1), "a dependency registered by type is read by type")
check(AppDependency<Service>(key: "named", manager: manager).wrappedValue == Service(id: 2), "a dependency registered by key is read by key")
check(AppDependency<Service>(key: "async", manager: manager).wrappedValue == Service(id: 4), "an asynchronous provider is read synchronously")
check(AppDependency<Service>(key: "none", manager: manager, default: Service(id: 9)).wrappedValue == Service(id: 9), "an unregistered key falls back to the default")
check(AppDependency<Service>(key: "named", manager: manager, default: Service(id: 9)).wrappedValue == Service(id: 2), "a registered dependency wins over the default")
check(AppDependency<Service>(key: "none", manager: manager, default: { () async throws -> Service in Service(id: 8) }).wrappedValue == Service(id: 8),
      "an asynchronous default is awaited")
let cached = AppDependency<Service>(key: "counted", manager: manager)
check(cached.wrappedValue == cached.wrappedValue && counter.calls == 1, "a provider runs once (P24)")
let writable = AppDependency<Service>(manager: manager)
writable.wrappedValue = Service(id: 6)
check(writable.wrappedValue == Service(id: 6) && AppDependency<Service>(manager: manager).wrappedValue == Service(id: 1), "assigning overrides one wrapper only")
check(writable.projectedValue === writable, "the projected value is the wrapper")

func failure(_ key: AnyHashable, as type: Int.Type = Int.self) -> String {
    blocking {
        do { _ = try await manager.resolve(key, as: type); return "none" }
        catch AppDependencyManager.Error<Int>.failedToRetrieveDependency { return "retrieve" }
        catch AppDependencyManager.Error<Int>.failedToLoadDependency { return "load" }
        catch AppDependencyManager.Error<Int>.incorrectDependencyType { return "type" }
        catch { return "other" }
    }
}
check(failure("missing") == "retrieve", "an unregistered key fails to retrieve")
check(failure("failing") == "load", "a provider that throws fails to load")
check(failure("named") == "type", "a value of another type is the wrong type")
check(failure("wrongType") == "none", "a value of the asked type resolves")
check(AppDependencyManager.Error<Int>.failedToRetrieveDependency("k", Int.self).errorDescription?.isEmpty == false
    && AppDependencyManager.Error<Int>.incorrectDependencyType("k", Int.self, String.self).errorDescription?.isEmpty == false, "errors describe themselves")
check(AppDependencyManager.shared === AppDependencyManager.shared && AppDependencyManager.shared !== manager, "the shared manager is one instance")
final class LockedCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    func bump() { lock.lock(); count += 1; lock.unlock() }
    var calls: Int { lock.lock(); defer { lock.unlock() }; return count }
}
let throwingProvider: @Sendable () throws -> Service = { throw CocoaError(.fileNoSuchFile) }
let plainProvider: @Sendable () throws -> Service = { Service(id: 11) }
manager.add(key: "syncOK", dependency: plainProvider)
manager.add(key: "syncThrows", dependency: throwingProvider)
check(AppDependency<Service>(key: "syncOK", manager: manager).wrappedValue == Service(id: 11), "a throwing synchronous provider returns its value")
func serviceFailure(_ key: AnyHashable) -> String {
    blocking {
        do { _ = try await manager.resolve(key, as: Service.self); return "none" }
        catch AppDependencyManager.Error<Service>.failedToLoadDependency { return "load" }
        catch { return "other" }
    }
}
check(serviceFailure("syncThrows") == "load", "a throwing synchronous provider fails to load")
manager.add(key: "again", dependency: Service(id: 1))
check(AppDependency<Service>(key: "again", manager: manager).wrappedValue == Service(id: 1), "a first registration is read")
manager.add(key: "again", dependency: Service(id: 2))
check(AppDependency<Service>(key: "again", manager: manager).wrappedValue == Service(id: 2), "registering again replaces the loaded value")
manager.add(key: "race", dependency: { () async throws -> Service in try await Task.sleep(nanoseconds: 300_000_000); return Service(id: 20) })
let slowRead = Task { try await manager.resolve("race", as: Service.self) }
blocking { try? await Task.sleep(nanoseconds: 80_000_000) }
manager.add(key: "race", dependency: Service(id: 21))
blocking { _ = try? await slowRead.value }
check(AppDependency<Service>(key: "race", manager: manager).wrappedValue == Service(id: 21), "a load that began before a new registration does not outlive it")
let asyncCalls = LockedCounter()
manager.add(key: "once", dependency: { () async throws -> Service in asyncCalls.bump(); try await Task.sleep(nanoseconds: 150_000_000); return Service(id: 30) })
let reads: [Int] = blocking {
    await withTaskGroup(of: Int.self) { group in
        for _ in 0..<8 { group.addTask { (try? await manager.resolve("once", as: Service.self))?.id ?? -1 } }
        var ids: [Int] = []
        for await id in group { ids.append(id) }
        return ids
    }
}
check(reads == Array(repeating: 30, count: 8) && asyncCalls.calls == 1, "concurrent first reads run the provider once")
let immediateCalls = LockedCounter()
manager.add(key: "immediateOnce", dependency: { immediateCalls.bump(); return Service(id: 31) }() as Service)
_ = AppDependency<Service>(key: "immediateOnce", manager: manager).wrappedValue
check(AppDependency<Service>(key: "immediateOnce", manager: manager).wrappedValue == Service(id: 31) && immediateCalls.calls == 1, "an immediate provider is read without waiting and runs once")
check(AppDependencyManager.Error<Int>.failedToRetrieveDependency("alpha", Int.self).errorDescription?.contains("alpha") == true
    && AppDependencyManager.Error<Int>.failedToLoadDependency("beta", Int.self).errorDescription?.contains("beta") == true
    && AppDependencyManager.Error<Int>.incorrectDependencyType("gamma", Int.self, String.self).errorDescription?.contains("gamma") == true, "every error names its key")
let attempts = LockedCounter()
manager.add(key: "flaky", dependency: { () async throws -> Service in
    attempts.bump()
    try await Task.sleep(nanoseconds: 100_000_000)
    if attempts.calls == 1 { throw CocoaError(.fileNoSuchFile) }
    return Service(id: 40)
})
let failedReads: [String] = blocking {
    await withTaskGroup(of: String.self) { group in
        for _ in 0..<6 { group.addTask { do { _ = try await manager.resolve("flaky", as: Service.self); return "ok" } catch { return "load" } } }
        var outcomes: [String] = []
        for await outcome in group { outcomes.append(outcome) }
        return outcomes
    }
}
check(failedReads == Array(repeating: "load", count: 6) && attempts.calls == 1, "concurrent readers of a failing provider run it once")
check(AppDependency<Service>(key: "flaky", manager: manager).wrappedValue == Service(id: 40) && attempts.calls == 2, "a failed load is retried on the next read")
check(AppDependency<Service>(key: "flaky", manager: manager).wrappedValue == Service(id: 40) && attempts.calls == 2, "and then kept")
let lateEntry = AppDependencyManager.Entry(.suspending { Service(id: 50) })
func pendingTask(_ entry: AppDependencyManager.Entry) -> Task<any Sendable, any Error>? {
    if case .pending(let task) = entry.lookup() { return task }
    return nil
}
let first = pendingTask(lateEntry)!
lateEntry.settle(first, value: nil)
let second = pendingTask(lateEntry)!
lateEntry.settle(first, value: nil)
check(first != second && pendingTask(lateEntry)! == second, "a late waiter of a failed attempt does not reset the newer attempt")
/// Runs `body` on its own thread and gives up after `seconds`, so a deadlock fails a check instead of hanging the run.
func completes<T: Sendable>(within seconds: Double, _ body: @escaping @Sendable () -> T) -> T? {
    let box = ResultBox<T>(); let done = DispatchSemaphore(value: 0)
    Thread.detachNewThread { box.value = body(); done.signal() }
    return done.wait(timeout: .now() + seconds) == .success ? box.value : nil
}
let slowGate = DispatchSemaphore(value: 0)
let slowManager = AppDependencyManager()
slowManager.add(key: "slow", dependency: { slowGate.wait(); return Service(id: 60) }() as Service)
slowManager.add(key: "free", dependency: Service(id: 61))
let slowStarted = DispatchSemaphore(value: 0)
Thread.detachNewThread { slowStarted.signal(); _ = AppDependency<Service>(key: "slow", manager: slowManager).wrappedValue }
slowStarted.wait()
Thread.sleep(forTimeInterval: 0.3)
let freeRead = completes(within: 3) { AppDependency<Service>(key: "free", manager: slowManager).wrappedValue }
check(freeRead == Service(id: 61), "a running provider does not block reads of other dependencies")
slowGate.signal()
struct Holder: _SupportsAppDependencies {
    @Dependency var service: Service
}
check(Holder.Dependency<Service>.self == AppDependency<Service>.self, "a dependency user names AppDependency as Dependency")
manager.add(key: "freshAsync", dependency: { () async throws -> Service in try await Task.sleep(nanoseconds: 50_000_000); return Service(id: 71) })
manager.add(key: "outer", dependency: AppDependency<Service>(key: "freshAsync", manager: manager).wrappedValue)
let outerRead = completes(within: 5) { AppDependency<Service>(key: "outer", manager: manager).wrappedValue }
check(outerRead == Service(id: 71), "an immediate provider may read a suspending dependency")
// END dependencies

print(failures == 0 ? "PASS: \(marker)" : "FAILED: \(marker): \(failures) checks")
exit(failures == 0 ? 0 : 1)
