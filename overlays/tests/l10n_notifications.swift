// String.LocalizationValue, LocalizedStringResource, String(localized:), NSObject's CustomStringConvertible
// conformance and NotificationCenter.notifications(named:object:) through the Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// Numbers are formatted with the given locale (the current one by default), so every check of an exact one names its locale.
let en = Locale(identifier: "en_US"), posix = Locale(identifier: "en_US_POSIX")
func equal(_ actual: String, _ expected: String) -> Bool {
    if actual != expected { print("got \(actual.debugDescription), expected \(expected.debugDescription)") }
    return actual == expected
}

// The test executable has no Localizable.strings, so localizing returns the formatted default value.
let name = "Ada"
check(String(localized: "Hello") == "Hello", "String(localized:) literal")
check(String(localized: "Hello \(name)") == "Hello Ada", "String(localized:) with a String interpolation")
check(equal(String(localized: "\(3, specifier: "%lld") items, \(2.5, specifier: "%.1f") kg", locale: posix), "3 items, 2.5 kg"), "specifier interpolations")
check(String(localized: "100% of \(name)") == "100% of Ada", "a literal percent sign survives formatting")
check(String(localized: "key.greeting", defaultValue: "Hi \(name)") == "Hi Ada", "String(localized:defaultValue:)")
let placeholderKey = LocalizedStringResource("Count: \(placeholder: .int, specifier: "%lld") of 100%").key
check(placeholderKey == "Count: %lld of 100%%", "placeholder interpolation key (\(placeholderKey))")
check(String(localized: "Count: \(placeholder: .int, specifier: "%lld") of 100%") == "Count: %lld of 100%", "a placeholder key isn't formatted")

let literal: LocalizedStringResource = "Settings"
check(literal.key == "Settings" && String(localized: literal) == "Settings", "LocalizedStringResource literal")
let interpolated: LocalizedStringResource = "Welcome, \(name)"
check(interpolated.key == "Welcome, %@" && String(localized: interpolated) == "Welcome, Ada", "LocalizedStringResource interpolation")
let keyed = LocalizedStringResource("key.title", defaultValue: "Title \(7, specifier: "%lld")", table: "Missing", locale: posix)
check(keyed.key == "key.title" && keyed.table == "Missing" && equal(String(localized: keyed), "Title 7"), "LocalizedStringResource(_:defaultValue:table:)")
// Two locales that group differently, so no single locale used in place of the resource's own gives both.
func large(_ locale: Locale) -> String { String(localized: LocalizedStringResource("n \(1234567)", locale: locale)) }
check(equal(large(en), "n 1,234,567") && equal(large(posix), "n 1234567"), "LocalizedStringResource formats with its own locale")
let current = String(localized: "n \(1234567)", locale: .current)
check(equal(String(localized: "n \(1234567)"), current) && equal(String(localized: LocalizedStringResource("n \(1234567)")), current), "the default locale is the current one")
check(literal.localizedStringResource.key == literal.key, "CustomLocalizedStringResourceConvertible")
check(String(localized: "Open \(literal)") == "Open Settings", "resource interpolation")

// Interpolations without a specifier: the type picks the specifier, which is also the localization key.
let object = NSObject()
check(LocalizedStringResource("n \(3)").key == "n %lld" && equal(String(localized: "n \(3)", locale: posix), "n 3"), "Int interpolation key and value")
check(LocalizedStringResource("n \(Int32(3))").key == "n %d", "Int32 interpolation key")
check(LocalizedStringResource("n \(UInt8(3))").key == "n %u", "UInt8 interpolation key")
check(LocalizedStringResource("n \(UInt(3))").key == "n %llu", "UInt interpolation key")
check(LocalizedStringResource("n \(2.5)").key == "n %lf" && equal(String(localized: "n \(2.5)", locale: posix), "n 2.500000"), "Double interpolation key and value")
check(LocalizedStringResource("n \(Float(2.5))").key == "n %f", "Float interpolation key")
let substring = "xyz".dropFirst()
check(LocalizedStringResource("s \(substring)").key == "s %@" && String(localized: "s \(substring)") == "s yz", "Substring interpolation")
check(LocalizedStringResource("o \(object)").key == "o %@" && String(localized: "o \(object)").hasPrefix("o <NSObject: "), "NSObject interpolation")
check(LocalizedStringResource("p \(placeholder: .uint)").key == "p %llu", "placeholder interpolation without a specifier")
check(LocalizedStringResource("n \(Int8(3))").key == "n %d" && LocalizedStringResource("n \(Int16(3))").key == "n %d", "Int8 and Int16 interpolation keys")
check(LocalizedStringResource("n \(Int64(3))").key == "n %lld" && equal(String(localized: "n \(Int64(-3))", locale: posix), "n -3"), "Int64 interpolation key and value")
check(LocalizedStringResource("n \(UInt16(3))").key == "n %u" && LocalizedStringResource("n \(UInt32(3))").key == "n %u", "UInt16 and UInt32 interpolation keys")
check(LocalizedStringResource("n \(UInt64(3))").key == "n %llu" && equal(String(localized: "n \(UInt64.max)", locale: posix), "n 18446744073709551615"), "UInt64 interpolation key and value")
check(equal(String(localized: "n \(UInt64.max)", locale: en), "n 18,446,744,073,709,551,615"), "UInt64 value with a grouping locale")
check(LocalizedStringResource("n \(CGFloat(2.5))").key == "n %lf", "CGFloat interpolation key")
check(LocalizedStringResource("p \(placeholder: .int)").key == "p %lld" && LocalizedStringResource("p \(placeholder: .float)").key == "p %f"
    && LocalizedStringResource("p \(placeholder: .double)").key == "p %lf" && LocalizedStringResource("p \(placeholder: .object)").key == "p %@",
    "placeholder keys without a specifier")
