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
@inline(__always) func spProjectiveTransform3DFloat_make(_ scale: Size3DFloat, _ rotation: Rotation3DFloat, _ translation: Vector3DFloat) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_makeWithMatrix(spProjectiveTransform3DFloat_compose(scale.vector, rotation.quaternion, translation.vector))
}
@inline(__always) func spProjectiveTransform3DFloat_makeWithPose(_ p: Pose3DFloat) -> ProjectiveTransform3DFloat { spProjectiveTransform3DFloat_makeWithMatrix(spPose3DFloat_get4x4Matrix(p)) }
@inline(__always) func spProjectiveTransform3DFloat_makeWithScaledPose(_ p: ScaledPose3DFloat) -> ProjectiveTransform3DFloat { spProjectiveTransform3DFloat_makeWithMatrix(spScaledPose3DFloat_get4x4Matrix(p)) }
@inline(__always) func spProjectiveTransform3DFloat_isValid(_ t: ProjectiveTransform3DFloat) -> Bool { spProjectiveTransform3DFloat_matrixIsFinite(t.matrix) }
func spProjectiveTransform3DFloat_inverted(_ t: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
    if spProjectiveTransform3DFloat_matrixIsFinite(t.matrix), abs(simd_determinant(t.matrix)) > 0 { return spProjectiveTransform3DFloat_makeWithMatrix(simd_inverse(t.matrix)) }
    return spProjectiveTransform3DFloat_makeWithMatrix(spProjectiveTransform3DFloat_invalidMatrix())
}
@inline(__always) func spProjectiveTransform3DFloat_getTranslation(_ t: ProjectiveTransform3DFloat) -> Vector3DFloat {
    let c = t.matrix.columns.3
    return spVector3DFloat_make(c.x, c.y, c.z)
}
@inline(__always) func spProjectiveTransform3DFloat_setTranslation(_ t: inout ProjectiveTransform3DFloat, _ v: Vector3DFloat) {
    t.matrix.columns.3 = simd_float4(v.vector, t.matrix.columns.3.w)
}
func spProjectiveTransform3DFloat_getRotation(_ t: ProjectiveTransform3DFloat) -> Rotation3DFloat {
    if let d = spProjectiveTransform3DFloat_decompose(t.matrix) { return spRotation3DFloat_makeWithQuaternion(d.rotation) }
    return spRotation3DFloat_makeWithQuaternion(simd_quatf(vector: simd_float4(repeating: .nan)))
}
func spProjectiveTransform3DFloat_getScale(_ t: ProjectiveTransform3DFloat) -> Size3DFloat {
    if let d = spProjectiveTransform3DFloat_decompose(t.matrix) { return spSize3DFloat_makeWithVector(simd_abs(d.scale)) }
    return spSize3DFloat_makeWithVector(simd_float3(repeating: .nan))
}
@inline(__always) func spProjectiveTransform3DFloat_scaleBy(_ t: ProjectiveTransform3DFloat, _ x: Float, _ y: Float, _ z: Float) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_makeWithMatrix(t.matrix * simd_float4x4(diagonal: simd_float4(x, y, z, 1)))
}
func spProjectiveTransform3DFloat_makeShear(_ axis: Axis3D, _ f1: Float, _ f2: Float) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_makeWithMatrix(spAffineTransform3DFloat_matrix4x4(spAffineTransform3DFloat_makeShear(axis, f1, f2).matrix))
}
@inline(__always) func spProjectiveTransform3DFloat_concatenation(_ a: ProjectiveTransform3DFloat, _ b: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_makeWithMatrix(a.matrix * b.matrix)
}
@inline(__always) func spProjectiveTransform3DFloat_shear(_ t: ProjectiveTransform3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_concatenation(t, spProjectiveTransform3DFloat_makeShear(axis, f1, f2))
}
@inline(__always) func spProjectiveTransform3DFloat_isUniformOverDimensions(_ t: ProjectiveTransform3DFloat, _ axes: Axis3D) -> Bool { spProjectiveTransform3DFloat_uniformScale(t.matrix, axes) }
func spProjectiveTransform3DFloat_flip(_ t: ProjectiveTransform3DFloat, _ axis: Axis3D) -> ProjectiveTransform3DFloat {
    spProjectiveTransform3DFloat_makeWithMatrix(simd_float4x4(diagonal: simd_float4(simd_float3(1, 1, 1) - 2 * spVector3DFloat_axisMask(axis), 1)) * t.matrix)
}
@inline(__always) func spProjectiveTransform3DFloat_almostEqualToTransform(_ a: ProjectiveTransform3DFloat, _ b: ProjectiveTransform3DFloat, _ tolerance: Float) -> Bool {
    spProjectiveTransform3DFloat_matricesClose(a.matrix, b.matrix, tolerance)
}

