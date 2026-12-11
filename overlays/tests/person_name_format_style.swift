// PersonNameComponents.FormatStyle, formatted() and init(_:) through the Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var name = PersonNameComponents()
name.namePrefix = "Dr."
name.givenName = "Johnathan"
name.middleName = "Maple"
name.familyName = "Appleseed"
name.nameSuffix = "Esq."
name.nickname = "Johnny"

let en = Locale(identifier: "en_US")
func f(_ style: PersonNameComponents.FormatStyle.Style, _ n: PersonNameComponents = name, _ l: Locale = en) -> String {
    n.formatted(PersonNameComponents.FormatStyle(style: style, locale: l))
}
check(f(.short) == "Johnny", "short: \(f(.short))")
check(f(.medium) == "Johnny Appleseed", "medium: \(f(.medium))")
check(f(.long) == "Dr. Johnathan Maple Appleseed Esq.", "long: \(f(.long))")
check(f(.abbreviated) == "JA", "abbreviated: \(f(.abbreviated))")

var plain = PersonNameComponents()
plain.givenName = "Ada"
plain.familyName = "Lovelace"
check(f(.short, plain) == "Ada" && f(.medium, plain) == "Ada Lovelace" && f(.abbreviated, plain) == "AL", "no nickname")
var onlyFamily = PersonNameComponents()
onlyFamily.familyName = "Lovelace"
check(f(.short, onlyFamily) == "Lovelace" && f(.long, onlyFamily) == "Lovelace" && f(.abbreviated, onlyFamily) == "L", "family name only")
check(f(.medium, PersonNameComponents()) == "", "empty components")

var japanese = PersonNameComponents()
japanese.givenName = "太郎"
japanese.familyName = "山田"
check(f(.medium, japanese, Locale(identifier: "ja_JP")) == "山田太郎", "family name first for Japanese: \(f(.medium, japanese, Locale(identifier: "ja_JP")))")

check(PersonNameComponents.FormatStyle().style == .medium, "default style is medium")
check(PersonNameComponents.FormatStyle(style: .short, locale: en).locale(Locale(identifier: "fr_FR")).locale.identifier == "fr_FR", "locale(_:)")
let viaShorthand: PersonNameComponents.FormatStyle = .name(style: .long)
check(viaShorthand.style == .long && name.formatted(viaShorthand.locale(en)) == f(.long), "name(style:) shorthand")
check(PersonNameComponents.FormatStyle.Style.abbreviated.rawValue == 3, "Style raw values")
let roundTrip = try JSONDecoder().decode(PersonNameComponents.FormatStyle.self, from: JSONEncoder().encode(PersonNameComponents.FormatStyle(style: .long, locale: en)))
check(roundTrip == PersonNameComponents.FormatStyle(style: .long, locale: en), "Codable round trip")
check(!name.formatted().isEmpty, "formatted() uses the default style")

let parsed = try PersonNameComponents("Dr. Johnathan Maple Appleseed Jr.")
check(parsed.namePrefix == "Dr." && parsed.givenName == "Johnathan" && parsed.middleName == "Maple"
      && parsed.familyName == "Appleseed" && parsed.nameSuffix == "Jr.", "init(_:) splits all components")
let two = try PersonNameComponents("Ada Lovelace")
check(two.givenName == "Ada" && two.familyName == "Lovelace" && two.middleName == nil && two.namePrefix == nil, "init(_:) two words")
check(try PersonNameComponents("Cher").givenName == "Cher", "init(_:) one word is the given name")
do {
    _ = try PersonNameComponents("   ")
    check(false, "init(_:) throws for blank input")
} catch let error as CocoaError {
    check(error.code == .formatting, "init(_:) throws CocoaError.formatting for blank input")
}

print(failures == 0 ? "PASS: person name format style" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
