// GLKit overlay: subscripts of the vector, matrix and quaternion types.
// The getters are @inlinable, so this runs copies inlined into the test, not the dylib's code; the export list
// covers the dylib.
// Exits non-zero on failure.

import Foundation
import GLKit

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

// Fills the C union with 1, 2, 3, ... so that element i must read i + 1.
func filled<T>(_ value: T) -> T {
	var copy = value
	withUnsafeMutableBytes(of: &copy) { bytes in
		for i in 0..<bytes.count / MemoryLayout<Float>.stride {
			bytes.storeBytes(of: Float(i + 1), toByteOffset: i * MemoryLayout<Float>.stride, as: Float.self)
		}
	}
	return copy
}

func expect(_ count: Int, _ element: (Int) -> Float, _ name: String) {
	check((0..<count).allSatisfy { element($0) == Float($0 + 1) }, "\(name)[0..<\(count)]")
}

let m2 = filled(GLKMatrix2()), m3 = filled(GLKMatrix3()), m4 = filled(GLKMatrix4())
let v2 = filled(GLKVector2()), v3 = filled(GLKVector3()), v4 = filled(GLKVector4())
let q = filled(GLKQuaternion())
expect(4, { m2[$0] }, "GLKMatrix2")
expect(9, { m3[$0] }, "GLKMatrix3")
expect(16, { m4[$0] }, "GLKMatrix4")
expect(2, { v2[$0] }, "GLKVector2")
expect(3, { v3[$0] }, "GLKVector3")
expect(4, { v4[$0] }, "GLKVector4")
expect(4, { q[$0] }, "GLKQuaternion")

exit(failures == 0 ? 0 : 1)
