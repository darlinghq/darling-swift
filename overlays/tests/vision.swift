// Vision overlay: the VNFaceLandmarkRegion2D accessors are exported (they are not called: Darling makes no regions).
// Exits non-zero on failure.

import Foundation
import Vision

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

func use(_ region: VNFaceLandmarkRegion2D) -> Int {
	region.normalizedPoints.count + region.pointsInImage(imageSize: CGSize(width: 1, height: 1)).count
}

// Calls bind lazily, so linking them does not show that the functions exist: look their names up.
let overlay = dlopen("/usr/lib/swift/libswiftVision.dylib", RTLD_NOW)
check(overlay != nil, "libswiftVision loads")
for name in [
	"$sSo22VNFaceLandmarkRegion2DC6VisionE16normalizedPointsSaySo7CGPointVGvg",
	"$sSo22VNFaceLandmarkRegion2DC6VisionE13pointsInImage9imageSizeSaySo7CGPointVGSo6CGSizeV_tF",
] {
	check(overlay != nil && dlsym(overlay, name) != nil, name)
}

exit(failures == 0 ? 0 : 1)
