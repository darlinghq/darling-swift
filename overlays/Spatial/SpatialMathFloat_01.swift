import Darwin
import simd

// Geometry of the Spatial value types, written for the Float flavour; the Float flavour is derived from it
// textually (gen.py). Conventions: right-handed coordinates, quaternions act as q v q^-1, a concatenation applies
// the receiver first and the argument second.

// MARK: Angle
@inline(__always) func spAngleFloat_sin(_ a: Angle2DFloat) -> Float { sin(a.radians) }
@inline(__always) func spAngleFloat_cos(_ a: Angle2DFloat) -> Float { cos(a.radians) }
@inline(__always) func spAngleFloat_tan(_ a: Angle2DFloat) -> Float { tan(a.radians) }
@inline(__always) func spAngleFloat_sinh(_ a: Angle2DFloat) -> Float { sinh(a.radians) }
@inline(__always) func spAngleFloat_cosh(_ a: Angle2DFloat) -> Float { cosh(a.radians) }
@inline(__always) func spAngleFloat_tanh(_ a: Angle2DFloat) -> Float { tanh(a.radians) }
@inline(__always) func spAngleFloat_asin(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: asin(x)) }
@inline(__always) func spAngleFloat_acos(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: acos(x)) }
@inline(__always) func spAngleFloat_atan(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atan(x)) }
@inline(__always) func spAngleFloat_asinh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: asinh(x)) }
@inline(__always) func spAngleFloat_acosh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: acosh(x)) }
@inline(__always) func spAngleFloat_atanh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atanh(x)) }
@inline(__always) func spAngleFloat_atan2(_ y: Float, _ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atan2(y, x)) }
@inline(__always) func spAngleFloat_negate(_ a: Angle2DFloat) -> Angle2DFloat { Angle2DFloat(radians: -a.radians) }
/// The angle wrapped into (-pi, pi].
func spAngleFloat_normalize(_ a: Angle2DFloat) -> Angle2DFloat {
    let twoPi = 2 * Float.pi
    var r = a.radians.truncatingRemainder(dividingBy: twoPi)
    if r > Float.pi { r -= twoPi } else if r <= -Float.pi { r += twoPi }
    return Angle2DFloat(radians: r)
}

// MARK: Vector, point, size, rotation axis constructors
@inline(__always) func spVector3DFloat_makeWithVector(_ v: simd_float3) -> Vector3DFloat { var r = Vector3DFloat(); r.vector = v; return r }
@inline(__always) func spVector3DFloat_make(_ x: Float, _ y: Float, _ z: Float) -> Vector3DFloat { spVector3DFloat_makeWithVector(simd_float3(x, y, z)) }
@inline(__always) func spVector3DFloat_makeWithSize(_ s: Size3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(s.vector) }
@inline(__always) func spVector3DFloat_makeWithPoint(_ p: Point3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(p.vector) }
@inline(__always) func spVector3DFloat_makeWithRotationAxis(_ a: RotationAxis3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(a.vector) }

@inline(__always) func spPoint3DFloat_makeWithVector(_ v: simd_float3) -> Point3DFloat { var r = Point3DFloat(); r.vector = v; return r }
@inline(__always) func spPoint3DFloat_make(_ x: Float, _ y: Float, _ z: Float) -> Point3DFloat { spPoint3DFloat_makeWithVector(simd_float3(x, y, z)) }
@inline(__always) func spPoint3DFloat_makeWithSize(_ s: Size3DFloat) -> Point3DFloat { spPoint3DFloat_makeWithVector(s.vector) }

@inline(__always) func spSize3DFloat_makeWithVector(_ v: simd_float3) -> Size3DFloat { var r = Size3DFloat(); r.vector = v; return r }
@inline(__always) func spSize3DFloat_makeWithVector(_ v: Vector3DFloat) -> Size3DFloat { spSize3DFloat_makeWithVector(v.vector) }
@inline(__always) func spSize3DFloat_make(_ w: Float, _ h: Float, _ d: Float) -> Size3DFloat { spSize3DFloat_makeWithVector(simd_float3(w, h, d)) }
@inline(__always) func spSize3DFloat_makeWithPoint(_ p: Point3DFloat) -> Size3DFloat { spSize3DFloat_makeWithVector(p.vector) }

