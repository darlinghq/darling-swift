// SafariServices overlay: Darling has no Safari and exports neither symbol the overlay reads, so
// SFSafariServicesAvailable answers false for every version.
// Exits non-zero on failure.

import SafariServices

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let versions: [SFSafariServicesVersion] = [.version10_0, .version10_1, .version11_0, .version12_0, .version12_1, .version13_0]
for (raw, version) in versions.enumerated() {
	check(version.rawValue == raw, "raw value \(raw)")
	check(!SFSafariServicesAvailable(version), "version \(raw) is not available")
}
check(!SFSafariServicesAvailable(), "the default version is not available")

exit(failures == 0 ? 0 : 1)
