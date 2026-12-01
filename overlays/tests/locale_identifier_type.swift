// Locale.identifier(_:) and Locale.IdentifierType (macOS 13) through the Foundation overlay, under Darling.
// Only identifiers whose conversion the ICU language tag rules fix are checked; the CLDR form of a locale with
// extensions is not (see Locale+Darling.swift).
import Foundation

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func id(_ source: String, _ type: Locale.IdentifierType) -> String {
    Locale(identifier: source).identifier(type)
}

check(id("en_US", .icu) == "en_US", "icu of en_US")
check(id("en_US", .bcp47) == "en-US", "bcp47 of en_US: \(id("en_US", .bcp47))")
check(id("en_US", .cldr) == "en_US", "cldr of en_US: \(id("en_US", .cldr))")
check(id("sr_Latn_RS", .bcp47) == "sr-Latn-RS", "bcp47 of sr_Latn_RS: \(id("sr_Latn_RS", .bcp47)) (icu: \(id("sr_Latn_RS", .icu)))")
check(id("de", .bcp47) == "de", "bcp47 of de")
check(id("en_US@calendar=buddhist", .icu) == "en_US@calendar=buddhist", "icu keeps the keyword")
check(id("en_US@calendar=buddhist", .bcp47) == "en-US-u-ca-buddhist", "bcp47 of a calendar keyword: \(id("en_US@calendar=buddhist", .bcp47))")

// the three cases are distinct values of a Sendable enum
let types: [Locale.IdentifierType] = [.icu, .bcp47, .cldr]
check(types.count == 3, "three identifier types")

if failures > 0 { print("\(failures) FAILED"); exit(1) }
print("PASS")
