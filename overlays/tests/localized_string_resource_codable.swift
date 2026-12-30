import Foundation

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    if !cond {
        fputs("FAIL: \(msg)\n", stderr)
        failures += 1
    }
}

struct Wrapper: Codable {
    var title: LocalizedStringResource
    var subtitle: LocalizedStringResource
}

private final class BundleAnchor {}

do {
    let url = URL(fileURLWithPath: "/tmp/example.bundle")
    let first = LocalizedStringResource(
        "greeting.key",
        defaultValue: "Hello",
        table: "Localizable",
        locale: Locale(identifier: "en_US"),
        bundle: .atURL(url)
    )
    let second = LocalizedStringResource(
        "plain.key",
        defaultValue: "Plain",
        locale: Locale(identifier: "fr_FR"),
        bundle: .main
    )
    let original = Wrapper(title: first, subtitle: second)

    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder().decode(Wrapper.self, from: data)

    check(decoded.title == original.title, "decoded.title should equal original.title")
    check(decoded.subtitle == original.subtitle, "decoded.subtitle should equal original.subtitle")
    check(decoded.title.key == "greeting.key", "decoded.title.key mismatch")
    check(decoded.title.table == "Localizable", "decoded.title.table mismatch")
    check(decoded.title.locale.identifier == "en_US", "decoded.title.locale mismatch")
    check(decoded.subtitle.table == nil, "decoded.subtitle.table should be nil")

    // The layout macOS writes.
    let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(second)) as? [String: Any]
    let value = object?["defaultValue"] as? [String: Any]
    check(value?["key"] as? String == "Plain", "defaultValue.key mismatch")
    check((value?["arguments"] as? [Any])?.isEmpty == true, "defaultValue.arguments should be empty")
    check(object?["bundleURL"] is String, "the main bundle should be encoded")
    check(object?["table"] == nil, "a nil table should be left out")
    if case .atURL = decoded.subtitle.bundle {} else { check(false, "the main bundle should decode as .atURL") }

    // .forClass resolves to its bundle URL when archived.
    let classResource = LocalizedStringResource("class.key", defaultValue: "Class", bundle: .forClass(BundleAnchor.self))
    let classData = try JSONEncoder().encode(classResource)
    let classDecoded = try JSONDecoder().decode(LocalizedStringResource.self, from: classData)
    let expectedURL = Bundle(for: BundleAnchor.self).bundleURL
    if case .atURL(let decodedURL) = classDecoded.bundle {
        check(decodedURL == expectedURL, ".forClass bundleURL mismatch")
    } else {
        check(false, ".forClass should decode as .atURL")
    }

    // Interpolated arguments fail loud rather than silently dropping arguments.
    let count = 42
    let interpolated = LocalizedStringResource("count.key", defaultValue: "Count: \(count)")
    var threwEncodingError = false
    do {
        _ = try JSONEncoder().encode(interpolated)
    } catch EncodingError.invalidValue {
        threwEncodingError = true
    }
    check(threwEncodingError, "encoding interpolated LocalizedStringResource should throw EncodingError.invalidValue")
} catch {
    fputs("FAIL: unexpected error: \(error)\n", stderr)
    failures += 1
}

if failures != 0 {
    exit(1)
}
print("PASS: localized_string_resource_codable")