// MARK: Apply a transform to vector, size
@inline(__always) func spVector3DFloat_applyAffineTransform(_ v: Vector3DFloat, _ t: AffineTransform3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(spAffineTransform3DFloat_applyToDirection(t, v.vector)) }
@inline(__always) func spVector3DFloat_applyProjectiveTransform(_ v: Vector3DFloat, _ t: ProjectiveTransform3DFloat) -> Vector3DFloat { spVector3DFloat_makeWithVector(spProjectiveTransform3DFloat_applyToPoint(t, v.vector, 0)) }
func spVector3DFloat_unapplyAffineTransform(_ v: Vector3DFloat, _ t: AffineTransform3DFloat) -> Vector3DFloat {
    let inv = spAffineTransform3DFloat_inverted(t)
    return spVector3DFloat_applyAffineTransform(v, inv)
}
func spVector3DFloat_unapplyProjectiveTransform(_ v: Vector3DFloat, _ t: ProjectiveTransform3DFloat) -> Vector3DFloat {
    let inv = spProjectiveTransform3DFloat_inverted(t)
    return spVector3DFloat_applyProjectiveTransform(v, inv)
}
func spSize3DFloat_unapplyAffineTransform(_ s: Size3DFloat, _ t: AffineTransform3DFloat) -> Size3DFloat {
    let inv = spAffineTransform3DFloat_inverted(t)
    if !spAffineTransform3DFloat_isValid(inv) { return spSize3DFloat_makeWithVector(simd_float3(repeating: .nan)) }
    return spRect3DFloat_unapplyAffineTransform(spRect3DFloat_makeAtOriginWithVector(.zero, s.vector), t).size
}
func spSize3DFloat_unapplyProjectiveTransform(_ s: Size3DFloat, _ t: ProjectiveTransform3DFloat) -> Size3DFloat {
    let inv = spProjectiveTransform3DFloat_inverted(t)
    if !spProjectiveTransform3DFloat_isValid(inv) { return spSize3DFloat_makeWithVector(simd_float3(repeating: .nan)) }
    return spRect3DFloat_unapplyProjectiveTransform(spRect3DFloat_makeAtOriginWithVector(.zero, s.vector), t).size
}

