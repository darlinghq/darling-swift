// NSButton.BezelStyle._glass and ._clearGlass through the AppKit overlay under Darling. Link-and-call: a missing overlay
// symbol fails to bind. Exits non-zero on failure.
import AppKit
import Darwin

var failures = 0
func expect(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let button = NSButton(frame: NSRect(x: 0, y: 0, width: 80, height: 30))
button.bezelStyle = ._glass
expect(button.bezelStyle == .glass, "_glass is the public glass style")
button.bezelStyle = .rounded
button.bezelStyle = ._clearGlass
expect(button.bezelStyle == .glass, "_clearGlass is the public glass style")

for name in ["$sSo12NSBezelStyleV6AppKitE6_glassABvgZ", "$sSo12NSBezelStyleV6AppKitE11_clearGlassABvgZ"] {
	expect(dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil, "Swift symbol \(name) exists")
}

exit(failures == 0 ? 0 : 1)
