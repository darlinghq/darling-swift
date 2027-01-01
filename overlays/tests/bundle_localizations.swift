// Bundle.localizedString(forKey:value:table:localizations:) through the Foundation overlay. The expected strings were
// read on macOS 26.7.3.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let root = (ProcessInfo.processInfo.environment["TMPDIR"] ?? "/tmp") + "/bundle_localizations.bundle"
let files = FileManager.default
try? files.removeItem(atPath: root)
for name in ["en", "en-GB", "fr", "zh-Hans", "zh-Hant", "pt-BR", "pt-PT"] {
    let lproj = root + "/Contents/Resources/\(name).lproj"
    try files.createDirectory(atPath: lproj, withIntermediateDirectories: true, attributes: nil)
    let strings = "\"k\" = \"\(name)\";\n" + (name == "en" ? "\"english\" = \"only\";\n" : "")
    try strings.write(toFile: lproj + "/Localizable.strings", atomically: false, encoding: .utf8)
}
guard let bundle = Bundle(path: root) else { fatalError("no bundle at \(root)") }

func string(for languages: [String], key: String = "k", value: String? = "value", table: String? = nil) -> String {
    bundle.localizedString(forKey: key, value: value, table: table, localizations: languages.map { Locale.Language(identifier: $0) })
}
for (languages, expected) in [(["fr"], "fr"), (["xx", "fr"], "fr"), (["fr", "en"], "fr"), (["fr-CA"], "fr"), (["en-GB"], "en-GB"),
                              (["en-US"], "en"), (["pt-PT"], "pt-PT"), (["pt"], "pt-BR"), (["zh-TW"], "zh-Hant"), (["zh-Hant"], "zh-Hant"),
                              (["zh-Hans"], "zh-Hans"), (["zh-CN"], "zh-Hans")] {
    let found = string(for: languages)
    check(found == expected, "\(languages) finds \(expected) (\(found))")
}
check(string(for: ["en"], key: "english") == "only", "a key of the chosen localization")
check(string(for: ["fr", "en"], key: "english") == "value", "a key missing there gives the value, not the next localization's string")
check(string(for: ["fr"], key: "none", value: nil) == "none" && string(for: ["fr"], key: "none", value: "") == "none", "without a value, the key")
check(string(for: ["fr"], table: "Missing") == "value", "a missing table gives the value")
check(string(for: []) == bundle.localizedString(forKey: "k", value: "value", table: nil), "no localizations: the ordinary lookup")
try? files.removeItem(atPath: root)
print(failures == 0 ? "PASS" : "\(failures) failures")
exit(failures == 0 ? 0 : 1)
