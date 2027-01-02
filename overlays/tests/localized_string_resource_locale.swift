// Which locale a LocalizedStringResource is looked up and formatted with, and that String(localized:locale:) looks up
// without it. German is the preferred language of this process only. The expected strings were read on macOS 26.
import Foundation

var failures = 0
func check(_ got: String, _ wanted: String, _ label: String) {
    print(got == wanted ? "ok:" : "FAIL:", label, got)
    if got != wanted { failures += 1 }
}

CFPreferencesSetAppValue("AppleLanguages" as CFString, ["de"] as CFArray, kCFPreferencesCurrentApplication)
// An explicit locale with this identifier would count as the current one in Darling.
print("current locale:", Locale.current.identifier)

let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
func makeBundle(_ name: String, _ localizations: [String], _ files: (String) -> [String : Any]) -> URL {
    let bundle = root.appendingPathComponent(name)
    for localization in localizations {
        let directory = bundle.appendingPathComponent("Contents/Resources/\(localization).lproj")
        try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (file, contents) in files(localization) {
            try! PropertyListSerialization.data(fromPropertyList: contents, format: .xml, options: 0)
                .write(to: directory.appendingPathComponent(file))
        }
    }
    let info = ["CFBundleIdentifier": "org.darlinghq.\(name)", "CFBundleDevelopmentRegion": "en"]
    try! PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        .write(to: bundle.appendingPathComponent("Contents/Info.plist"))
    return bundle
}

let url = makeBundle("strings.bundle", ["en", "de", "pt-BR"]) { ["Localizable.strings": ["k": "S.\($0)"]] }
let pluralURL = makeBundle("plurals.bundle", ["en", "de"]) { localization in
    ["Localizable.stringsdict": ["n %lld": [
        "NSStringLocalizedFormatKey": "%#@v@",
        "v": ["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": "lld",
              "one": "\(localization).one %lld", "other": "\(localization).other %lld"]]]]
}

func resource(_ key: StaticString, _ value: String.LocalizationValue, _ bundle: URL, _ locale: Locale?) -> LocalizedStringResource {
    if let locale { return LocalizedStringResource(key, defaultValue: value, locale: locale, bundle: .atURL(bundle)) }
    return LocalizedStringResource(key, defaultValue: value, bundle: .atURL(bundle))
}
func both(_ resource: LocalizedStringResource, _ wanted: String, _ label: String) {
    check(String(localized: resource), wanted, "String, \(label)")
    check(String(AttributedString(localized: resource).characters), wanted, "AttributedString, \(label)")
}

both(resource("k", "x", url, nil), "S.de", "default locale")
both(resource("k", "x", url, .current), "S.de", "current locale")
both(resource("k", "x", url, .autoupdatingCurrent), "S.de", "autoupdating locale")
for (identifier, wanted) in [("en", "S.en"), ("de", "S.de"), ("de_AT", "S.de"), ("pt-BR", "S.pt-BR"), ("fr_FR", "S.en"), ("xx", "S.en")] {
    both(resource("k", "x", url, Locale(identifier: identifier)), wanted, "locale \(identifier)")
}

var changed = resource("k", "x", url, nil)
changed.locale = Locale(identifier: "en")
both(changed, "S.en", "locale set afterwards")
changed.locale = .current
both(changed, "S.de", "current locale set again")
let encoded = try! JSONEncoder().encode(resource("k", "x", url, nil))
both(try! JSONDecoder().decode(LocalizedStringResource.self, from: encoded), "S.de", "decoded")

both(resource("absent", "x \(1.5)", url, Locale(identifier: "de")), "x 1,500000", "argument, locale de")
both(resource("absent", "x \(1.5)", url, Locale(identifier: "en")), "x 1.500000", "argument, locale en")

// The table is that of the suiting localization, the plural rule that of the locale.
both(resource("n %lld", "n \(0)", pluralURL, Locale(identifier: "de")), "de.other 0", "plural, locale de")
both(resource("n %lld", "n \(0)", pluralURL, Locale(identifier: "en")), "en.other 0", "plural, locale en")
both(resource("n %lld", "n \(0)", pluralURL, Locale(identifier: "fr")), "en.one 0", "plural, locale fr, English table")

// A plural beside an argument that Markdown would read: the argument stays as it is.
let mixedURL = makeBundle("mixed.bundle", ["en"]) { _ in
    ["Localizable.stringsdict": ["%@ %lld": [
        "NSStringLocalizedFormatKey": "%1$@ %2$#@v@",
        "v": ["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": "lld",
              "one": "%lld item", "other": "%lld items"]]]]
}
both(resource("%@ %lld", "\("*a*") \(2)", mixedURL, Locale(identifier: "en")), "*a* 2 items", "plural beside a string")

let bundle = Bundle(url: url)!
check(String(localized: "k", bundle: bundle, locale: Locale(identifier: "de")),
      String(localized: "k", bundle: bundle), "String(localized:locale:) does not choose the localization")

try! FileManager.default.removeItem(at: root)
if failures == 0 { print("PASS: localized_string_resource_locale") }
exit(failures == 0 ? 0 : 1)