// MARK: Pose
// A pose is a rigid transform (rotation, then translation); a scaled pose adds a uniform scale applied first.
@inline(__always) func spPose3DFloat_makeWithVector(_ p: simd_float3, _ q: simd_quatf) -> Pose3DFloat {
    var r = Pose3DFloat(); r.position = spPoint3DFloat_makeWithVector(p); r.rotation = spRotation3DFloat_makeWithQuaternion(q); return r
}
@inline(__always) func spPose3DFloat_make(_ p: Point3DFloat, _ r: Rotation3DFloat) -> Pose3DFloat { spPose3DFloat_makeWithVector(p.vector, r.quaternion) }
/// Rotation taking the +Z basis to `forward`, with `up` fixing the roll. A forward parallel to `up` yields NaN (X127).
func spRotation3DFloat_look(_ forward: simd_float3, _ up: simd_float3) -> simd_quatf {
    let zAxis = simd_normalize(forward)
    let xAxis = simd_normalize(simd_cross(up, zAxis))
    let yAxis = simd_cross(zAxis, xAxis)
    return simd_quaternion(simd_float3x3(xAxis, yAxis, zAxis))
}
@inline(__always) func spPose3DFloat_makeLookAt(_ forward: Vector3DFloat, _ up: Vector3DFloat) -> Pose3DFloat {
    spPose3DFloat_makeWithVector(.zero, spRotation3DFloat_look(forward.vector, up.vector))
}
@inline(__always) func spPose3DFloat_makeLookAt(_ position: Point3DFloat, _ target: Point3DFloat, _ up: Vector3DFloat) -> Pose3DFloat {
    spPose3DFloat_makeWithVector(position.vector, spRotation3DFloat_look(target.vector - position.vector, up.vector))
}
var spPose3DFloat_identity: Pose3DFloat { spPose3DFloat_makeWithVector(.zero, simd_quatf(vector: simd_float4(0, 0, 0, 1))) }
@inline(__always) func spPose3DFloat_get4x4Matrix(_ p: Pose3DFloat) -> simd_float4x4 { spProjectiveTransform3DFloat_compose(simd_float3(repeating: 1), p.rotation.quaternion, p.position.vector) }
func spPose3DFloat_makeWith4x4Matrix(_ m: simd_float4x4) -> Pose3DFloat {
    if let d = spProjectiveTransform3DFloat_decompose(m), all(simd_abs(simd_abs(d.scale) - 1) .< simd_float3(repeating: 1e-6)), d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return spPose3DFloat_makeWithVector(d.translation, d.rotation)
    }
    return spPose3DFloat_makeWithVector(simd_float3(repeating: .nan), simd_quatf(vector: simd_float4(repeating: .nan)))
}
@inline(__always) func spPose3DFloat_makeWithAffineTransform(_ t: AffineTransform3DFloat) -> Pose3DFloat { spPose3DFloat_makeWith4x4Matrix(spAffineTransform3DFloat_matrix4x4(t.matrix)) }
@inline(__always) func spPose3DFloat_makeWithProjectiveTransform(_ t: ProjectiveTransform3DFloat) -> Pose3DFloat { spPose3DFloat_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spPose3DFloat_isValid(_ p: Pose3DFloat) -> Bool {
    let v = p.position.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && spRotation3DFloat_isValid(p.rotation)
}
@inline(__always) func spPose3DFloat_equalToPose(_ a: Pose3DFloat, _ b: Pose3DFloat) -> Bool { all(a.position.vector .== b.position.vector) && spRotation3DFloat_equalToRotation(a.rotation, b.rotation) }
@inline(__always) func spPose3DFloat_almostEqualToPose(_ a: Pose3DFloat, _ b: Pose3DFloat, _ tolerance: Float) -> Bool {
    simd_length(a.position.vector - b.position.vector) <= tolerance && spRotation3DFloat_almostEqualToRotation(a.rotation, b.rotation, tolerance)
}
@inline(__always) func spPose3DFloat_isIdentity(_ p: Pose3DFloat) -> Bool { spPose3DFloat_equalToPose(p, spPose3DFloat_identity) }
func spPose3DFloat_getInverse(_ p: Pose3DFloat) -> Pose3DFloat {
    let qi = simd_inverse(p.rotation.quaternion)
    return spPose3DFloat_makeWithVector(simd_act(qi, -p.position.vector), qi)
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func spPose3DFloat_concatenation(_ a: Pose3DFloat, _ b: Pose3DFloat) -> Pose3DFloat {
    spPose3DFloat_makeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector), simd_mul(a.rotation.quaternion, b.rotation.quaternion))
}
@inline(__always) func spPose3DFloat_translate(_ p: Pose3DFloat, _ v: Vector3DFloat) -> Pose3DFloat { spPose3DFloat_makeWithVector(p.position.vector + v.vector, p.rotation.quaternion) }
@inline(__always) func spPose3DFloat_rotateByQuaternion(_ p: Pose3DFloat, _ q: simd_quatf) -> Pose3DFloat {
    spPose3DFloat_makeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion))
}
@inline(__always) func spPose3DFloat_rotate(_ p: Pose3DFloat, _ r: Rotation3DFloat) -> Pose3DFloat { spPose3DFloat_rotateByQuaternion(p, r.quaternion) }
func spPose3DFloat_flip(_ p: Pose3DFloat, _ axis: Axis3D) -> Pose3DFloat {
    // Mirror the position and the rotation (as a reflected frame) across the plane normal to the axis.
    let k = simd_float3(1, 1, 1) - 2 * spVector3DFloat_axisMask(axis)
    let r = simd_matrix3x3(p.rotation.quaternion)
    let m = simd_float3x3(simd_float3(k.x, 0, 0), simd_float3(0, k.y, 0), simd_float3(0, 0, k.z)) * r * simd_float3x3(simd_float3(k.x, 0, 0), simd_float3(0, k.y, 0), simd_float3(0, 0, k.z))
    return spPose3DFloat_makeWithVector(p.position.vector * k, simd_quaternion(m))
}

