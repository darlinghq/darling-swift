// Locale.identifier(_:) and Locale.IdentifierType (macOS 13) through the Foundation overlay, under Darling.
// The expected strings are what macOS 26.7.3 answers (probe: Locale.identifier(_:) of each identifier below, built with
// -target x86_64-apple-macos13).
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

// (identifier, icu, bcp47, cldr)
let table: [(String, String, String, String)] = [
    ("en_US", "en_US", "en-US", "en_US"),
    ("en-US", "en_US", "en-US", "en_US"),
    ("de", "de", "de", "de"),
    ("sr_Latn_RS", "sr_Latn_RS", "sr-Latn-RS", "sr_Latn_RS"),
    ("zh-Hant-TW", "zh_Hant_TW", "zh-Hant-TW", "zh_Hant_TW"),
    ("en_US@calendar=buddhist", "en_US@calendar=buddhist", "en-US-u-ca-buddhist", "en_US_u_ca_buddhist"),
    ("en_US@calendar=buddhist;numbers=thai", "en_US@calendar=buddhist;numbers=thai", "en-US-u-ca-buddhist-nu-thai", "en_US_u_ca_buddhist_nu_thai"),
    ("en_US_POSIX", "en_US_POSIX", "en-US-u-va-posix", "en_US_u_va_posix"),
    ("ja_JP@currency=EUR", "ja_JP@currency=EUR", "ja-JP-u-cu-eur", "ja_JP_u_cu_eur"),
    ("de_DE@collation=phonebook", "de_DE@collation=phonebook", "de-DE-u-co-phonebk", "de_DE_u_co_phonebk"),
    ("en@timezone=America/New_York", "en@timezone=America/New_York", "en-u-tz-usnyc", "en_u_tz_usnyc"),
    ("", "", "und", "root"),
    ("und", "und", "und", "root"),
]
for (source, icu, bcp47, cldr) in table {
    check(id(source, .icu) == icu, "icu of [\(source)]: [\(id(source, .icu))]")
    check(id(source, .bcp47) == bcp47, "bcp47 of [\(source)]: [\(id(source, .bcp47))]")
    check(id(source, .cldr) == cldr, "cldr of [\(source)]: [\(id(source, .cldr))]")
}

// the static form converts a string
check(Locale.identifier(.bcp47, from: "en_US@calendar=buddhist") == "en-US-u-ca-buddhist", "identifier(_:from:) bcp47")
check(Locale.identifier(.icu, from: "en-US") == "en_US", "identifier(_:from:) icu")
check(Locale.identifier(.cldr, from: "und") == "root", "identifier(_:from:) cldr")

// the three cases are distinct values of a Sendable enum
let types: [Locale.IdentifierType] = [.icu, .bcp47, .cldr]
check(Set(types).count == 3, "three distinct identifier types")

if failures > 0 { print("\(failures) FAILED"); exit(1) }
print("PASS")
