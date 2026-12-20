import Darwin
import simd

/// Whether the linear part maps each axis onto an axis (a scale combined with quarter turns).
func __SPProjectiveTransform3DIsRectilinear(_ m: simd_double4x4) -> Bool {
    let cols = [m.columns.0, m.columns.1, m.columns.2]
    var rows = Set<Int>()
    for c in cols {
        let nonzero = [c.x, c.y, c.z].enumerated().filter { $0.element != 0 }
        guard nonzero.count == 1, rows.insert(nonzero[0].offset).inserted else { return false }
    }
    return true
}

extension Angle2D {
    public static var zero: Angle2D { Angle2D(radians: 0) }
}
@inline(__always) func __SPPoint3DMakeWithVector(_ v: Vector3D) -> Point3D { __SPPoint3DMakeWithVector(v.vector) }
@inline(__always) func __SPRotationAxis3DMakeWithVector(_ v: Vector3D) -> RotationAxis3D { __SPRotationAxis3DMakeWithVector(v.vector) }
@inline(__always) func __SPPoint3DAlmostEqualToPoint(_ a: Point3D, _ b: Point3D, _ tolerance: Double) -> Bool { simd_length(a.vector - b.vector) <= tolerance }
extension AffineTransform3D {
    init(truncating m: simd_double4x4) { self = __SPAffineTransform3DMakeWithMatrix(m) }
}