@inline(__always) func spScaledPose3DFloat_makeWithVector(_ p: simd_float3, _ q: simd_quatf, _ s: Float) -> ScaledPose3DFloat {
    var r = ScaledPose3DFloat(); r.position = spPoint3DFloat_makeWithVector(p); r.rotation = spRotation3DFloat_makeWithQuaternion(q); r.scale = s; return r
}
@inline(__always) func spScaledPose3DFloat_make(_ p: Point3DFloat, _ r: Rotation3DFloat, _ s: Float) -> ScaledPose3DFloat { spScaledPose3DFloat_makeWithVector(p.vector, r.quaternion, s) }
@inline(__always) func spScaledPose3DFloat_makeLookAt(_ position: Point3DFloat, _ target: Point3DFloat, _ s: Float, _ up: Vector3DFloat) -> ScaledPose3DFloat {
    spScaledPose3DFloat_makeWithVector(position.vector, spRotation3DFloat_look(target.vector - position.vector, up.vector), s)
}
var spScaledPose3DFloat_identity: ScaledPose3DFloat { spScaledPose3DFloat_makeWithVector(.zero, simd_quatf(vector: simd_float4(0, 0, 0, 1)), 1) }
@inline(__always) func spScaledPose3DFloat_get4x4Matrix(_ p: ScaledPose3DFloat) -> simd_float4x4 {
    spProjectiveTransform3DFloat_compose(simd_float3(repeating: p.scale), p.rotation.quaternion, p.position.vector)
}
func spScaledPose3DFloat_makeWith4x4Matrix(_ m: simd_float4x4) -> ScaledPose3DFloat {
    if let d = spProjectiveTransform3DFloat_decompose(m), abs(abs(d.scale.x) - abs(d.scale.y)) < 1e-6 * abs(d.scale.x), abs(abs(d.scale.x) - abs(d.scale.z)) < 1e-6 * abs(d.scale.x),
       d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return spScaledPose3DFloat_makeWithVector(d.translation, d.rotation, d.scale.x)
    }
    return spScaledPose3DFloat_makeWithVector(simd_float3(repeating: .nan), simd_quatf(vector: simd_float4(repeating: .nan)), .nan)
}
@inline(__always) func spScaledPose3DFloat_makeWithAffineTransform(_ t: AffineTransform3DFloat) -> ScaledPose3DFloat { spScaledPose3DFloat_makeWith4x4Matrix(spAffineTransform3DFloat_matrix4x4(t.matrix)) }
@inline(__always) func spScaledPose3DFloat_makeWithProjectiveTransform(_ t: ProjectiveTransform3DFloat) -> ScaledPose3DFloat { spScaledPose3DFloat_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spScaledPose3DFloat_isValid(_ p: ScaledPose3DFloat) -> Bool {
    spPose3DFloat_isValid(spPose3DFloat_make(p.position, p.rotation)) && p.scale.isFinite && p.scale > 0
}
@inline(__always) func spScaledPose3DFloat_equalToPose(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat) -> Bool {
    spPose3DFloat_equalToPose(spPose3DFloat_make(a.position, a.rotation), spPose3DFloat_make(b.position, b.rotation)) && a.scale == b.scale
}
@inline(__always) func spScaledPose3DFloat_almostEqualToPose(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat, _ tolerance: Float) -> Bool {
    spPose3DFloat_almostEqualToPose(spPose3DFloat_make(a.position, a.rotation), spPose3DFloat_make(b.position, b.rotation), tolerance) && abs(a.scale - b.scale) <= tolerance
}
@inline(__always) func spScaledPose3DFloat_isIdentity(_ p: ScaledPose3DFloat) -> Bool { spScaledPose3DFloat_equalToPose(p, spScaledPose3DFloat_identity) }
func spScaledPose3DFloat_getInverse(_ p: ScaledPose3DFloat) -> ScaledPose3DFloat {
    let qi = simd_inverse(p.rotation.quaternion)
    return spScaledPose3DFloat_makeWithVector(simd_act(qi, -p.position.vector) / p.scale, qi, 1 / p.scale)
}
/// Matrix order a * b: `b` is expressed in the frame of `a`.
@inline(__always) func spScaledPose3DFloat_concatenation(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat) -> ScaledPose3DFloat {
    spScaledPose3DFloat_makeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector * a.scale),
                                   simd_mul(a.rotation.quaternion, b.rotation.quaternion), a.scale * b.scale)
}
@inline(__always) func spScaledPose3DFloat_concatenation(_ a: ScaledPose3DFloat, _ b: Pose3DFloat) -> ScaledPose3DFloat {
    spScaledPose3DFloat_concatenation(a, spScaledPose3DFloat_makeWithVector(b.position.vector, b.rotation.quaternion, 1))
}
@inline(__always) func spScaledPose3DFloat_concatenation(_ a: Pose3DFloat, _ b: ScaledPose3DFloat) -> ScaledPose3DFloat {
    spScaledPose3DFloat_concatenation(spScaledPose3DFloat_makeWithVector(a.position.vector, a.rotation.quaternion, 1), b)
}
@inline(__always) func spScaledPose3DFloat_translate(_ p: ScaledPose3DFloat, _ v: Vector3DFloat) -> ScaledPose3DFloat { spScaledPose3DFloat_makeWithVector(p.position.vector + v.vector, p.rotation.quaternion, p.scale) }
@inline(__always) func spScaledPose3DFloat_rotateByQuaternion(_ p: ScaledPose3DFloat, _ q: simd_quatf) -> ScaledPose3DFloat {
    spScaledPose3DFloat_makeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion), p.scale)
}
@inline(__always) func spScaledPose3DFloat_rotate(_ p: ScaledPose3DFloat, _ r: Rotation3DFloat) -> ScaledPose3DFloat { spScaledPose3DFloat_rotateByQuaternion(p, r.quaternion) }
func spScaledPose3DFloat_flip(_ p: ScaledPose3DFloat, _ axis: Axis3D) -> ScaledPose3DFloat {
    let f = spPose3DFloat_flip(spPose3DFloat_make(p.position, p.rotation), axis)
    return spScaledPose3DFloat_makeWithVector(f.position.vector, f.rotation.quaternion, p.scale)
}

