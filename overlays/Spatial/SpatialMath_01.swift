import Darwin
import simd

// Geometry of the Spatial value types, written for the Double flavour; the Float flavour is derived from it
// textually (gen.py). Conventions: right-handed coordinates, quaternions act as q v q^-1, a concatenation applies
// the receiver first and the argument second.

// MARK: Angle
@inline(__always) func spAngle_sin(_ a: Angle2D) -> Double { sin(a.radians) }
@inline(__always) func spAngle_cos(_ a: Angle2D) -> Double { cos(a.radians) }
@inline(__always) func spAngle_tan(_ a: Angle2D) -> Double { tan(a.radians) }
@inline(__always) func spAngle_sinh(_ a: Angle2D) -> Double { sinh(a.radians) }
@inline(__always) func spAngle_cosh(_ a: Angle2D) -> Double { cosh(a.radians) }
@inline(__always) func spAngle_tanh(_ a: Angle2D) -> Double { tanh(a.radians) }
@inline(__always) func spAngle_asin(_ x: Double) -> Angle2D { Angle2D(radians: asin(x)) }
@inline(__always) func spAngle_acos(_ x: Double) -> Angle2D { Angle2D(radians: acos(x)) }
@inline(__always) func spAngle_atan(_ x: Double) -> Angle2D { Angle2D(radians: atan(x)) }
@inline(__always) func spAngle_asinh(_ x: Double) -> Angle2D { Angle2D(radians: asinh(x)) }
@inline(__always) func spAngle_acosh(_ x: Double) -> Angle2D { Angle2D(radians: acosh(x)) }
@inline(__always) func spAngle_atanh(_ x: Double) -> Angle2D { Angle2D(radians: atanh(x)) }
@inline(__always) func spAngle_atan2(_ y: Double, _ x: Double) -> Angle2D { Angle2D(radians: atan2(y, x)) }
@inline(__always) func spAngle_negate(_ a: Angle2D) -> Angle2D { Angle2D(radians: -a.radians) }
/// The angle wrapped into (-pi, pi].
func spAngle_normalize(_ a: Angle2D) -> Angle2D {
    let twoPi = 2 * Double.pi
    var r = a.radians.truncatingRemainder(dividingBy: twoPi)
    if r > Double.pi { r -= twoPi } else if r <= -Double.pi { r += twoPi }
    return Angle2D(radians: r)
}

// MARK: Vector, point, size, rotation axis constructors
@inline(__always) func spVector3D_makeWithVector(_ v: simd_double3) -> Vector3D { var r = Vector3D(); r.vector = v; return r }
@inline(__always) func spVector3D_make(_ x: Double, _ y: Double, _ z: Double) -> Vector3D { spVector3D_makeWithVector(simd_double3(x, y, z)) }
@inline(__always) func spVector3D_makeWithSize(_ s: Size3D) -> Vector3D { spVector3D_makeWithVector(s.vector) }
@inline(__always) func spVector3D_makeWithPoint(_ p: Point3D) -> Vector3D { spVector3D_makeWithVector(p.vector) }
@inline(__always) func spVector3D_makeWithRotationAxis(_ a: RotationAxis3D) -> Vector3D { spVector3D_makeWithVector(a.vector) }

@inline(__always) func spPoint3D_makeWithVector(_ v: simd_double3) -> Point3D { var r = Point3D(); r.vector = v; return r }
@inline(__always) func spPoint3D_make(_ x: Double, _ y: Double, _ z: Double) -> Point3D { spPoint3D_makeWithVector(simd_double3(x, y, z)) }
@inline(__always) func spPoint3D_makeWithSize(_ s: Size3D) -> Point3D { spPoint3D_makeWithVector(s.vector) }

@inline(__always) func spSize3D_makeWithVector(_ v: simd_double3) -> Size3D { var r = Size3D(); r.vector = v; return r }
@inline(__always) func spSize3D_makeWithVector(_ v: Vector3D) -> Size3D { spSize3D_makeWithVector(v.vector) }
@inline(__always) func spSize3D_make(_ w: Double, _ h: Double, _ d: Double) -> Size3D { spSize3D_makeWithVector(simd_double3(w, h, d)) }
@inline(__always) func spSize3D_makeWithPoint(_ p: Point3D) -> Size3D { spSize3D_makeWithVector(p.vector) }

