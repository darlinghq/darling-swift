// MapKit overlay: MKCoordinateSpan bridging to and from NSValue. Exits non-zero on failure.

import Foundation
import MapKit

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let span = MKCoordinateSpan(latitudeDelta: 1.5, longitudeDelta: -2.25)
let value = span as NSValue
let back = value as! MKCoordinateSpan
check(back.latitudeDelta == 1.5 && back.longitudeDelta == -2.25, "round trip through NSValue")
check(String(cString: value.objCType) == String(cString: NSValue(mkCoordinateSpan: span).objCType), "objCType of the value")
let object: AnyObject = value
check((object as? MKCoordinateSpan)?.longitudeDelta == -2.25, "conditional cast from AnyObject")
check((NSNumber(value: 1) as AnyObject as? MKCoordinateSpan) == nil, "an NSNumber is not a span")

exit(failures == 0 ? 0 : 1)
