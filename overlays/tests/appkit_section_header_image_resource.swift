// NSMenuItem.sectionHeader(title:), its deprecated sectionHeader(withTitle:), and NSImage(resource:), through the AppKit overlay under
// Darling. Link-and-call: a missing overlay symbol fails to bind. Exits non-zero on failure.
import AppKit
@_spi(Darling) import DeveloperToolsSupport
import Darwin

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let item = NSMenuItem.sectionHeader(title: "Recents")
check(item.title == "Recents", "sectionHeader(title:) keeps the title")
check(!item.isEnabled || item.action == nil, "a section header is not interactive")

// The call alone would resolve to the Objective-C +sectionHeaderWithTitle:, so look the Swift symbol up by its mangled name.
check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$sSo10NSMenuItemC6AppKitE13sectionHeader9withTitleABSS_tFZ") != nil, "Swift sectionHeader(withTitle:) symbol exists")

@available(*, deprecated)
func oldSpelling() -> NSMenuItem { NSMenuItem.sectionHeader(withTitle: "Old") }
check(oldSpelling().title == "Old", "sectionHeader(withTitle:) keeps the title")


// A 1x1 PNG in a temporary bundle directory.
let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==")!
let dir = NSTemporaryDirectory() + "darling-imageresource-\(getpid()).bundle"
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
try? png.write(to: URL(fileURLWithPath: dir + "/pix.png"))
if let bundle = Bundle(path: dir) {
	let image = NSImage(resource: ImageResource(name: "pix", bundle: bundle))
	check(image.size.width == 1 && image.size.height == 1, "loose-file lookup (matches macOS, X34): NSImage(resource:) loads the bundle's image")
	let withExtension = NSImage(resource: ImageResource(name: "pix.png", bundle: bundle))
	check(withExtension.size.width == 1, "loose-file lookup (matches macOS, X34): the name may carry the file extension")
} else {
	check(false, "temporary bundle could not be made")
}
try? FileManager.default.removeItem(atPath: dir)

exit(failures == 0 ? 0 : 1)
