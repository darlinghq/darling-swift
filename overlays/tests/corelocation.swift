// CoreLocation overlay: CLLocationCoordinate2D bridging to and from NSValue.
// With the argument "mapkit" it loads MapKit before the first bridge; without it MapKit is not loaded.
// Exits non-zero on failure.

import CoreLocation
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

// The overlay picks the value's type at the first bridge, so MapKit has to be loaded before it.
let withMapKit = CommandLine.arguments.dropFirst().contains("mapkit")
if withMapKit {
	check(dlopen("/System/Library/Frameworks/MapKit.framework/Versions/A/MapKit", RTLD_NOW) != nil, "MapKit loads")
}

let coordinate = CLLocationCoordinate2D(latitude: 46.5, longitude: -23.25)
let value = coordinate as NSValue
let back = value as! CLLocationCoordinate2D
check(back.latitude == 46.5 && back.longitude == -23.25, "round trip through NSValue")
check(String(cString: value.objCType).hasPrefix("{CLLocationCoordinate2D="), "objCType of the value")
if withMapKit {
	let selector = Selector(("valueWithMKCoordinate:"))
	if NSValue.responds(to: selector) {
		typealias Factory = @convention(c) (AnyClass, Selector, CLLocationCoordinate2D) -> NSValue
		let factory = unsafeBitCast(NSValue.method(for: selector), to: Factory.self)
		let theirs = factory(NSValue.self, selector, coordinate)
		check(String(cString: theirs.objCType) == String(cString: value.objCType), "objCType of MapKit's factory")
	} else {
		check(false, "MapKit adds +[NSValue valueWithMKCoordinate:]")
	}
}
let object: AnyObject = value
check((object as? CLLocationCoordinate2D)?.longitude == -23.25, "conditional cast from AnyObject")
check((NSNumber(value: 1) as AnyObject as? CLLocationCoordinate2D) == nil, "an NSNumber is not a coordinate")

exit(failures == 0 ? 0 : 1)
