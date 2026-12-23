// Foundation overlay additions: Measurement and URL format styles, URL.ParseStrategy, AttributedString and
// NSRange conversion, Progress.performAsCurrent, URLSession upload/download, NSUndoManager.registerUndo,
// NSKeyedArchiver Codable, NSObject debugDescription. Locale.LanguageCode.isoLanguageCodes is checked for contents
// ("en", "fr", count > 100), not only that it exists; it is provided upstream, not by this overlay.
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
check(MeasurementFormatUnitUsage<UnitLength>.asProvided != .general, "usage asProvided != general")
check(Measurement<UnitLength>.FormatStyle.UnitWidth.wide != .narrow, "UnitWidth distinct")
let kmh = Measurement(value: 90, unit: UnitSpeed.kilometersPerHour)
check(Measurement<UnitSpeed>.FormatStyle(width: .wide, locale: enUS, usage: .asProvided).format(kmh) == "90 kilometers per hour", "km/h wide (\(Measurement<UnitSpeed>.FormatStyle(width: .wide, locale: enUS, usage: .asProvided).format(kmh)))")
let kilobytes = Measurement(value: 3, unit: UnitInformationStorage.kilobytes)
check(Measurement<UnitInformationStorage>.FormatStyle(width: .wide, locale: enUS, usage: .asProvided).format(kilobytes) == "3 kilobytes", "kB wide (\(Measurement<UnitInformationStorage>.FormatStyle(width: .wide, locale: enUS, usage: .asProvided).format(kilobytes)))")
let volumeStyle = Measurement<UnitVolume>.FormatStyle(width: .wide, locale: enUS, usage: .asProvided)
let usGallons = volumeStyle.format(Measurement(value: 2, unit: UnitVolume.gallons))
let imperialGallons = volumeStyle.format(Measurement(value: 2, unit: UnitVolume.imperialGallons))
check(usGallons == "2 gallons" && imperialGallons != usGallons && imperialGallons.lowercased().contains("imp"), "imperialGallons differs from gallons (\(usGallons) / \(imperialGallons))")
let cubicDecimeters = volumeStyle.format(Measurement(value: 2, unit: UnitVolume.cubicDecimeters))
check(!cubicDecimeters.lowercased().contains("liter"), "cubicDecimeters is not labelled liters (\(cubicDecimeters))")
let styleData = try JSONEncoder().encode(abbreviated)
check((try? JSONDecoder().decode(Measurement<UnitLength>.FormatStyle.self, from: styleData)) == abbreviated, "FormatStyle Codable round trip")

// URL.ParseStrategy and URL.FormatStyle
check((try? URL.ParseStrategy().path(.defaultValue("/a b")).parse("https://x"))?.absoluteString == "https://x/a%20b", "ParseStrategy encodes a default containing a space")
check((try? URL.ParseStrategy().parse("https://x/a%2Fb"))?.absoluteString == "https://x/a%2Fb", "ParseStrategy keeps %2F in the path")
check((try? URL.ParseStrategy().parse("https://x/p?a=b%26c"))?.absoluteString == "https://x/p?a=b%26c", "ParseStrategy keeps %26 in the query")
let full = "https://user:pw@www.example.com:8080/a/b?q=1#frag"
check((try? URL.ParseStrategy(user: .optional, password: .optional).parse(full))?.absoluteString == full, "ParseStrategy parse")
check((try? URL(full, strategy: .url))?.host == "www.example.com", "URL(_:strategy:)")
check((try? URL.ParseStrategy().parse("/only/a/path")) == nil, "ParseStrategy throws on missing required scheme and host")
check((try? URL.ParseStrategy().scheme(.defaultValue("https")).parse("//example.com/x"))?.absoluteString == "https://example.com/x", "ParseStrategy defaultValue")
let target = URL(string: full)!
check(target.formatted() == "https://www.example.com/a/b", "URL.formatted() (\(target.formatted()))")
check(target.formatted(URL.FormatStyle().port(.always).query(.always)) == "https://www.example.com:8080/a/b?q=1", "URL.FormatStyle port and query")
check(target.formatted(URL.FormatStyle().host(.omitSpecificSubdomains())) == "https://www.example.com/a/b", "URL.FormatStyle empty subdomain set omits nothing")
check(target.formatted(URL.FormatStyle().host(.omitSpecificSubdomains(["www"]))) == "https://example.com/a/b", "URL.FormatStyle omit www")
check(target.formatted(URL.FormatStyle().scheme(.never).host(.never)) == "/a/b", "URL.FormatStyle scheme and host never")

