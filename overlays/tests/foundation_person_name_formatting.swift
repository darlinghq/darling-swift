// Copyright (C) 2026 Lubos Dolezel

import Foundation

func expect<T: Equatable>(_ actual: T, _ expected: T, _ description: String) {
    precondition(actual == expected, "\(description): \(actual), expected \(expected)")
    print("PASS \(description)")
}

let en = Locale(identifier: "en_US")
let name = PersonNameComponents(namePrefix: "Dr.", givenName: "Ada", middleName: "M.",
                                familyName: "Lovelace", nameSuffix: "Jr.", nickname: "A")
expect(name.formatted(), "Ada Lovelace", "default name format")
expect(name.formatted(.name(style: .abbreviated)), "AL", "abbreviated style")
expect(name.formatted(.name(style: .long).locale(en)), "Dr. Ada M. Lovelace Jr.", "long style")
expect(name.formatted(.name(style: .short).locale(en)), "A", "nickname in short style")

let cjk = PersonNameComponents(givenName: "泰夫", familyName: "木田")
expect(cjk.formatted(.name(style: .medium).locale(Locale(identifier: "ja_JP"))),
       "木田泰夫", "CJK family-first formatting")

let parsed = try PersonNameComponents("Ada Lovelace")
expect(parsed.givenName, "Ada", "parsed given name")
expect(parsed.familyName, "Lovelace", "parsed family name")
let inverted = try PersonNameComponents("Lovelace, Ada", strategy: .name)
expect(inverted.givenName, "Ada", "parsed inverted name")

do {
    _ = try PersonNameComponents(" \t")
    preconditionFailure("Blank input was accepted")
} catch let error as CocoaError {
    expect(error.code, .formatting, "reject empty name")
}

let style = PersonNameComponents.FormatStyle(style: .abbreviated, locale: en)
let encoded = try JSONEncoder().encode(style)
let decoded = try JSONDecoder().decode(PersonNameComponents.FormatStyle.self, from: encoded)
expect(decoded, style, "style Codable round trip")
expect(try decoded.parseStrategy.parse("Ada Lovelace"), parsed, "format style parse strategy")
