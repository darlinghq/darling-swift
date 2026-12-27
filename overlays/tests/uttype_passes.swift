// The pass types that Mail imports from UniformTypeIdentifiers. Exits 0 when the identifiers and supertypes are those of macOS.
// The macOS SDK does not declare them, so this builds only against Darling's module.
import Foundation
import UniformTypeIdentifiers

var failures = 0
func check(_ type: UTType, _ identifier: String, _ supertype: UTType, _ other: UTType) {
	if type.identifier != identifier || !type.conforms(to: supertype) || type.conforms(to: other) {
		print("FAIL: \(identifier) is \(type.identifier)")
		failures += 1
	}
}

check(._passBundle, "com.apple.pkpass", .package, .data)
check(._passData, "com.apple.pkpass-data", .data, .package)
check(._passesData, "com.apple.pkpasses-data", .data, .package)
print(failures == 0 ? "PASS" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
