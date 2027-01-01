// String.LocalizationOptions and the String(localized:options:) initializers through the Foundation overlay, under
// Darling. The test executable has no Localizable.strings, so each key or default value is the format.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var options = String.LocalizationOptions()
check(options.replacements == nil, "a new instance has no replacements")
options.replacements = [12]
check(options.replacements?.first as? Int == 12, "replacements keep the value set")

let queued = String(localized: "Position \(placeholder: .int).", options: options)
check(queued == "Position 12.", "an integer replaces its placeholder (\(queued))")

options.replacements = ["Anne", UInt(3), 1.5]
let name = "Bob"
let mixed = String(localized: "\(placeholder: .object) and \(name): \(placeholder: .uint), \(placeholder: .double) 100%", options: options)
check(mixed == "Anne and Bob: 3, 1.500000 100%", "replacements go to the placeholders, arguments stay (\(mixed))")

options.replacements = ["twelve"]
let wrong = String(localized: "\(placeholder: .int) \(placeholder: .object)", options: options)
check(wrong == "0 (null)", "a mistyped and a missing replacement become defaults (\(wrong))")
options.replacements = [7]
let scalar = String(localized: "\(placeholder: .object)", options: options)
check(scalar == "(null)", "a number does not replace an object placeholder (\(scalar))")
options.replacements = [NSNumber(value: 1), NSNumber(value: 5)]
let numbers = String(localized: "\(placeholder: .object) \(placeholder: .object)", options: options)
check(numbers == "1 5", "NSNumber objects replace object placeholders (\(numbers))")
let pointer = UnsafeMutablePointer<CChar>.allocate(capacity: 1)
pointer.initialize(to: 65)
options.replacements = [pointer]
let pointed = String(localized: "\(placeholder: .object)", options: options)
check(pointed == "(null)", "a pointer does not replace an object placeholder (\(pointed))")
pointer.deallocate()

// A translation may reorder the placeholders.
let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try! FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
try! "\"owned\" = \"%2$@ de %1$@\";\n".write(to: directory.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8)
options.replacements = ["Anne", "iPad"]
let reordered = String(localized: "owned", defaultValue: "\(placeholder: .object)'s \(placeholder: .object)", options: options, bundle: Bundle(url: directory)!)
check(reordered == "iPad de Anne", "a translation reorders the replacements (\(reordered))")
try! FileManager.default.removeItem(at: directory)

let plain = String(localized: "Position \(placeholder: .int).")
check(plain == "Position %lld.", "without options the specifier stays (\(plain))")

options.replacements = [5]
let keyed = String(localized: "queue.key", defaultValue: "Queue \(placeholder: .int)", options: options)
check(keyed == "Queue 5", "default value of an arbitrary key (\(keyed))")
let resource = LocalizedStringResource("resource.key", defaultValue: "Left \(placeholder: .int)")
let fromResource = String(localized: resource, options: options)
check(fromResource == "Left 5", "localized string resource (\(fromResource))")

if failures == 0 { print("PASS: string_localization_options") }
exit(failures == 0 ? 0 : 1)