@inline(__always) func spRotationAxis3D_makeWithVector(_ v: simd_double3) -> RotationAxis3D { var r = RotationAxis3D(); r.vector = v; return r }
@inline(__always) func spRotationAxis3D_make(_ x: Double, _ y: Double, _ z: Double) -> RotationAxis3D { spRotationAxis3D_makeWithVector(simd_double3(x, y, z)) }

// MARK: Vector algebra
@inline(__always) func spVector3D_dotProduct(_ a: Vector3D, _ b: Vector3D) -> Double { simd_dot(a.vector, b.vector) }
@inline(__always) func spVector3D_crossProduct(_ a: Vector3D, _ b: Vector3D) -> Vector3D { spVector3D_makeWithVector(simd_cross(a.vector, b.vector)) }
@inline(__always) func spVector3D_length(_ a: Vector3D) -> Double { simd_length(a.vector) }
@inline(__always) func spVector3D_lengthSquared(_ a: Vector3D) -> Double { simd_length_squared(a.vector) }
@inline(__always) func spVector3D_normalize(_ a: Vector3D) -> Vector3D { spVector3D_makeWithVector(a.vector / simd_length(a.vector)) }
@inline(__always) func spVector3D_project(_ a: Vector3D, _ b: Vector3D) -> Vector3D {
    spVector3D_makeWithVector(b.vector * (simd_dot(a.vector, b.vector) / simd_dot(b.vector, b.vector)))
}
@inline(__always) func spVector3D_reflect(_ a: Vector3D, _ n: Vector3D) -> Vector3D {
    spVector3D_makeWithVector(a.vector - 2 * simd_dot(a.vector, n.vector) * n.vector)
}
@inline(__always) func spVector3D_scaleBy(_ a: Vector3D, _ x: Double, _ y: Double, _ z: Double) -> Vector3D {
    spVector3D_makeWithVector(a.vector * simd_double3(x, y, z))
}
@inline(__always) func spVector3D_scaleBySize(_ a: Vector3D, _ s: Size3D) -> Vector3D { spVector3D_makeWithVector(a.vector * s.vector) }
@inline(__always) func spVector3D_scaleUniform(_ a: Vector3D, _ s: Double) -> Vector3D { spVector3D_makeWithVector(a.vector * s) }
@inline(__always) func spVector3D_rotateByQuaternion(_ a: Vector3D, _ q: simd_quatd) -> Vector3D { spVector3D_makeWithVector(simd_act(q, a.vector)) }
@inline(__always) func spVector3D_rotate(_ a: Vector3D, _ r: Rotation3D) -> Vector3D { spVector3D_rotateByQuaternion(a, r.quaternion) }
/// The shortest-arc rotation taking the direction of `a` onto the direction of `b`.
func spVector3D_rotationToVector(_ a: Vector3D, _ b: Vector3D) -> Rotation3D {
    var r = Rotation3D()
    r.quaternion = simd_quaternion(simd_normalize(a.vector), simd_normalize(b.vector))
    return r
}