@inline(__always) func spRotationAxis3DFloat_makeWithVector(_ v: simd_float3) -> RotationAxis3DFloat { var r = RotationAxis3DFloat(); r.vector = v; return r }
@inline(__always) func spRotationAxis3DFloat_make(_ x: Float, _ y: Float, _ z: Float) -> RotationAxis3DFloat { spRotationAxis3DFloat_makeWithVector(simd_float3(x, y, z)) }

// MARK: Vector algebra
@inline(__always) func spVector3DFloat_dotProduct(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Float { simd_dot(a.vector, b.vector) }
@inline(__always) func spVector3DFloat_crossProduct(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(simd_cross(a.vector, b.vector)) }
@inline(__always) func spVector3DFloat_length(_ a: Vector3DFloat) -> Float { simd_length(a.vector) }
@inline(__always) func spVector3DFloat_lengthSquared(_ a: Vector3DFloat) -> Float { simd_length_squared(a.vector) }
@inline(__always) func spVector3DFloat_normalize(_ a: Vector3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(a.vector / simd_length(a.vector)) }
@inline(__always) func spVector3DFloat_project(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Vector3DFloat {
    spVector3DFloat_makeWithVector(b.vector * (simd_dot(a.vector, b.vector) / simd_dot(b.vector, b.vector)))
}
@inline(__always) func spVector3DFloat_reflect(_ a: Vector3DFloat, _ n: Vector3DFloat) -> Vector3DFloat {
    spVector3DFloat_makeWithVector(a.vector - 2 * simd_dot(a.vector, n.vector) * n.vector)
}
@inline(__always) func spVector3DFloat_scaleBy(_ a: Vector3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Vector3DFloat {
    spVector3DFloat_makeWithVector(a.vector * simd_float3(x, y, z))
}
@inline(__always) func spVector3DFloat_scaleBySize(_ a: Vector3DFloat, _ s: Size3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(a.vector * s.vector) }
@inline(__always) func spVector3DFloat_scaleUniform(_ a: Vector3DFloat, _ s: Float) -> Vector3DFloat { spVector3DFloat_makeWithVector(a.vector * s) }
@inline(__always) func spVector3DFloat_rotateByQuaternion(_ a: Vector3DFloat, _ q: simd_quatf) -> Vector3DFloat { spVector3DFloat_makeWithVector(simd_act(q, a.vector)) }
@inline(__always) func spVector3DFloat_rotate(_ a: Vector3DFloat, _ r: Rotation3DFloat) -> Vector3DFloat { spVector3DFloat_rotateByQuaternion(a, r.quaternion) }
/// The shortest-arc rotation taking the direction of `a` onto the direction of `b`.
func spVector3DFloat_rotationToVector(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Rotation3DFloat {
    var r = Rotation3DFloat()
    r.quaternion = simd_quaternion(simd_normalize(a.vector), simd_normalize(b.vector))
    return r
}

// The named axis drives the other two coordinates (X124): along x, y gains f1 * x and z gains f2 * x.
@inline(__always) func spVector3DFloat_shearComponents(_ v: simd_float3, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> simd_float3 {
    var r = v
    switch axis.rawValue {
    case 1: r.y = v.y + f1 * v.x; r.z = v.z + f2 * v.x
    case 2: r.x = v.x + f1 * v.y; r.z = v.z + f2 * v.y
    default: r.x = v.x + f1 * v.z; r.y = v.y + f2 * v.z
    }
    return r
}
@inline(__always) func spVector3DFloat_shear(_ a: Vector3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Vector3DFloat {
    spVector3DFloat_makeWithVector(spVector3DFloat_shearComponents(a.vector, axis, f1, f2))
}

// MARK: Size
@inline(__always) func spSize3DFloat_isValid(_ s: Size3DFloat) -> Bool { s.vector.x.isFinite && s.vector.y.isFinite && s.vector.z.isFinite }
@inline(__always) func spSize3DFloat_scaleBy(_ a: Size3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Size3DFloat {
    spSize3DFloat_makeWithVector(a.vector * simd_float3(x, y, z))
}
@inline(__always) func spSize3DFloat_shear(_ a: Size3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Size3DFloat {
    spSize3DFloat_makeWithVector(spVector3DFloat_shearComponents(a.vector, axis, f1, f2))
}
/// The component-wise minimum: the extent two boxes anchored at the same corner share.
@inline(__always) func spSize3DFloat_intersection(_ a: Size3DFloat, _ b: Size3DFloat) -> Size3DFloat { spSize3DFloat_makeWithVector(simd_min(a.vector, b.vector)) }
func spSize3DFloat_containsAnyPoint(_ s: Size3DFloat, _ points: UnsafePointer<Point3DFloat>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= .zero) && all(p .<= s.vector) { return true }
    }
    return false
}

// MARK: Rotation, quaternion
@inline(__always) func spRotation3DFloat_makeWithQuaternion(_ q: simd_quatf) -> Rotation3DFloat { var r = Rotation3DFloat(); r.quaternion = q; return r }
@inline(__always) func spRotation3DFloat_isValid(_ r: Rotation3DFloat) -> Bool {
    let v = r.quaternion.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && v.w.isFinite && simd_length_squared(v) > 0
}
@inline(__always) func spRotation3DFloat_equalToRotation(_ a: Rotation3DFloat, _ b: Rotation3DFloat) -> Bool { all(a.quaternion.vector .== b.quaternion.vector) }
/// Two rotations are close when their quaternions are, up to sign (q and -q are the same rotation).
func spRotation3DFloat_almostEqualToRotation(_ a: Rotation3DFloat, _ b: Rotation3DFloat, _ tolerance: Float) -> Bool {
    let d = min(simd_length(a.quaternion.vector - b.quaternion.vector), simd_length(a.quaternion.vector + b.quaternion.vector))
    return d <= tolerance
}

// MARK: Rect
@inline(__always) func spRect3DFloat_makeAtOriginWithVector(_ o: simd_float3, _ s: simd_float3) -> Rect3DFloat {
    var r = Rect3DFloat(); r.origin = spPoint3DFloat_makeWithVector(o); r.size = spSize3DFloat_makeWithVector(s); return r
}
@inline(__always) func spRect3DFloat_makeAtCenterWithVector(_ c: simd_float3, _ s: simd_float3) -> Rect3DFloat {
    spRect3DFloat_makeAtOriginWithVector(c - s * 0.5, s)
}
/// A rect with a non-finite origin stands for "no rect" (the null rect).
func spRect3DFloat_null() -> Rect3DFloat {
    spRect3DFloat_makeAtOriginWithVector(simd_float3(repeating: .infinity), .zero)
}
@inline(__always) func spRect3DFloat_isNull(_ r: Rect3DFloat) -> Bool { !(r.origin.vector.x.isFinite && r.origin.vector.y.isFinite && r.origin.vector.z.isFinite) }
func spRect3DFloat_containsAnyPoint(_ r: Rect3DFloat, _ points: UnsafePointer<Point3DFloat>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    let lo = r.origin.vector, hi = r.origin.vector + r.size.vector
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= lo) && all(p .<= hi) { return true }
    }
    return false
}
func spRect3DFloat_intersection(_ a: Rect3DFloat, _ b: Rect3DFloat) -> Rect3DFloat {
    let lo = simd_max(a.origin.vector, b.origin.vector)
    let hi = simd_min(a.origin.vector + a.size.vector, b.origin.vector + b.size.vector)
    if any(hi .< lo) { return spRect3DFloat_null() }
    return spRect3DFloat_makeAtOriginWithVector(lo, hi - lo)
}
/// The box through the images of the eight corners of `r` under `f`.
func spRect3DFloat_bounds(_ r: Rect3DFloat, _ f: (simd_float3) -> simd_float3) -> Rect3DFloat {
    var lo = simd_float3(repeating: .infinity), hi = simd_float3(repeating: -.infinity)
    let o = r.origin.vector, s = r.size.vector
    for i in 0..<8 {
        let c = o + simd_float3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)
        let p = f(c)
        lo = simd_min(lo, p); hi = simd_max(hi, p)
    }
    return spRect3DFloat_makeAtOriginWithVector(lo, hi - lo)
}
@inline(__always) func spRect3DFloat_scaleBy(_ r: Rect3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Rect3DFloat {
    let k = simd_float3(x, y, z)
    return spRect3DFloat_bounds(r) { $0 * k }
}
func spRect3DFloat_shear(_ r: Rect3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Rect3DFloat {
    spRect3DFloat_bounds(r) { spVector3DFloat_shearComponents($0, axis, f1, f2) }
}
func spRect3DFloat_unapplyAffineTransform(_ r: Rect3DFloat, _ t: AffineTransform3DFloat) -> Rect3DFloat {
    let inv = spAffineTransform3DFloat_inverted(t)
    if !spAffineTransform3DFloat_isValid(inv) { return spRect3DFloat_null() }
    return spRect3DFloat_bounds(r) { spAffineTransform3DFloat_applyToPoint(inv, $0) }
}
func spRect3DFloat_unapplyProjectiveTransform(_ r: Rect3DFloat, _ t: ProjectiveTransform3DFloat) -> Rect3DFloat {
    let inv = spProjectiveTransform3DFloat_inverted(t)
    if !spProjectiveTransform3DFloat_isValid(inv) { return spRect3DFloat_null() }
    return spRect3DFloat_bounds(r) { spProjectiveTransform3DFloat_applyToPoint(inv, $0, 1) }
}

// MARK: Matrices
// An affine transform stores the first three rows of a 4x4 matrix as four columns of three: the linear part in
// columns 0..2 and the translation in column 3.
@inline(__always) func spAffineTransform3DFloat_matrix4x4(_ m: simd_float4x3) -> simd_float4x4 {
    simd_float4x4(simd_float4(m.columns.0, 0), simd_float4(m.columns.1, 0), simd_float4(m.columns.2, 0), simd_float4(m.columns.3, 1))
}
@inline(__always) func spAffineTransform3DFloat_applyToPoint(_ t: AffineTransform3DFloat, _ p: simd_float3) -> simd_float3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3
}
@inline(__always) func spAffineTransform3DFloat_applyToDirection(_ t: AffineTransform3DFloat, _ p: simd_float3) -> simd_float3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3 * 0
}
/// Applies a projective transform to (p, w); w = 1 is a point (with the perspective divide), w = 0 a direction.
@inline(__always) func spProjectiveTransform3DFloat_applyToPoint(_ t: ProjectiveTransform3DFloat, _ p: simd_float3, _ w: Float) -> simd_float3 {
    let h = t.matrix * simd_float4(p, w)
    return w == 0 ? simd_float3(h.x, h.y, h.z) : simd_float3(h.x, h.y, h.z) / h.w
}
@inline(__always) func spAffineTransform3DFloat_makeWithMatrix(_ m: simd_float4x4) -> AffineTransform3DFloat {
    var t = AffineTransform3DFloat()
    t.matrix = simd_float4x3(simd_float3(m.columns.0.x, m.columns.0.y, m.columns.0.z), simd_float3(m.columns.1.x, m.columns.1.y, m.columns.1.z),
                              simd_float3(m.columns.2.x, m.columns.2.y, m.columns.2.z), simd_float3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
    return t
}
@inline(__always) func spProjectiveTransform3DFloat_makeWithMatrix(_ m: simd_float4x4) -> ProjectiveTransform3DFloat { var t = ProjectiveTransform3DFloat(); t.matrix = m; return t }
@inline(__always) func spProjectiveTransform3DFloat_invalidMatrix() -> simd_float4x4 { simd_float4x4(simd_float4(repeating: .infinity), simd_float4(repeating: .infinity), simd_float4(repeating: .infinity), simd_float4(repeating: .infinity)) }
@inline(__always) func spProjectiveTransform3DFloat_matrixIsFinite(_ m: simd_float4x4) -> Bool {
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) { return false }
    return true
}
/// The matrix of scale (applied first), rotation, translation.
func spProjectiveTransform3DFloat_compose(_ scale: simd_float3, _ q: simd_quatf, _ t: simd_float3) -> simd_float4x4 {
    let r = simd_matrix3x3(q)
    return simd_float4x4(simd_float4(r.columns.0 * scale.x, 0), simd_float4(r.columns.1 * scale.y, 0), simd_float4(r.columns.2 * scale.z, 0), simd_float4(t, 1))
}
/// The per-column scale of the linear part and its rotation, nil when the part is degenerate or sheared.
func spProjectiveTransform3DFloat_decompose(_ m: simd_float4x4) -> (scale: simd_float3, rotation: simd_quatf, translation: simd_float3)? {
    guard spProjectiveTransform3DFloat_matrixIsFinite(m) else { return nil }
    let c0 = simd_float3(m.columns.0.x, m.columns.0.y, m.columns.0.z)
    let c1 = simd_float3(m.columns.1.x, m.columns.1.y, m.columns.1.z)
    let c2 = simd_float3(m.columns.2.x, m.columns.2.y, m.columns.2.z)
    var s = simd_float3(simd_length(c0), simd_length(c1), simd_length(c2))
    guard s.x > 0, s.y > 0, s.z > 0 else { return nil }
    var r = simd_float3x3(c0 / s.x, c1 / s.y, c2 / s.z)
    if simd_determinant(r) < 0 { s.x = -s.x; r.columns.0 = -r.columns.0 }
    let tol: Float = 1e-6
    let g = r.transpose * r
    guard abs(g.columns.0.y) < tol, abs(g.columns.0.z) < tol, abs(g.columns.1.z) < tol else { return nil }
    return (s, simd_quaternion(r), simd_float3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
}

// MARK: Affine transform
@inline(__always) func spAffineTransform3DFloat_make(_ scale: Size3DFloat, _ rotation: Rotation3DFloat, _ translation: Vector3DFloat) -> AffineTransform3DFloat {
    spAffineTransform3DFloat_makeWithMatrix(spProjectiveTransform3DFloat_compose(scale.vector, rotation.quaternion, translation.vector))
}
func spAffineTransform3DFloat_makeWith4x4Matrix(_ m: simd_float4x4) -> AffineTransform3DFloat {
    // Only matrices whose last row is (0, 0, 0, 1) are affine; anything else is invalid.
    if spProjectiveTransform3DFloat_matrixIsFinite(m), m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 { return spAffineTransform3DFloat_makeWithMatrix(m) }
    return spAffineTransform3DFloat_makeWithMatrix(spProjectiveTransform3DFloat_invalidMatrix())
}
@inline(__always) func spAffineTransform3DFloat_makeWithProjective(_ t: ProjectiveTransform3DFloat) -> AffineTransform3DFloat { spAffineTransform3DFloat_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spAffineTransform3DFloat_makeWithPose(_ p: Pose3DFloat) -> AffineTransform3DFloat { spAffineTransform3DFloat_makeWithMatrix(spPose3DFloat_get4x4Matrix(p)) }
@inline(__always) func spAffineTransform3DFloat_makeWithScaledPose(_ p: ScaledPose3DFloat) -> AffineTransform3DFloat { spAffineTransform3DFloat_makeWithMatrix(spScaledPose3DFloat_get4x4Matrix(p)) }
func spAffineTransform3DFloat_isValid(_ t: AffineTransform3DFloat) -> Bool {
    let m = t.matrix
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite) { return false }
    return true
}
func spAffineTransform3DFloat_inverted(_ t: AffineTransform3DFloat) -> AffineTransform3DFloat {
    let m = spAffineTransform3DFloat_matrix4x4(t.matrix)
    if abs(simd_determinant(m)) > 0 { return spAffineTransform3DFloat_makeWithMatrix(simd_inverse(m)) }
    return spAffineTransform3DFloat_makeWithMatrix(spProjectiveTransform3DFloat_invalidMatrix())
}
@inline(__always) func spAffineTransform3DFloat_getTranslation(_ t: AffineTransform3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(t.matrix.columns.3) }
@inline(__always) func spAffineTransform3DFloat_setTranslation(_ t: inout AffineTransform3DFloat, _ v: Vector3DFloat) { t.matrix.columns.3 = v.vector }
func spAffineTransform3DFloat_getRotation(_ t: AffineTransform3DFloat) -> Rotation3DFloat {
    if let d = spProjectiveTransform3DFloat_decompose(spAffineTransform3DFloat_matrix4x4(t.matrix)) { return spRotation3DFloat_makeWithQuaternion(d.rotation) }
    return spRotation3DFloat_makeWithQuaternion(simd_quatf(vector: simd_float4(repeating: .nan)))
}
@inline(__always) func spAffineTransform3DFloat_scaleBy(_ t: AffineTransform3DFloat, _ x: Float, _ y: Float, _ z: Float) -> AffineTransform3DFloat {
    spAffineTransform3DFloat_makeWithMatrix(spAffineTransform3DFloat_matrix4x4(t.matrix) * simd_float4x4(diagonal: simd_float4(x, y, z, 1)))
}
func spAffineTransform3DFloat_makeShear(_ axis: Axis3D, _ f1: Float, _ f2: Float) -> AffineTransform3DFloat {
    let id = simd_float4x4(diagonal: simd_float4(1, 1, 1, 1))
    let c = [id.columns.0, id.columns.1, id.columns.2].enumerated().map { i, col -> simd_float4 in
        let v = spVector3DFloat_shearComponents(simd_float3(col.x, col.y, col.z), axis, f1, f2)
        return simd_float4(v, 0)
    }
    return spAffineTransform3DFloat_makeWithMatrix(simd_float4x4(c[0], c[1], c[2], simd_float4(0, 0, 0, 1)))
}
@inline(__always) func spAffineTransform3DFloat_shear(_ t: AffineTransform3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> AffineTransform3DFloat {
    spAffineTransform3DFloat_concatenation(t, spAffineTransform3DFloat_makeShear(axis, f1, f2))
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func spAffineTransform3DFloat_concatenation(_ a: AffineTransform3DFloat, _ b: AffineTransform3DFloat) -> AffineTransform3DFloat {
    spAffineTransform3DFloat_makeWithMatrix(spAffineTransform3DFloat_matrix4x4(a.matrix) * spAffineTransform3DFloat_matrix4x4(b.matrix))
}
func spVector3DFloat_axisMask(_ axes: Axis3D) -> simd_float3 {
    simd_float3((axes.rawValue & 1) != 0 ? 1 : 0, (axes.rawValue & 2) != 0 ? 1 : 0, (axes.rawValue & 4) != 0 ? 1 : 0)
}
/// Whether the scale of the linear part is equal over the given axes.
func spProjectiveTransform3DFloat_uniformScale(_ m: simd_float4x4, _ axes: Axis3D) -> Bool {
    guard let d = spProjectiveTransform3DFloat_decompose(m) else { return false }
    let mask = spVector3DFloat_axisMask(axes)
    let picked = (0..<3).filter { mask[$0] != 0 }.map { abs(d.scale[$0]) }
    guard let first = picked.first else { return true }
    return picked.allSatisfy { abs($0 - first) <= Float.ulpOfOne.squareRoot() * 0.1 * max(1, first) }
}
@inline(__always) func spAffineTransform3DFloat_isUniformOverDimensions(_ t: AffineTransform3DFloat, _ axes: Axis3D) -> Bool { spProjectiveTransform3DFloat_uniformScale(spAffineTransform3DFloat_matrix4x4(t.matrix), axes) }
func spAffineTransform3DFloat_flip(_ t: AffineTransform3DFloat, _ axis: Axis3D) -> AffineTransform3DFloat {
    spAffineTransform3DFloat_makeWithMatrix(simd_float4x4(diagonal: simd_float4(simd_float3(1, 1, 1) - 2 * spVector3DFloat_axisMask(axis), 1)) * spAffineTransform3DFloat_matrix4x4(t.matrix))
}
func spAffineTransform3DFloat_almostEqualToTransform(_ a: AffineTransform3DFloat, _ b: AffineTransform3DFloat, _ tolerance: Float) -> Bool {
    spProjectiveTransform3DFloat_matricesClose(spAffineTransform3DFloat_matrix4x4(a.matrix), spAffineTransform3DFloat_matrix4x4(b.matrix), tolerance)
}
func spProjectiveTransform3DFloat_matricesClose(_ a: simd_float4x4, _ b: simd_float4x4, _ tolerance: Float) -> Bool {
    let d = a - b
    for c in [d.columns.0, d.columns.1, d.columns.2, d.columns.3] where !(abs(c.x) <= tolerance && abs(c.y) <= tolerance && abs(c.z) <= tolerance && abs(c.w) <= tolerance) { return false }
    return true
}

// MARK: Projective transform
@inline(__always) func __SPProjectiveTransform3DFloatMake(_ scale: Size3DFloat, _ rotation: Rotation3DFloat, _ translation: Vector3DFloat) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatCompose(scale.vector, rotation.quaternion, translation.vector))
}
