// OpenCL overlay: clSetKernelArgsListAPPLE with an empty argument list, which needs no device.
// Exits non-zero on failure.

import Foundation
import OpenCL

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

// With no arguments Darling's clSetKernelArgsVaListAPPLE never looks at the kernel.
let kernel = OpaquePointer(bitPattern: 1)!
check(clSetKernelArgsListAPPLE(kernel, 0) == CL_SUCCESS, "empty argument list succeeds")

exit(failures == 0 ? 0 : 1)
