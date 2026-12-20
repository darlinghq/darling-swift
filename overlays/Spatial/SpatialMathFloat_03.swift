import Darwin
import simd

/// Whether the linear part maps each axis onto an axis (a scale combined with quarter turns).
func __SPProjectiveTransform3DFloatIsRectilinear(_ m: simd_float4x4) -> Bool {
    let cols = [m.columns.0, m.columns.1, m.columns.2]
    var rows = Set<Int>()
    for c in cols {
        let nonzero = [c.x, c.y, c.z].enumerated().filter { $0.element != 0 }
        guard nonzero.count == 1, rows.insert(nonzero[0].offset).inserted else { return false }
    }
    return true
}

extension Angle2DFloat {
    public static var zero: Angle2DFloat { Angle2DFloat(radians: 0) }
}
@inline(__always) func __SPPoint3DFloatMakeWithVector(_ v: Vector3DFloat) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(v.vector) }
@inline(__always) func __SPRotationAxis3DFloatMakeWithVector(_ v: Vector3DFloat) -> RotationAxis3DFloat { __SPRotationAxis3DFloatMakeWithVector(v.vector) }
@inline(__always) func __SPPoint3DFloatAlmostEqualToPoint(_ a: Point3DFloat, _ b: Point3DFloat, _ tolerance: Float) -> Bool { simd_length(a.vector - b.vector) <= tolerance }
extension AffineTransform3DFloat {
    init(truncating m: simd_float4x4) { self = __SPAffineTransform3DFloatMakeWithMatrix(m) }
}