// MARK: Pose application
@inline(__always) func spPose3DFloat_applyToDirection(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v) }
@inline(__always) func spPose3DFloat_unapplyToDirection(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v) }
@inline(__always) func spPose3DFloat_applyToPoint(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v) + p.position.vector }
@inline(__always) func spPose3DFloat_unapplyToPoint(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) }
@inline(__always) func spScaledPose3DFloat_applyToDirection(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v * p.scale) }
@inline(__always) func spScaledPose3DFloat_unapplyToDirection(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v) / p.scale }
@inline(__always) func spScaledPose3DFloat_applyToPoint(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v * p.scale) + p.position.vector }
@inline(__always) func spScaledPose3DFloat_unapplyToPoint(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) / p.scale }

// MARK: simd shims
// The SDK's simd Swift module (matrix and quaternion operators and initialisers) is not part of Darling's simd overlay,
// so the few operations used here are declared on the C types.
extension simd_float4x4 {
    init(_ c0: simd_float4, _ c1: simd_float4, _ c2: simd_float4, _ c3: simd_float4) { self.init(columns: (c0, c1, c2, c3)) }
    init(_ c: [simd_float4]) { self.init(columns: (c[0], c[1], c[2], c[3])) }
    init(diagonal d: simd_float4) { self.init(columns: (simd_float4(d.x, 0, 0, 0), simd_float4(0, d.y, 0, 0), simd_float4(0, 0, d.z, 0), simd_float4(0, 0, 0, d.w))) }
    static func * (a: simd_float4x4, b: simd_float4x4) -> simd_float4x4 { simd_mul(a, b) }
    static func * (a: simd_float4x4, v: simd_float4) -> simd_float4 { simd_mul(a, v) }
    static func - (a: simd_float4x4, b: simd_float4x4) -> simd_float4x4 { simd_sub(a, b) }
    static func == (a: simd_float4x4, b: simd_float4x4) -> Bool { all(a.columns.0 .== b.columns.0) && all(a.columns.1 .== b.columns.1) && all(a.columns.2 .== b.columns.2) && all(a.columns.3 .== b.columns.3) }
}
