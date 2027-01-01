// The SceneKit overlay's vector and matrix conversions, under Darling.
// SCNBoundingVolume is not exercised here: tests/src/scenekit_bounding_volume.m in darlinghq/darling covers its methods.
import Foundation
import CoreGraphics
import SceneKit
import simd
import QuartzCore

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func close(_ a: Double, _ b: Double) -> Bool { return abs(a - b) < 1e-5 }

let fromCGFloat = SCNVector3(CGFloat(1.5), CGFloat(-2.5), CGFloat(3.5))
check(close(Double(fromCGFloat.x), 1.5) && close(Double(fromCGFloat.y), -2.5) && close(Double(fromCGFloat.z), 3.5),
      "SCNVector3(CGFloat, CGFloat, CGFloat)")
let fromInt = SCNVector3(1, -2, 3)
check(close(Double(fromInt.x), 1) && close(Double(fromInt.y), -2) && close(Double(fromInt.z), 3),
      "SCNVector3(Int, Int, Int)")
let fromFloat = SCNVector3(Float(0.5), Float(0.25), Float(-0.125))
check(close(Double(fromFloat.x), 0.5) && close(Double(fromFloat.z), -0.125), "SCNVector3(Float, Float, Float)")

let v4 = SCNVector4(CGFloat(1), CGFloat(2), CGFloat(3), CGFloat(4))
check(close(Double(v4.w), 4), "SCNVector4(CGFloat, CGFloat, CGFloat, CGFloat)")
let v4i = SCNVector4(4, 3, 2, 1)
check(close(Double(v4i.x), 4) && close(Double(v4i.w), 1), "SCNVector4(Int, Int, Int, Int)")

let simd3 = SIMD3<Float>(fromCGFloat)
check(simd3.x == 1.5 && simd3.y == -2.5 && simd3.z == 3.5, "SIMD3<Float>(SCNVector3)")
check(SIMD3<Double>(fromCGFloat).y == -2.5, "SIMD3<Double>(SCNVector3)")
check(SIMD4<Float>(v4).w == 4, "SIMD4<Float>(SCNVector4)")
check(SCNVector3(simd3).y == fromCGFloat.y, "SCNVector3(SIMD3<Float>) round trip")

// Column-major: columns.N of the matrix is row N of CATransform3D (mN1...mN4).
let matrix = simd_float4x4(columns: (SIMD4<Float>(1, 2, 3, 4), SIMD4<Float>(5, 6, 7, 8),
                                     SIMD4<Float>(9, 10, 11, 12), SIMD4<Float>(13, 14, 15, 16)))
let transform = CATransform3D(matrix)
check(close(Double(transform.m11), 1) && close(Double(transform.m14), 4) &&
      close(Double(transform.m21), 5) && close(Double(transform.m41), 13) && close(Double(transform.m44), 16),
      "CATransform3D(simd_float4x4)")
let back = simd_float4x4(transform)
check(back.columns.0 == matrix.columns.0 && back.columns.3 == matrix.columns.3,
      "simd_float4x4(CATransform3D) round trip")
let doubleTransform = CATransform3D(simd_double4x4(transform))
check(close(Double(doubleTransform.m32), 10), "CATransform3D(simd_double4x4)")

// NSValue bridging: SceneKit boxes the vectors as CGRect values, a round trip keeps the value, and an NSValue of
// another type, including one of the same size, does not bridge.
let boxed3 = fromCGFloat as NSValue
check(String(cString: boxed3.objCType) == String(cString: NSValue(rect: .zero).objCType),
      "SCNVector3 bridges to an NSValue holding a CGRect")
let unboxed3 = boxed3 as? SCNVector3
check(unboxed3.map { close(Double($0.x), 1.5) && close(Double($0.y), -2.5) && close(Double($0.z), 3.5) } ?? false,
      "NSValue as? SCNVector3 round trip")
let unboxed4 = (v4 as NSValue) as? SCNVector4
check(unboxed4.map { close(Double($0.x), 1) && close(Double($0.w), 4) } ?? false, "NSValue as? SCNVector4 round trip")
check(NSValue(point: NSPoint(x: 1, y: 2)) as? SCNVector3 == nil, "an NSPoint NSValue does not bridge to SCNVector3")
var sameSize = (1.0, 2.0, 3.0, 4.0)
let otherTag = withUnsafeBytes(of: &sameSize) { NSValue(bytes: $0.baseAddress!, objCType: "{Other=dddd}") }
check(otherTag as? SCNVector4 == nil, "an NSValue of another 32-byte struct does not bridge to SCNVector4")
let boxedRect = (SCNVector4(1, 2, 3, 4) as NSValue).rectValue
check(boxedRect == CGRect(x: 1, y: 2, width: 3, height: 4), "SCNVector4 fills origin.x, origin.y, size.width, size.height")
check((SCNVector3(5, 6, 7) as NSValue).rectValue == CGRect(x: 5, y: 6, width: 7, height: 0),
      "SCNVector3 leaves size.height 0")
let fromRect = NSValue(rect: CGRect(x: 5, y: 6, width: 7, height: 8)) as? SCNVector4
check(fromRect.map { $0.x == 5 && $0.y == 6 && $0.z == 7 && $0.w == 8 } ?? false, "an NSValue rect bridges to SCNVector4")
let array3 = [fromCGFloat, fromInt] as NSArray
check((array3 as? [SCNVector3])?.count == 2, "[SCNVector3] bridges through NSArray")

print(failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