let placeholders: [String.LocalizationValue.Placeholder] = [.int, .uint, .float, .double, .object]
var placeholderRoundTrips = true
for placeholder in placeholders {
    let decoded = try? JSONDecoder().decode(String.LocalizationValue.Placeholder.self, from: JSONEncoder().encode(placeholder))
    if decoded != placeholder { placeholderRoundTrips = false }
}
check(placeholderRoundTrips, "Placeholder Codable round trip for every case")
check((try? JSONDecoder().decode(String.LocalizationValue.Placeholder.self, from: Data(#"{"nope":{}}"#.utf8))) == nil, "an unknown Placeholder value fails to decode")
struct Shout : FormatStyle {
    func format(_ value: String) -> AttributedString { AttributedString(value.uppercased()) }
}
check(String(localized: "a \("hey", format: Shout())") == "a HEY" && LocalizedStringResource("a \("hey", format: Shout())").key == "a %@", "AttributedString-output format: interpolation")
check(String(localized: "n \(1234, format: .number.locale(en))") == "n 1,234", "format: interpolation (\(String(localized: "n \(1234, format: .number.locale(en))")))")
struct Fruit : CustomLocalizedStringResourceConvertible {
    var name: String
    var localizedStringResource: LocalizedStringResource { LocalizedStringResource(String.LocalizationValue(name)) }
}
let fruits = [Fruit(name: "a"), Fruit(name: "b")]
check(String(localized: "list \(fruits, format: .list(type: .and).locale(en))") == "list a and b", "list format interpolation")

// A bundle with an English strings table, written at run time.
let bundleDirectory = "/tmp/darling-swift-l10n-\(getpid())"
mkdir(bundleDirectory, 0o755)
mkdir(bundleDirectory + "/en.lproj", 0o755)
try? #"<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleDevelopmentRegion</key><string>en</string><key>CFBundleIdentifier</key><string>org.darling.l10n-test</string></dict></plist>"#
    .write(to: URL(fileURLWithPath: bundleDirectory + "/Info.plist"), atomically: true, encoding: .utf8)
try? #"""
"Hello %@" = "Bonjour %@";
"order %lld %@" = "%2$@ first, then %1$lld";
"key.title" = "Translated title %lld";
"""#.write(to: URL(fileURLWithPath: bundleDirectory + "/en.lproj/Localizable.strings"), atomically: true, encoding: .utf8)
if let bundle = Bundle(url: URL(fileURLWithPath: bundleDirectory)) {
    check(String(localized: "Hello \(name)", bundle: bundle) == "Bonjour Ada", "String(localized:bundle:) uses the strings table (\(String(localized: "Hello \(name)", bundle: bundle)))")
    check(equal(String(localized: "order \(5, specifier: "%lld") \(name)", bundle: bundle, locale: posix), "Ada first, then 5"), "a translation can reorder arguments")
    let fromTable = LocalizedStringResource("key.title", defaultValue: "Title \(7, specifier: "%lld")", locale: posix, bundle: .atURL(URL(fileURLWithPath: bundleDirectory)))
    check(equal(String(localized: fromTable), "Translated title 7"), "LocalizedStringResource with a bundle URL")
} else {
    check(false, "test bundle at \(bundleDirectory)")
}

func describe<T : CustomStringConvertible>(_ value: T) -> String { return value.description }
check(describe(NSObject()).hasPrefix("<NSObject: "), "NSObject is CustomStringConvertible (\(describe(NSObject())))")

let center = NotificationCenter.default
let notificationName = NSNotificationName(rawValue: "org.darling.async-notification")
let sender = NSObject()
let notifications = center.notifications(named: notificationName, object: sender)
var iterator = notifications.makeAsyncIterator()
center.post(name: Notification.Name("org.darling.other"), object: sender)
center.post(name: notificationName, object: NSObject())
center.post(name: notificationName, object: sender)
center.post(name: notificationName, object: sender)
let first = await iterator.next()
check(first?.name == notificationName && first?.object as AnyObject? === sender, "notifications(named:object:) delivers a matching notification")
let second = await iterator.next()
check(second?.name == notificationName, "notifications are buffered in order")
DispatchQueue.global().async {
    center.post(name: notificationName, object: sender)
}
let third = await iterator.next()
check(third?.name == notificationName, "a notification posted from another thread is delivered")

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
