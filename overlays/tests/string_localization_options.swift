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
