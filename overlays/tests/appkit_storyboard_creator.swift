// NSStoryboard.instantiateController(identifier:creator:) and instantiateInitialController(creator:) from the
// AppKit overlay, called against a storyboard fixture the test writes itself (an Info.plist in a .storyboardc
// directory, no nib files). Every call goes through the overlay, so a build without it fails to bind.
import AppKit

let marker = "SMALLGAPS_APPKIT_STORYBOARD_CREATOR_MARKER_91ab"
var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let directory = NSTemporaryDirectory() + "storyboard-creator-\(getpid())"
let storyboardc = directory + "/Fixture.storyboardc"
try! FileManager.default.createDirectory(atPath: storyboardc, withIntermediateDirectories: true, attributes: nil)
// No initial controller; the scene "Scene" names a nib that does not exist.
let info: NSDictionary = ["NSViewControllerIdentifiersToNibNames": ["Scene": "MissingNib"]]
check(info.write(toFile: storyboardc + "/Info.plist", atomically: true), "fixture written")
let storyboard = NSStoryboard(name: "Fixture", bundle: Bundle(path: directory))!

// A storyboard without an initial controller yields nil through both generic variants (nil creator = plain method).
let initialView: NSViewController? = storyboard.instantiateInitialController(creator: nil)
check(initialView == nil, "instantiateInitialController(creator: nil) as NSViewController is nil without an initial controller")
let initialWindow: NSWindowController? = storyboard.instantiateInitialController(creator: nil)
check(initialWindow == nil, "instantiateInitialController(creator: nil) as NSWindowController is nil without an initial controller")

// The last check cannot be caught in Swift: the scene's nib is missing, so the plain path raises
// NSInternalInconsistencyException after the identifier is found. The uncaught-exception handler asserts that.
NSSetUncaughtExceptionHandler { exception in
	let name = exception?.name() ?? "nil"
	let ok = name == NSInternalInconsistencyException
	print("\(ok ? "PASS" : "FAIL"): instantiateController(identifier:creator: nil) finds the scene and fails on its missing nib (\(name))")
	try? FileManager.default.removeItem(atPath: directory)
	print(marker)
	exit(ok && failures == 0 ? 0 : 1)
}
let controller: NSViewController = storyboard.instantiateController(identifier: "Scene", creator: nil)
print("FAIL: instantiateController returned \(controller)")
exit(1)