// Expected values observed on macOS 26.7.3.
func formattedHost(_ url: String, _ option: URL.FormatStyle.HostDisplayOption) -> String {
    URL(string: url)!.formatted(URL.FormatStyle().host(option))
}
let deep = "https://www.a.www.example.com/a"
check(formattedHost(deep, .omitSpecificSubdomains(["www"])) == "https://a.www.example.com/a", "one listed subdomain is dropped")
check(formattedHost(deep, .omitSpecificSubdomains(includeMultiLevelSubdomains: true)) == "https://www.example.com/a", "multi-level omission keeps one subdomain")
check(formattedHost(deep, .omitSpecificSubdomains(["www"], includeMultiLevelSubdomains: true)) == "https://example.com/a", "multi-level omission with www")
check(formattedHost("https://www.com/a", .omitSpecificSubdomains(["www"])) == "https://www.com/a", "the domain itself is kept")
check(formattedHost("https://www.example.co.uk/a", .omitSpecificSubdomains(includeMultiLevelSubdomains: true)) == "https://www.example.co.uk/a", "co.uk is a suffix")
check(formattedHost(full, .omitSpecificSubdomains(when: .scheme, matches: ["ftp"])) == "https:/a/b", "nothing to omit: the condition hides the host")
check(formattedHost(full, .omitSpecificSubdomains(["www"], when: .scheme, matches: ["ftp"])) == "https://www.example.com/a/b", "the omission is skipped when the condition fails")
check(formattedHost(full, .omitSpecificSubdomains(["www"], when: .scheme, matches: ["https"])) == "https://example.com/a/b", "the omission applies when the condition holds")
check(URL.FormatStyle.HostDisplayOption.always.description == "displayed(omitMultiLevelSubdomains: false, omitSpecificSubdomains: [], condition: no condition", "host description (\(URL.FormatStyle.HostDisplayOption.always))")
check(URL.FormatStyle.HostDisplayOption.omitSpecificSubdomains(["www"], when: .scheme, matches: ["https"]).description == "displayed(omitMultiLevelSubdomains: false, omitSpecificSubdomains: [\"www\"], condition: if scheme matches [\"https\"]", "conditional host description")
check(URL.FormatStyle.ComponentDisplayOption.never.description == "never" && URL.FormatStyle.ComponentDisplayOption.always.description == "always", "display option descriptions")
check(URL.FormatStyle.ComponentDisplayOption.omitIfHTTPFamily.description == "omitted(condition: if scheme matches [\"http\", \"https\"])", "omitIfHTTPFamily description")
check(URL.FormatStyle.ComponentDisplayOption.displayWhen(.scheme, matches: ["https"]).description == "displayed(condition: if scheme matches [\"https\"])", "displayWhen description")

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
    // Darling's NSURLSession has no file:// loader, so an unreachable HTTP endpoint checks that
    // the overlay delivers the session's completion to the async caller.
    do {
        _ = try await session.download(from: URL(string: "http://127.0.0.1:1/")!)
        check(false, "download(from:) to a closed port succeeded")
    } catch {
        check(error is URLError, "download(from:) throws URLError (\(error))")
    }
    do {
        _ = try await session.upload(for: URLRequest(url: URL(string: "http://127.0.0.1:1/")!), from: Data("body".utf8))
        check(false, "upload to a closed port should throw")
    } catch {
        check(error is URLError, "upload(for:from:) throws URLError (\(error))")
    }
    final class Delegate: NSObject, NSURLSessionTaskDelegate {
        let completed = DispatchSemaphore(value: 0)
        @objc(URLSession:task:didCompleteWithError:) func urlSession(_ session: URLSession, task: NSURLSessionTask, didCompleteWithError error: NSError?) { completed.signal() }
    }
    let delegate = Delegate()
    // attach() fails the call with featureUnsupported exactly when the task cannot take a delegate, and
    // otherwise sets it and lets the transport error through, so the expected error is decided per task type.
    let probeURL = URL(string: "http://127.0.0.1:1/")!
    let downloadProbe = session.downloadTask(with: probeURL)
    let uploadProbe = session.uploadTask(with: URLRequest(url: probeURL), from: Data("body".utf8))
    let downloadTakesDelegate = downloadProbe.responds(to: Selector(("setDelegate:")))
    let uploadTakesDelegate = uploadProbe.responds(to: Selector(("setDelegate:")))
    downloadProbe.cancel()
    uploadProbe.cancel()
    do {
        _ = try await session.download(from: URL(string: "http://127.0.0.1:1/")!, delegate: delegate)
        check(false, "download with a delegate to a closed port succeeded")
    } catch {
        // Relies on Darling calling task-level delegates; unverified until the guest run.
        if downloadTakesDelegate {
            check(error is URLError, "download with a delegate throws URLError (\(error))")
            // macOS 26.7.3 does not send didCompleteWithError for the async calls.
            check(delegate.completed.wait(timeout: .now() + 1) == .timedOut, "download delegate gets no didCompleteWithError")
        }
        else { check((error as? CocoaError)?.code == .featureUnsupported, "download with an unattachable delegate throws featureUnsupported (\(error))") }
    }
    do {
        _ = try await session.upload(for: URLRequest(url: URL(string: "http://127.0.0.1:1/")!), from: Data("body".utf8), delegate: delegate)
        check(false, "upload to a closed port should throw")
    } catch {
        if uploadTakesDelegate {
            check(error is URLError, "upload with a delegate throws URLError (\(error))")
            check(delegate.completed.wait(timeout: .now() + 1) == .timedOut, "upload delegate gets no didCompleteWithError")
        }
        else { check((error as? CocoaError)?.code == .featureUnsupported, "upload with an unattachable delegate throws featureUnsupported (\(error))") }
    }
    semaphore.signal()
}
if semaphore.wait(timeout: .now() + 30) != .success { check(false, "URLSession tasks finished in time") }

print(failures == 0 ? "PASS" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
