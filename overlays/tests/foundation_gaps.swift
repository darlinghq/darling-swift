// Foundation overlay additions: Measurement and URL format styles, URL.ParseStrategy, AttributedString and
// NSRange conversion, Locale.LanguageCode.isoLanguageCodes, Progress.performAsCurrent, URLSession
// upload/download, NSUndoManager.registerUndo, NSKeyedArchiver Codable, NSObject debugDescription.
// marker: foundation-gaps-test-marker-b8
import Foundation

setvbuf(stdout, nil, _IONBF, 0)
print("foundation-gaps-test-marker-b8")

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let enUS = Locale(identifier: "en_US")

// Measurement.FormatStyle and MeasurementFormatUnitUsage
let km = Measurement(value: 5, unit: UnitLength.kilometers)
let abbreviated = Measurement<UnitLength>.FormatStyle(width: .abbreviated, locale: enUS, usage: .asProvided)
check(abbreviated.format(km) == "5 km", "abbreviated asProvided (\(abbreviated.format(km)))")
let wide = Measurement<UnitLength>.FormatStyle.measurement(width: .wide, usage: .asProvided).locale(enUS)
check(wide.format(km) == "5 kilometers", "wide asProvided (\(wide.format(km)))")
check(km.formatted(wide) == wide.format(km), "Measurement.formatted(_:)")
check(km.formatted().contains("km"), "Measurement.formatted() (\(km.formatted()))")
let precise = Measurement<UnitLength>.FormatStyle(width: .abbreviated, locale: enUS, usage: .asProvided,
                                                   numberFormatStyle: .number.precision(.fractionLength(2)))
check(precise.format(km) == "5.00 km", "numberFormatStyle (\(precise.format(km)))")
// Known limitation, pinned so a change is visible: .general does not convert to the locale's preferred unit.
check(Measurement<UnitLength>.FormatStyle(width: .abbreviated, locale: enUS, usage: .general).format(km) == "5 km", ".general keeps the measurement's own unit")
check(MeasurementFormatUnitUsage<UnitLength>.asProvided != .general, "usage asProvided != general")
check(Measurement<UnitLength>.FormatStyle.UnitWidth.wide != .narrow, "UnitWidth distinct")
let styleData = try JSONEncoder().encode(abbreviated)
check((try? JSONDecoder().decode(Measurement<UnitLength>.FormatStyle.self, from: styleData)) == abbreviated, "FormatStyle Codable round trip")

// URL.ParseStrategy and URL.FormatStyle
let full = "https://user:pw@www.example.com:8080/a/b?q=1#frag"
check((try? URL.ParseStrategy(user: .optional, password: .optional).parse(full))?.absoluteString == full, "ParseStrategy parse")
check((try? URL(full, strategy: .url))?.host == "www.example.com", "URL(_:strategy:)")
check((try? URL.ParseStrategy().parse("/only/a/path")) == nil, "ParseStrategy throws on missing required scheme and host")
check((try? URL.ParseStrategy().scheme(.defaultValue("https")).parse("//example.com/x"))?.absoluteString == "https://example.com/x", "ParseStrategy defaultValue")
let target = URL(string: full)!
check(target.formatted() == "https://www.example.com/a/b", "URL.formatted() (\(target.formatted()))")
check(target.formatted(URL.FormatStyle().port(.always).query(.always)) == "https://www.example.com:8080/a/b?q=1", "URL.FormatStyle port and query")
check(target.formatted(URL.FormatStyle().host(.omitSpecificSubdomains())) == "https://example.com/a/b", "URL.FormatStyle omit www")
check(target.formatted(URL.FormatStyle().scheme(.never).host(.never)) == "/a/b", "URL.FormatStyle scheme and host never")

let hostCondition = URL.FormatStyle().host(.omitSpecificSubdomains(when: .scheme, matches: ["ftp"]))
check(target.formatted(hostCondition) == "https://www.example.com/a/b", "omitSpecificSubdomains(when:) keeps the host when the condition fails")
let hostConditionMet = URL.FormatStyle().host(.omitSpecificSubdomains(when: .scheme, matches: ["https"]))
check(target.formatted(hostConditionMet) == "https://example.com/a/b", "omitSpecificSubdomains(when:) omits when the condition holds")
check(URL.FormatStyle.ComponentDisplayOption.never.description == "never" && URL.FormatStyle.HostDisplayOption.always.description == "always", "display option descriptions")

// Locale
let codes = Locale.LanguageCode.isoLanguageCodes
check(codes.contains(Locale.LanguageCode("en")) && codes.contains(Locale.LanguageCode("fr")) && codes.count > 100, "isoLanguageCodes (\(codes.count))")
check(Locale.Language(identifier: "zh-Hant").script == Locale.Script("Hant"), "Locale.Language.script")

// AttributedString ranges
let attributed = AttributedString("Hello World, hello")
let found = attributed.range(of: "World")
let nsFound = found.map { NSRange($0, in: attributed) }
check(nsFound == NSRange(location: 6, length: 5), "range(of:) and NSRange(_:in:) (\(String(describing: nsFound)))")
check(Range<AttributedString.Index>(NSRange(location: 6, length: 5), in: attributed) == found, "Range(NSRange, in: AttributedString)")
check(Range<AttributedString.Index>(NSRange(location: 40, length: 5), in: attributed) == nil, "out-of-bounds NSRange gives nil")
let insensitive = attributed.range(of: "HELLO", options: String.CompareOptions(rawValue: 1), locale: nil)
check(insensitive != nil && NSRange(insensitive!, in: attributed).location == 0, "range(of:options:locale:) case-insensitive")
check(attributed.range(of: "absent") == nil, "range(of:) no match")

