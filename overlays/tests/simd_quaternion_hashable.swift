// simd_quatf and simd_quatd Equatable and Hashable conformances from the simd overlay.
import simd

let marker = "SMALLGAPS_SIMD_QUAT_HASHABLE_MARKER_5d02"
var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let f1 = simd_quatf(vector: SIMD4<Float>(1, 2, 3, 4)), f2 = simd_quatf(vector: SIMD4<Float>(1, 2, 3, 4))
let f3 = simd_quatf(vector: SIMD4<Float>(1, 2, 3, 5))
check(f1 == f2 && f1 != f3, "simd_quatf equality")
check(f1.hashValue == f2.hashValue && Set([f1, f2, f3]).count == 2, "simd_quatf hashing")
let d1 = simd_quatd(vector: SIMD4<Double>(1, 2, 3, 4)), d2 = simd_quatd(vector: SIMD4<Double>(1, 2, 3, 4))
let d3 = simd_quatd(vector: SIMD4<Double>(0, 2, 3, 4))
check(d1 == d2 && d1 != d3, "simd_quatd equality")
check(d1.hashValue == d2.hashValue && Set([d1, d2, d3]).count == 2, "simd_quatd hashing")
check(simd_quatf(vector: SIMD4<Float>(0, 1, 2, 3)).hashValue == simd_quatf(vector: SIMD4<Float>(-0.0, 1, 2, 3)).hashValue
	&& simd_quatf(vector: SIMD4<Float>(0, 1, 2, 3)) == simd_quatf(vector: SIMD4<Float>(-0.0, 1, 2, 3)), "simd_quatf +0 and -0 lanes are equal and hash equal")
check(simd_quatd(vector: SIMD4<Double>(1, 0, 2, 3)).hashValue == simd_quatd(vector: SIMD4<Double>(1, -0.0, 2, 3)).hashValue, "simd_quatd +0 and -0 lanes hash equal")
// every lane contributes: a hash that ignored a lane (or was constant) would collide for these
let lanes: [SIMD4<Float>] = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1], [1, 2, 3, 4], [4, 3, 2, 1], [0, 0, 0, 0]]
check(Set(lanes.map { simd_quatf(vector: $0).hashValue }).count == lanes.count, "simd_quatf hashes differ across lanes and values")
let lanesD: [SIMD4<Double>] = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1], [1, 2, 3, 4], [4, 3, 2, 1]]
check(Set(lanesD.map { simd_quatd(vector: $0).hashValue }).count == lanesD.count, "simd_quatd hashes differ across lanes and values")
print(marker)
exit(failures == 0 ? 0 : 1)
