// SPDX-License-Identifier: Apache-2.0
// AppIntents: modes, display representations, descriptions, dialogs and the display and identifier protocols.
// States Darling's behaviour where overlays/AppIntents/PROBES.md is open.
// Marker: SWIFTOVL-APPINTENTS-4C1A
import Darwin
import Foundation
import AppIntents

let marker = "SWIFTOVL-APPINTENTS-4C1A"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s10AppIntents27TypeDisplayRepresentationVMa"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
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
let plain = parts("Done")
check((plain["full"] as? LocalizedStringResource)?.key == "Done", "a literal dialog is the full text")
check(plain["supporting"] as? LocalizedStringResource? == .some(nil) && plain["systemImageName"] as? String? == .some(nil),
      "a literal dialog has no supporting text or image")
let spoken = parts(IntentDialog(full: "Saved note", supporting: "Saved", systemImageName: "checkmark"))
check((spoken["supporting"] as? LocalizedStringResource?)??.key == "Saved" && spoken["systemImageName"] as? String? == .some("checkmark"),
      "full, supporting text and symbol are kept")
let fullOnly = parts(IntentDialog(full: "Saved", supporting: "S"))
check((fullOnly["full"] as? LocalizedStringResource)?.key == "Saved" && (fullOnly["supporting"] as? LocalizedStringResource?)??.key == "S"
    && fullOnly["systemImageName"] as? String? == .some(nil), "full and supporting without a symbol")
let withSymbol = parts(IntentDialog(full: "Saved", systemImageName: "star"))
check(withSymbol["supporting"] as? LocalizedStringResource? == .some(nil) && withSymbol["systemImageName"] as? String? == .some("star"),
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

print(failures == 0 ? "PASS: \(marker)" : "FAILED: \(marker): \(failures) checks")
exit(failures == 0 ? 0 : 1)