// The named axis drives the other two coordinates (X124): along x, y gains f1 * x and z gains f2 * x.
@inline(__always) func spVector3D_shearComponents(_ v: simd_double3, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> simd_double3 {
    var r = v
    switch axis.rawValue {
    case 1: r.y = v.y + f1 * v.x; r.z = v.z + f2 * v.x
    case 2: r.x = v.x + f1 * v.y; r.z = v.z + f2 * v.y
    default: r.x = v.x + f1 * v.z; r.y = v.y + f2 * v.z
    }
    return r
}
@inline(__always) func spVector3D_shear(_ a: Vector3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Vector3D {
    spVector3D_makeWithVector(spVector3D_shearComponents(a.vector, axis, f1, f2))
}

// MARK: Size
@inline(__always) func spSize3D_isValid(_ s: Size3D) -> Bool { s.vector.x.isFinite && s.vector.y.isFinite && s.vector.z.isFinite }
@inline(__always) func spSize3D_scaleBy(_ a: Size3D, _ x: Double, _ y: Double, _ z: Double) -> Size3D {
    spSize3D_makeWithVector(a.vector * simd_double3(x, y, z))
}
@inline(__always) func spSize3D_shear(_ a: Size3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Size3D {
    spSize3D_makeWithVector(spVector3D_shearComponents(a.vector, axis, f1, f2))
}
/// The component-wise minimum: the extent two boxes anchored at the same corner share.
@inline(__always) func spSize3D_intersection(_ a: Size3D, _ b: Size3D) -> Size3D { spSize3D_makeWithVector(simd_min(a.vector, b.vector)) }
func spSize3D_containsAnyPoint(_ s: Size3D, _ points: UnsafePointer<Point3D>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= .zero) && all(p .<= s.vector) { return true }
    }
    return false
}

// MARK: Rotation, quaternion
@inline(__always) func spRotation3D_makeWithQuaternion(_ q: simd_quatd) -> Rotation3D { var r = Rotation3D(); r.quaternion = q; return r }
@inline(__always) func spRotation3D_isValid(_ r: Rotation3D) -> Bool {
    let v = r.quaternion.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && v.w.isFinite && simd_length_squared(v) > 0
}
@inline(__always) func spRotation3D_equalToRotation(_ a: Rotation3D, _ b: Rotation3D) -> Bool { all(a.quaternion.vector .== b.quaternion.vector) }
/// Two rotations are close when their quaternions are, up to sign (q and -q are the same rotation).
func spRotation3D_almostEqualToRotation(_ a: Rotation3D, _ b: Rotation3D, _ tolerance: Double) -> Bool {
    let d = min(simd_length(a.quaternion.vector - b.quaternion.vector), simd_length(a.quaternion.vector + b.quaternion.vector))
    return d <= tolerance
}

// MARK: Rect
@inline(__always) func spRect3D_makeAtOriginWithVector(_ o: simd_double3, _ s: simd_double3) -> Rect3D {
    var r = Rect3D(); r.origin = spPoint3D_makeWithVector(o); r.size = spSize3D_makeWithVector(s); return r
}
@inline(__always) func spRect3D_makeAtCenterWithVector(_ c: simd_double3, _ s: simd_double3) -> Rect3D {
    spRect3D_makeAtOriginWithVector(c - s * 0.5, s)
}
/// A rect with a non-finite origin stands for "no rect" (the null rect).
func spRect3D_null() -> Rect3D {
    spRect3D_makeAtOriginWithVector(simd_double3(repeating: .infinity), .zero)
}
@inline(__always) func spRect3D_isNull(_ r: Rect3D) -> Bool { !(r.origin.vector.x.isFinite && r.origin.vector.y.isFinite && r.origin.vector.z.isFinite) }
func spRect3D_containsAnyPoint(_ r: Rect3D, _ points: UnsafePointer<Point3D>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    let lo = r.origin.vector, hi = r.origin.vector + r.size.vector
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= lo) && all(p .<= hi) { return true }
    }
    return false
}
func spRect3D_intersection(_ a: Rect3D, _ b: Rect3D) -> Rect3D {
    let lo = simd_max(a.origin.vector, b.origin.vector)
    let hi = simd_min(a.origin.vector + a.size.vector, b.origin.vector + b.size.vector)
    if any(hi .< lo) { return spRect3D_null() }
    return spRect3D_makeAtOriginWithVector(lo, hi - lo)
}
/// The box through the images of the eight corners of `r` under `f`.
func spRect3D_bounds(_ r: Rect3D, _ f: (simd_double3) -> simd_double3) -> Rect3D {
    var lo = simd_double3(repeating: .infinity), hi = simd_double3(repeating: -.infinity)
    let o = r.origin.vector, s = r.size.vector
    for i in 0..<8 {
        let c = o + simd_double3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)
        let p = f(c)
        lo = simd_min(lo, p); hi = simd_max(hi, p)
    }
    return spRect3D_makeAtOriginWithVector(lo, hi - lo)
}
@inline(__always) func spRect3D_scaleBy(_ r: Rect3D, _ x: Double, _ y: Double, _ z: Double) -> Rect3D {
    let k = simd_double3(x, y, z)
    return spRect3D_bounds(r) { $0 * k }
}
func spRect3D_shear(_ r: Rect3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Rect3D {
    spRect3D_bounds(r) { spVector3D_shearComponents($0, axis, f1, f2) }
}
func spRect3D_unapplyAffineTransform(_ r: Rect3D, _ t: AffineTransform3D) -> Rect3D {
    let inv = spAffineTransform3D_inverted(t)
    if !spAffineTransform3D_isValid(inv) { return spRect3D_null() }
    return spRect3D_bounds(r) { spAffineTransform3D_applyToPoint(inv, $0) }
}
func spRect3D_unapplyProjectiveTransform(_ r: Rect3D, _ t: ProjectiveTransform3D) -> Rect3D {
    let inv = spProjectiveTransform3D_inverted(t)
    if !spProjectiveTransform3D_isValid(inv) { return spRect3D_null() }
    return spRect3D_bounds(r) { spProjectiveTransform3D_applyToPoint(inv, $0, 1) }
}

// MARK: Matrices
// An affine transform stores the first three rows of a 4x4 matrix as four columns of three: the linear part in
// columns 0..2 and the translation in column 3.
@inline(__always) func spAffineTransform3D_matrix4x4(_ m: simd_double4x3) -> simd_double4x4 {
    simd_double4x4(simd_double4(m.columns.0, 0), simd_double4(m.columns.1, 0), simd_double4(m.columns.2, 0), simd_double4(m.columns.3, 1))
}
@inline(__always) func spAffineTransform3D_applyToPoint(_ t: AffineTransform3D, _ p: simd_double3) -> simd_double3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3
}
@inline(__always) func spAffineTransform3D_applyToDirection(_ t: AffineTransform3D, _ p: simd_double3) -> simd_double3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3 * 0
}
/// Applies a projective transform to (p, w); w = 1 is a point (with the perspective divide), w = 0 a direction.
@inline(__always) func spProjectiveTransform3D_applyToPoint(_ t: ProjectiveTransform3D, _ p: simd_double3, _ w: Double) -> simd_double3 {
    let h = t.matrix * simd_double4(p, w)
    return w == 0 ? simd_double3(h.x, h.y, h.z) : simd_double3(h.x, h.y, h.z) / h.w
}
@inline(__always) func spAffineTransform3D_makeWithMatrix(_ m: simd_double4x4) -> AffineTransform3D {
    var t = AffineTransform3D()
    t.matrix = simd_double4x3(simd_double3(m.columns.0.x, m.columns.0.y, m.columns.0.z), simd_double3(m.columns.1.x, m.columns.1.y, m.columns.1.z),
                              simd_double3(m.columns.2.x, m.columns.2.y, m.columns.2.z), simd_double3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
    return t
}
@inline(__always) func spProjectiveTransform3D_makeWithMatrix(_ m: simd_double4x4) -> ProjectiveTransform3D { var t = ProjectiveTransform3D(); t.matrix = m; return t }
@inline(__always) func spProjectiveTransform3D_invalidMatrix() -> simd_double4x4 { simd_double4x4(simd_double4(repeating: .infinity), simd_double4(repeating: .infinity), simd_double4(repeating: .infinity), simd_double4(repeating: .infinity)) }
@inline(__always) func spProjectiveTransform3D_matrixIsFinite(_ m: simd_double4x4) -> Bool {
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) { return false }
    return true
}
/// The matrix of scale (applied first), rotation, translation.
func spProjectiveTransform3D_compose(_ scale: simd_double3, _ q: simd_quatd, _ t: simd_double3) -> simd_double4x4 {
    let r = simd_matrix3x3(q)
    return simd_double4x4(simd_double4(r.columns.0 * scale.x, 0), simd_double4(r.columns.1 * scale.y, 0), simd_double4(r.columns.2 * scale.z, 0), simd_double4(t, 1))
}
/// The per-column scale of the linear part and its rotation, nil when the part is degenerate or sheared.
func spProjectiveTransform3D_decompose(_ m: simd_double4x4) -> (scale: simd_double3, rotation: simd_quatd, translation: simd_double3)? {
    guard spProjectiveTransform3D_matrixIsFinite(m) else { return nil }
    let c0 = simd_double3(m.columns.0.x, m.columns.0.y, m.columns.0.z)
    let c1 = simd_double3(m.columns.1.x, m.columns.1.y, m.columns.1.z)
    let c2 = simd_double3(m.columns.2.x, m.columns.2.y, m.columns.2.z)
    var s = simd_double3(simd_length(c0), simd_length(c1), simd_length(c2))
    guard s.x > 0, s.y > 0, s.z > 0 else { return nil }
    var r = simd_double3x3(c0 / s.x, c1 / s.y, c2 / s.z)
    if simd_determinant(r) < 0 { s.x = -s.x; r.columns.0 = -r.columns.0 }
    let tol: Double = 1e-6
    let g = r.transpose * r
    guard abs(g.columns.0.y) < tol, abs(g.columns.0.z) < tol, abs(g.columns.1.z) < tol else { return nil }
    return (s, simd_quaternion(r), simd_double3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
}

// MARK: Affine transform
@inline(__always) func spAffineTransform3D_make(_ scale: Size3D, _ rotation: Rotation3D, _ translation: Vector3D) -> AffineTransform3D {
    spAffineTransform3D_makeWithMatrix(spProjectiveTransform3D_compose(scale.vector, rotation.quaternion, translation.vector))
}
func spAffineTransform3D_makeWith4x4Matrix(_ m: simd_double4x4) -> AffineTransform3D {
    // Only matrices whose last row is (0, 0, 0, 1) are affine; anything else is invalid.
    if spProjectiveTransform3D_matrixIsFinite(m), m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 { return spAffineTransform3D_makeWithMatrix(m) }
    return spAffineTransform3D_makeWithMatrix(spProjectiveTransform3D_invalidMatrix())
}
@inline(__always) func spAffineTransform3D_makeWithProjective(_ t: ProjectiveTransform3D) -> AffineTransform3D { spAffineTransform3D_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spAffineTransform3D_makeWithPose(_ p: Pose3D) -> AffineTransform3D { spAffineTransform3D_makeWithMatrix(spPose3D_get4x4Matrix(p)) }
@inline(__always) func spAffineTransform3D_makeWithScaledPose(_ p: ScaledPose3D) -> AffineTransform3D { spAffineTransform3D_makeWithMatrix(spScaledPose3D_get4x4Matrix(p)) }
func spAffineTransform3D_isValid(_ t: AffineTransform3D) -> Bool {
    let m = t.matrix
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite) { return false }
    return true
}
func spAffineTransform3D_inverted(_ t: AffineTransform3D) -> AffineTransform3D {
    let m = spAffineTransform3D_matrix4x4(t.matrix)
    if abs(simd_determinant(m)) > 0 { return spAffineTransform3D_makeWithMatrix(simd_inverse(m)) }
    return spAffineTransform3D_makeWithMatrix(spProjectiveTransform3D_invalidMatrix())
}
@inline(__always) func spAffineTransform3D_getTranslation(_ t: AffineTransform3D) -> Vector3D { spVector3D_makeWithVector(t.matrix.columns.3) }
@inline(__always) func spAffineTransform3D_setTranslation(_ t: inout AffineTransform3D, _ v: Vector3D) { t.matrix.columns.3 = v.vector }
func spAffineTransform3D_getRotation(_ t: AffineTransform3D) -> Rotation3D {
    if let d = spProjectiveTransform3D_decompose(spAffineTransform3D_matrix4x4(t.matrix)) { return spRotation3D_makeWithQuaternion(d.rotation) }
    return spRotation3D_makeWithQuaternion(simd_quatd(vector: simd_double4(repeating: .nan)))
}
@inline(__always) func spAffineTransform3D_scaleBy(_ t: AffineTransform3D, _ x: Double, _ y: Double, _ z: Double) -> AffineTransform3D {
    spAffineTransform3D_makeWithMatrix(spAffineTransform3D_matrix4x4(t.matrix) * simd_double4x4(diagonal: simd_double4(x, y, z, 1)))
}
func spAffineTransform3D_makeShear(_ axis: Axis3D, _ f1: Double, _ f2: Double) -> AffineTransform3D {
    let id = simd_double4x4(diagonal: simd_double4(1, 1, 1, 1))
    let c = [id.columns.0, id.columns.1, id.columns.2].enumerated().map { i, col -> simd_double4 in
        let v = spVector3D_shearComponents(simd_double3(col.x, col.y, col.z), axis, f1, f2)
        return simd_double4(v, 0)
    }
    return spAffineTransform3D_makeWithMatrix(simd_double4x4(c[0], c[1], c[2], simd_double4(0, 0, 0, 1)))
}
@inline(__always) func spAffineTransform3D_shear(_ t: AffineTransform3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> AffineTransform3D {
    spAffineTransform3D_concatenation(t, spAffineTransform3D_makeShear(axis, f1, f2))
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func spAffineTransform3D_concatenation(_ a: AffineTransform3D, _ b: AffineTransform3D) -> AffineTransform3D {
    spAffineTransform3D_makeWithMatrix(spAffineTransform3D_matrix4x4(a.matrix) * spAffineTransform3D_matrix4x4(b.matrix))
}
func spVector3D_axisMask(_ axes: Axis3D) -> simd_double3 {
    simd_double3((axes.rawValue & 1) != 0 ? 1 : 0, (axes.rawValue & 2) != 0 ? 1 : 0, (axes.rawValue & 4) != 0 ? 1 : 0)
}
/// Whether the scale of the linear part is equal over the given axes.
func spProjectiveTransform3D_uniformScale(_ m: simd_double4x4, _ axes: Axis3D) -> Bool {
    guard let d = spProjectiveTransform3D_decompose(m) else { return false }
    let mask = spVector3D_axisMask(axes)
    let picked = (0..<3).filter { mask[$0] != 0 }.map { abs(d.scale[$0]) }
    guard let first = picked.first else { return true }
    return picked.allSatisfy { abs($0 - first) <= Double.ulpOfOne.squareRoot() * 0.1 * max(1, first) }
}
@inline(__always) func spAffineTransform3D_isUniformOverDimensions(_ t: AffineTransform3D, _ axes: Axis3D) -> Bool { spProjectiveTransform3D_uniformScale(spAffineTransform3D_matrix4x4(t.matrix), axes) }
func spAffineTransform3D_flip(_ t: AffineTransform3D, _ axis: Axis3D) -> AffineTransform3D {
    spAffineTransform3D_makeWithMatrix(simd_double4x4(diagonal: simd_double4(simd_double3(1, 1, 1) - 2 * spVector3D_axisMask(axis), 1)) * spAffineTransform3D_matrix4x4(t.matrix))
}
func spAffineTransform3D_almostEqualToTransform(_ a: AffineTransform3D, _ b: AffineTransform3D, _ tolerance: Double) -> Bool {
    spProjectiveTransform3D_matricesClose(spAffineTransform3D_matrix4x4(a.matrix), spAffineTransform3D_matrix4x4(b.matrix), tolerance)
}
func spProjectiveTransform3D_matricesClose(_ a: simd_double4x4, _ b: simd_double4x4, _ tolerance: Double) -> Bool {
    let d = a - b
    for c in [d.columns.0, d.columns.1, d.columns.2, d.columns.3] where !(abs(c.x) <= tolerance && abs(c.y) <= tolerance && abs(c.z) <= tolerance && abs(c.w) <= tolerance) { return false }
    return true
}

// MARK: Projective transform
@inline(__always) func __SPProjectiveTransform3DMake(_ scale: Size3D, _ rotation: Rotation3D, _ translation: Vector3D) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(__SPProjectiveTransform3DCompose(scale.vector, rotation.quaternion, translation.vector))
}
