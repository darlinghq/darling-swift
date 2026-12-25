// Photos overlay: the PHProjectChangeRequest.removeAssets overloads are exported (they are not called).
// Exits non-zero on failure.

import Foundation
import Photos

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

func use(_ request: PHProjectChangeRequest, _ assets: [PHAsset], _ result: PHFetchResult<PHAsset>) {
	request.removeAssets(assets)
	request.removeAssets(result)
}

// Calls bind lazily, so linking them does not show that the functions exist: look their names up.
let overlay = dlopen("/usr/lib/swift/libswiftPhotos.dylib", RTLD_NOW)
check(overlay != nil, "libswiftPhotos loads")
for name in [
	"$sSo22PHProjectChangeRequestC6PhotosE12removeAssetsyyxSlRzSo7PHAssetC7ElementRtzlF",
	"$sSo22PHProjectChangeRequestC6PhotosE12removeAssetsyySo13PHFetchResultCySo7PHAssetCGF",
] {
	check(overlay != nil && dlsym(overlay, name) != nil, name)
}

exit(failures == 0 ? 0 : 1)