// Progress.performAsCurrent
let parent = Progress(totalUnitCount: 10)
let result = parent.performAsCurrent(withPendingUnitCount: 10) { () -> Int in
    let child = Progress(totalUnitCount: 4)
    child.completedUnitCount = 4
    return 7
}
check(result == 7 && parent.fractionCompleted == 1.0 && Progress.current() == nil, "performAsCurrent (\(parent.fractionCompleted))")
struct Boom: Error {}
do { try parent.performAsCurrent(withPendingUnitCount: 0) { throw Boom() } } catch { check(Progress.current() == nil, "performAsCurrent resigns on throw") }

// UndoManager
final class Box { var value = 0 }
MainActor.assumeIsolated {
    let manager = NSUndoManager()
    manager.setGroupsByEvent(false)
    let box = Box()
    manager.beginUndoGrouping()
    manager.registerUndo(withTarget: box) { $0.value = 1 }
    manager.setActionName(LocalizedStringResource("Rename"))
    manager.endUndoGrouping()
    check(manager.undoActionName() == "Rename", "setActionName(LocalizedStringResource) (\(manager.undoActionName()))")
    manager.undo()
    check(box.value == 1, "registerUndo handler ran")
}

// NSKeyedArchiver / NSKeyedUnarchiver
struct Sample: Codable, Equatable { var name: String; var count: Int; var tags: [String]; var when: Date }
let sample = Sample(name: "n", count: 3, tags: ["a", "b"], when: Date(timeIntervalSince1970: 100))
do {
    let archiver = NSKeyedArchiver(requiringSecureCoding: false)
    try archiver.encodeEncodable(sample, forKey: "sample")
    try archiver.encodeEncodable(42, forKey: "int")
    try archiver.encodeEncodable("text", forKey: "string")
    archiver.finishEncoding()
    let unarchiver = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
    unarchiver.requiresSecureCoding = false
    check(unarchiver.decodeDecodable(Sample.self, forKey: "sample") == sample, "decodeDecodable struct")
    check(unarchiver.decodeDecodable(Int.self, forKey: "int") == 42, "decodeDecodable Int")
    check(unarchiver.decodeDecodable(String.self, forKey: "string") == "text", "decodeDecodable String")
    check(unarchiver.decodeDecodable(Sample.self, forKey: "absent") == nil, "decodeDecodable missing key is nil")
    let strict = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
    strict.requiresSecureCoding = false
    strict.decodingFailurePolicy = .setErrorAndReturn
    check(strict.decodeDecodable(Sample.self, forKey: "absent") == nil && strict.error == nil, "missing key sets no error")
    check(strict.decodeDecodable(Sample.self, forKey: "int") == nil && strict.error != nil, "wrong type is nil and sets error (\(String(describing: strict.error)))")
} catch {
    check(false, "NSKeyedArchiver Codable threw \(error)")
}

// NSObject: CustomDebugStringConvertible
let object = NSObject()
check((object as CustomDebugStringConvertible).debugDescription.hasPrefix("<NSObject"), "NSObject debugDescription")

// URLSession upload and download
let session = URLSession(configuration: .ephemeral())
let semaphore = DispatchSemaphore(value: 0)
Task {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("foundation-gaps-\(UUID().uuidString).txt")
    try? "downloaded".write(to: file, atomically: true, encoding: .utf8)
    do {
        let (location, response) = try await session.download(from: file)
        check((try? String(contentsOf: location)) == "downloaded" && response.url != nil, "download(from:) keeps the file")
        try? FileManager.default.removeItem(at: location)
    } catch {
        check(false, "download(from:) threw \(error)")
    }
    do {
        _ = try await session.upload(for: URLRequest(url: URL(string: "http://127.0.0.1:1/")!), from: Data("body".utf8))
        check(false, "upload to a closed port should throw")
    } catch {
        check(error is URLError, "upload(for:from:) throws URLError (\(error))")
    }
    final class Delegate: NSObject, NSURLSessionTaskDelegate {}
    let delegate = Delegate()
    do {
        let (location, _) = try await session.download(from: file, delegate: delegate)
        try? FileManager.default.removeItem(at: location)
        check(true, "download with a delegate succeeded")
    } catch {
        check((error as? CocoaError)?.code == .featureUnsupported, "download with an unattachable delegate throws featureUnsupported (\(error))")
    }
    do {
        _ = try await session.upload(for: URLRequest(url: URL(string: "http://127.0.0.1:1/")!), from: Data("body".utf8), delegate: delegate)
        check(false, "upload to a closed port should throw")
    } catch {
        check((error as? CocoaError)?.code == .featureUnsupported || error is URLError, "upload with a delegate throws featureUnsupported or URLError (\(error))")
    }
    try? FileManager.default.removeItem(at: file)
    semaphore.signal()
}
if semaphore.wait(timeout: .now() + 30) != .success { check(false, "URLSession tasks finished in time") }

print(failures == 0 ? "PASS" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
