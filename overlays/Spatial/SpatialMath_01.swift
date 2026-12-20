import Darwin
import simd

// Geometry of the Spatial value types, written for the Double flavour; the Float flavour is derived from it
// textually (gen.py). Conventions: right-handed coordinates, quaternions act as q v q^-1, a concatenation applies
// the receiver first and the argument second.

// MARK: Angle
@inline(__always) func __SPAngleSin(_ a: Angle2D) -> Double { sin(a.radians) }
@inline(__always) func __SPAngleCos(_ a: Angle2D) -> Double { cos(a.radians) }
@inline(__always) func __SPAngleTan(_ a: Angle2D) -> Double { tan(a.radians) }
@inline(__always) func __SPAngleSinh(_ a: Angle2D) -> Double { sinh(a.radians) }
@inline(__always) func __SPAngleCosh(_ a: Angle2D) -> Double { cosh(a.radians) }
@inline(__always) func __SPAngleTanh(_ a: Angle2D) -> Double { tanh(a.radians) }
@inline(__always) func __SPAngleAsin(_ x: Double) -> Angle2D { Angle2D(radians: asin(x)) }
@inline(__always) func __SPAngleAcos(_ x: Double) -> Angle2D { Angle2D(radians: acos(x)) }
@inline(__always) func __SPAngleAtan(_ x: Double) -> Angle2D { Angle2D(radians: atan(x)) }
@inline(__always) func __SPAngleAsinh(_ x: Double) -> Angle2D { Angle2D(radians: asinh(x)) }
@inline(__always) func __SPAngleAcosh(_ x: Double) -> Angle2D { Angle2D(radians: acosh(x)) }
@inline(__always) func __SPAngleAtanh(_ x: Double) -> Angle2D { Angle2D(radians: atanh(x)) }
@inline(__always) func __SPAngleAtan2(_ y: Double, _ x: Double) -> Angle2D { Angle2D(radians: atan2(y, x)) }
@inline(__always) func __SPAngleNegate(_ a: Angle2D) -> Angle2D { Angle2D(radians: -a.radians) }
/// The angle wrapped into (-pi, pi].
func __SPAngleNormalize(_ a: Angle2D) -> Angle2D {
    let twoPi = 2 * Double.pi
    var r = a.radians.truncatingRemainder(dividingBy: twoPi)
    if r > Double.pi { r -= twoPi } else if r <= -Double.pi { r += twoPi }
    return Angle2D(radians: r)
}

// MARK: Vector, point, size, rotation axis constructors
@inline(__always) func __SPVector3DMakeWithVector(_ v: simd_double3) -> Vector3D { var r = Vector3D(); r.vector = v; return r }
@inline(__always) func __SPVector3DMake(_ x: Double, _ y: Double, _ z: Double) -> Vector3D { __SPVector3DMakeWithVector(simd_double3(x, y, z)) }
@inline(__always) func __SPVector3DMakeWithSize(_ s: Size3D) -> Vector3D { __SPVector3DMakeWithVector(s.vector) }
@inline(__always) func __SPVector3DMakeWithPoint(_ p: Point3D) -> Vector3D { __SPVector3DMakeWithVector(p.vector) }
@inline(__always) func __SPVector3DMakeWithRotationAxis(_ a: RotationAxis3D) -> Vector3D { __SPVector3DMakeWithVector(a.vector) }

@inline(__always) func __SPPoint3DMakeWithVector(_ v: simd_double3) -> Point3D { var r = Point3D(); r.vector = v; return r }
@inline(__always) func __SPPoint3DMake(_ x: Double, _ y: Double, _ z: Double) -> Point3D { __SPPoint3DMakeWithVector(simd_double3(x, y, z)) }
@inline(__always) func __SPPoint3DMakeWithSize(_ s: Size3D) -> Point3D { __SPPoint3DMakeWithVector(s.vector) }

@inline(__always) func __SPSize3DMakeWithVector(_ v: simd_double3) -> Size3D { var r = Size3D(); r.vector = v; return r }
@inline(__always) func __SPSize3DMakeWithVector(_ v: Vector3D) -> Size3D { __SPSize3DMakeWithVector(v.vector) }
@inline(__always) func __SPSize3DMake(_ w: Double, _ h: Double, _ d: Double) -> Size3D { __SPSize3DMakeWithVector(simd_double3(w, h, d)) }
@inline(__always) func __SPSize3DMakeWithPoint(_ p: Point3D) -> Size3D { __SPSize3DMakeWithVector(p.vector) }

@inline(__always) func __SPRotationAxis3DMakeWithVector(_ v: simd_double3) -> RotationAxis3D { var r = RotationAxis3D(); r.vector = v; return r }
@inline(__always) func __SPRotationAxis3DMake(_ x: Double, _ y: Double, _ z: Double) -> RotationAxis3D { __SPRotationAxis3DMakeWithVector(simd_double3(x, y, z)) }

// MARK: Vector algebra
@inline(__always) func __SPVector3DDotProduct(_ a: Vector3D, _ b: Vector3D) -> Double { simd_dot(a.vector, b.vector) }
@inline(__always) func __SPVector3DCrossProduct(_ a: Vector3D, _ b: Vector3D) -> Vector3D { __SPVector3DMakeWithVector(simd_cross(a.vector, b.vector)) }
@inline(__always) func __SPVector3DLength(_ a: Vector3D) -> Double { simd_length(a.vector) }
@inline(__always) func __SPVector3DLengthSquared(_ a: Vector3D) -> Double { simd_length_squared(a.vector) }
@inline(__always) func __SPVector3DNormalize(_ a: Vector3D) -> Vector3D { __SPVector3DMakeWithVector(a.vector / simd_length(a.vector)) }
@inline(__always) func __SPVector3DProject(_ a: Vector3D, _ b: Vector3D) -> Vector3D {
    __SPVector3DMakeWithVector(b.vector * (simd_dot(a.vector, b.vector) / simd_dot(b.vector, b.vector)))
}
@inline(__always) func __SPVector3DReflect(_ a: Vector3D, _ n: Vector3D) -> Vector3D {
    __SPVector3DMakeWithVector(a.vector - 2 * simd_dot(a.vector, n.vector) * n.vector)
}
@inline(__always) func __SPVector3DScaleBy(_ a: Vector3D, _ x: Double, _ y: Double, _ z: Double) -> Vector3D {
    __SPVector3DMakeWithVector(a.vector * simd_double3(x, y, z))
}
@inline(__always) func __SPVector3DScaleBySize(_ a: Vector3D, _ s: Size3D) -> Vector3D { __SPVector3DMakeWithVector(a.vector * s.vector) }
@inline(__always) func __SPVector3DScaleUniform(_ a: Vector3D, _ s: Double) -> Vector3D { __SPVector3DMakeWithVector(a.vector * s) }
@inline(__always) func __SPVector3DRotateByQuaternion(_ a: Vector3D, _ q: simd_quatd) -> Vector3D { __SPVector3DMakeWithVector(simd_act(q, a.vector)) }
@inline(__always) func __SPVector3DRotate(_ a: Vector3D, _ r: Rotation3D) -> Vector3D { __SPVector3DRotateByQuaternion(a, r.quaternion) }
/// The shortest-arc rotation taking the direction of `a` onto the direction of `b`.
func __SPVector3DRotationToVector(_ a: Vector3D, _ b: Vector3D) -> Rotation3D {
    var r = Rotation3D()
    r.quaternion = simd_quaternion(simd_normalize(a.vector), simd_normalize(b.vector))
    return r
}

// The shear of the point (x, y, z) along `axis`: the sheared coordinate gains the two factors times the other two.
@inline(__always) func __SPVector3DShearComponents(_ v: simd_double3, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> simd_double3 {
    var r = v
    switch axis.rawValue {
    case 1: r.x = v.x + f1 * v.y + f2 * v.z
    case 2: r.y = v.y + f1 * v.x + f2 * v.z
    default: r.z = v.z + f1 * v.x + f2 * v.y
    }
    return r
}
@inline(__always) func __SPVector3DShear(_ a: Vector3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Vector3D {
    __SPVector3DMakeWithVector(__SPVector3DShearComponents(a.vector, axis, f1, f2))
}

// MARK: Size
@inline(__always) func __SPSize3DIsValid(_ s: Size3D) -> Bool { s.vector.x.isFinite && s.vector.y.isFinite && s.vector.z.isFinite }
@inline(__always) func __SPSize3DScaleBy(_ a: Size3D, _ x: Double, _ y: Double, _ z: Double) -> Size3D {
    __SPSize3DMakeWithVector(a.vector * simd_double3(x, y, z))
}
@inline(__always) func __SPSize3DShear(_ a: Size3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Size3D {
    __SPSize3DMakeWithVector(__SPVector3DShearComponents(a.vector, axis, f1, f2))
}
/// The component-wise minimum: the extent two boxes anchored at the same corner share.
@inline(__always) func __SPSize3DIntersection(_ a: Size3D, _ b: Size3D) -> Size3D { __SPSize3DMakeWithVector(simd_min(a.vector, b.vector)) }
func __SPSize3DContainsAnyPoint(_ s: Size3D, _ points: UnsafePointer<Point3D>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= .zero) && all(p .<= s.vector) { return true }
    }
    return false
}

// MARK: Rotation, quaternion
@inline(__always) func __SPRotation3DMakeWithQuaternion(_ q: simd_quatd) -> Rotation3D { var r = Rotation3D(); r.quaternion = q; return r }
@inline(__always) func __SPRotation3DIsValid(_ r: Rotation3D) -> Bool {
    let v = r.quaternion.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && v.w.isFinite && simd_length_squared(v) > 0
}
@inline(__always) func __SPRotation3DEqualToRotation(_ a: Rotation3D, _ b: Rotation3D) -> Bool { all(a.quaternion.vector .== b.quaternion.vector) }
/// Two rotations are close when their quaternions are, up to sign (q and -q are the same rotation).
func __SPRotation3DAlmostEqualToRotation(_ a: Rotation3D, _ b: Rotation3D, _ tolerance: Double) -> Bool {
    let d = min(simd_length(a.quaternion.vector - b.quaternion.vector), simd_length(a.quaternion.vector + b.quaternion.vector))
    return d <= tolerance
}

// MARK: Rect
@inline(__always) func __SPRect3DMakeAtOriginWithVector(_ o: simd_double3, _ s: simd_double3) -> Rect3D {
    var r = Rect3D(); r.origin = __SPPoint3DMakeWithVector(o); r.size = __SPSize3DMakeWithVector(s); return r
}
@inline(__always) func __SPRect3DMakeAtCenterWithVector(_ c: simd_double3, _ s: simd_double3) -> Rect3D {
    __SPRect3DMakeAtOriginWithVector(c - s * 0.5, s)
}
/// A rect with a non-finite origin stands for "no rect" (the null rect).
func __SPRect3DNull() -> Rect3D {
    __SPRect3DMakeAtOriginWithVector(simd_double3(repeating: .infinity), .zero)
}
@inline(__always) func __SPRect3DIsNull(_ r: Rect3D) -> Bool { !(r.origin.vector.x.isFinite && r.origin.vector.y.isFinite && r.origin.vector.z.isFinite) }
func __SPRect3DContainsAnyPoint(_ r: Rect3D, _ points: UnsafePointer<Point3D>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    let lo = r.origin.vector, hi = r.origin.vector + r.size.vector
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= lo) && all(p .<= hi) { return true }
    }
    return false
}
func __SPRect3DIntersection(_ a: Rect3D, _ b: Rect3D) -> Rect3D {
    let lo = simd_max(a.origin.vector, b.origin.vector)
    let hi = simd_min(a.origin.vector + a.size.vector, b.origin.vector + b.size.vector)
    if any(hi .< lo) { return __SPRect3DNull() }
    return __SPRect3DMakeAtOriginWithVector(lo, hi - lo)
}
/// The box through the images of the eight corners of `r` under `f`.
func __SPRect3DBounds(_ r: Rect3D, _ f: (simd_double3) -> simd_double3) -> Rect3D {
    var lo = simd_double3(repeating: .infinity), hi = simd_double3(repeating: -.infinity)
    let o = r.origin.vector, s = r.size.vector
    for i in 0..<8 {
        let c = o + simd_double3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)
        let p = f(c)
        lo = simd_min(lo, p); hi = simd_max(hi, p)
    }
    return __SPRect3DMakeAtOriginWithVector(lo, hi - lo)
}
@inline(__always) func __SPRect3DScaleBy(_ r: Rect3D, _ x: Double, _ y: Double, _ z: Double) -> Rect3D {
    let k = simd_double3(x, y, z)
    return __SPRect3DBounds(r) { $0 * k }
}
func __SPRect3DShear(_ r: Rect3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> Rect3D {
    __SPRect3DBounds(r) { __SPVector3DShearComponents($0, axis, f1, f2) }
}
func __SPRect3DUnapplyAffineTransform(_ r: Rect3D, _ t: AffineTransform3D) -> Rect3D {
    let inv = __SPAffineTransform3DInverted(t)
    if !__SPAffineTransform3DIsValid(inv) { return __SPRect3DNull() }
    return __SPRect3DBounds(r) { __SPAffineTransform3DApplyToPoint(inv, $0) }
}
func __SPRect3DUnapplyProjectiveTransform(_ r: Rect3D, _ t: ProjectiveTransform3D) -> Rect3D {
    let inv = __SPProjectiveTransform3DInverted(t)
    if !__SPProjectiveTransform3DIsValid(inv) { return __SPRect3DNull() }
    return __SPRect3DBounds(r) { __SPProjectiveTransform3DApplyToPoint(inv, $0, 1) }
}

// MARK: Matrices
// An affine transform stores the first three rows of a 4x4 matrix as four columns of three: the linear part in
// columns 0..2 and the translation in column 3.
@inline(__always) func __SPAffineTransform3DMatrix4x4(_ m: simd_double4x3) -> simd_double4x4 {
    simd_double4x4(simd_double4(m.columns.0, 0), simd_double4(m.columns.1, 0), simd_double4(m.columns.2, 0), simd_double4(m.columns.3, 1))
}
@inline(__always) func __SPAffineTransform3DApplyToPoint(_ t: AffineTransform3D, _ p: simd_double3) -> simd_double3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3
}
@inline(__always) func __SPAffineTransform3DApplyToDirection(_ t: AffineTransform3D, _ p: simd_double3) -> simd_double3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z
}
/// Applies a projective transform to (p, w); w = 1 is a point (with the perspective divide), w = 0 a direction.
@inline(__always) func __SPProjectiveTransform3DApplyToPoint(_ t: ProjectiveTransform3D, _ p: simd_double3, _ w: Double) -> simd_double3 {
    let h = t.matrix * simd_double4(p, w)
    return w == 0 ? simd_double3(h.x, h.y, h.z) : simd_double3(h.x, h.y, h.z) / h.w
}
@inline(__always) func __SPAffineTransform3DMakeWithMatrix(_ m: simd_double4x4) -> AffineTransform3D {
    var t = AffineTransform3D()
    t.matrix = simd_double4x3(simd_double3(m.columns.0.x, m.columns.0.y, m.columns.0.z), simd_double3(m.columns.1.x, m.columns.1.y, m.columns.1.z),
                              simd_double3(m.columns.2.x, m.columns.2.y, m.columns.2.z), simd_double3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
    return t
}
@inline(__always) func __SPProjectiveTransform3DMakeWithMatrix(_ m: simd_double4x4) -> ProjectiveTransform3D { var t = ProjectiveTransform3D(); t.matrix = m; return t }
@inline(__always) func __SPProjectiveTransform3DInvalidMatrix() -> simd_double4x4 { simd_double4x4(simd_double4(repeating: .nan), simd_double4(repeating: .nan), simd_double4(repeating: .nan), simd_double4(repeating: .nan)) }
@inline(__always) func __SPProjectiveTransform3DMatrixIsFinite(_ m: simd_double4x4) -> Bool {
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) { return false }
    return true
}
/// The matrix of scale (applied first), rotation, translation.
func __SPProjectiveTransform3DCompose(_ scale: simd_double3, _ q: simd_quatd, _ t: simd_double3) -> simd_double4x4 {
    let r = simd_matrix3x3(q)
    return simd_double4x4(simd_double4(r.columns.0 * scale.x, 0), simd_double4(r.columns.1 * scale.y, 0), simd_double4(r.columns.2 * scale.z, 0), simd_double4(t, 1))
}
/// The per-column scale of the linear part and its rotation, nil when the part is degenerate or sheared.
func __SPProjectiveTransform3DDecompose(_ m: simd_double4x4) -> (scale: simd_double3, rotation: simd_quatd, translation: simd_double3)? {
    guard __SPProjectiveTransform3DMatrixIsFinite(m) else { return nil }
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
@inline(__always) func __SPAffineTransform3DMake(_ scale: Size3D, _ rotation: Rotation3D, _ translation: Vector3D) -> AffineTransform3D {
    __SPAffineTransform3DMakeWithMatrix(__SPProjectiveTransform3DCompose(scale.vector, rotation.quaternion, translation.vector))
}
func __SPAffineTransform3DMakeWith4x4Matrix(_ m: simd_double4x4) -> AffineTransform3D {
    // Only matrices whose last row is (0, 0, 0, 1) are affine; anything else is invalid.
    if __SPProjectiveTransform3DMatrixIsFinite(m), m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 { return __SPAffineTransform3DMakeWithMatrix(m) }
    return __SPAffineTransform3DMakeWithMatrix(__SPProjectiveTransform3DInvalidMatrix())
}
@inline(__always) func __SPAffineTransform3DMakeWithProjective(_ t: ProjectiveTransform3D) -> AffineTransform3D { __SPAffineTransform3DMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPAffineTransform3DMakeWithPose(_ p: Pose3D) -> AffineTransform3D { __SPAffineTransform3DMakeWithMatrix(__SPPose3DGet4x4Matrix(p)) }
@inline(__always) func __SPAffineTransform3DMakeWithScaledPose(_ p: ScaledPose3D) -> AffineTransform3D { __SPAffineTransform3DMakeWithMatrix(__SPScaledPose3DGet4x4Matrix(p)) }
func __SPAffineTransform3DIsValid(_ t: AffineTransform3D) -> Bool {
    let m = t.matrix
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite) { return false }
    return true
}
func __SPAffineTransform3DInverted(_ t: AffineTransform3D) -> AffineTransform3D {
    let m = __SPAffineTransform3DMatrix4x4(t.matrix)
    if abs(simd_determinant(m)) > 0 { return __SPAffineTransform3DMakeWithMatrix(simd_inverse(m)) }
    return __SPAffineTransform3DMakeWithMatrix(__SPProjectiveTransform3DInvalidMatrix())
}
@inline(__always) func __SPAffineTransform3DGetTranslation(_ t: AffineTransform3D) -> Vector3D { __SPVector3DMakeWithVector(t.matrix.columns.3) }
@inline(__always) func __SPAffineTransform3DSetTranslation(_ t: inout AffineTransform3D, _ v: Vector3D) { t.matrix.columns.3 = v.vector }
func __SPAffineTransform3DGetRotation(_ t: AffineTransform3D) -> Rotation3D {
    if let d = __SPProjectiveTransform3DDecompose(__SPAffineTransform3DMatrix4x4(t.matrix)) { return __SPRotation3DMakeWithQuaternion(d.rotation) }
    return __SPRotation3DMakeWithQuaternion(simd_quatd(vector: simd_double4(repeating: .nan)))
}
@inline(__always) func __SPAffineTransform3DScaleBy(_ t: AffineTransform3D, _ x: Double, _ y: Double, _ z: Double) -> AffineTransform3D {
    __SPAffineTransform3DMakeWithMatrix(__SPAffineTransform3DMatrix4x4(t.matrix) * simd_double4x4(diagonal: simd_double4(x, y, z, 1)))
}
func __SPAffineTransform3DMakeShear(_ axis: Axis3D, _ f1: Double, _ f2: Double) -> AffineTransform3D {
    let id = simd_double4x4(diagonal: simd_double4(1, 1, 1, 1))
    let c = [id.columns.0, id.columns.1, id.columns.2].enumerated().map { i, col -> simd_double4 in
        let v = __SPVector3DShearComponents(simd_double3(col.x, col.y, col.z), axis, f1, f2)
        return simd_double4(v, 0)
    }
    return __SPAffineTransform3DMakeWithMatrix(simd_double4x4(c[0], c[1], c[2], simd_double4(0, 0, 0, 1)))
}
@inline(__always) func __SPAffineTransform3DShear(_ t: AffineTransform3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> AffineTransform3D {
    __SPAffineTransform3DConcatenation(t, __SPAffineTransform3DMakeShear(axis, f1, f2))
}
/// `a` then `b`.
@inline(__always) func __SPAffineTransform3DConcatenation(_ a: AffineTransform3D, _ b: AffineTransform3D) -> AffineTransform3D {
    __SPAffineTransform3DMakeWithMatrix(__SPAffineTransform3DMatrix4x4(b.matrix) * __SPAffineTransform3DMatrix4x4(a.matrix))
}
func __SPVector3DAxisMask(_ axes: Axis3D) -> simd_double3 {
    simd_double3((axes.rawValue & 1) != 0 ? 1 : 0, (axes.rawValue & 2) != 0 ? 1 : 0, (axes.rawValue & 4) != 0 ? 1 : 0)
}
/// Whether the scale of the linear part is equal over the given axes.
func __SPProjectiveTransform3DUniformScale(_ m: simd_double4x4, _ axes: Axis3D) -> Bool {
    guard let d = __SPProjectiveTransform3DDecompose(m) else { return false }
    let mask = __SPVector3DAxisMask(axes)
    let picked = (0..<3).filter { mask[$0] != 0 }.map { abs(d.scale[$0]) }
    guard let first = picked.first else { return true }
    return picked.allSatisfy { abs($0 - first) <= 1e-9 * max(1, first) }
}
@inline(__always) func __SPAffineTransform3DIsUniformOverDimensions(_ t: AffineTransform3D, _ axes: Axis3D) -> Bool { __SPProjectiveTransform3DUniformScale(__SPAffineTransform3DMatrix4x4(t.matrix), axes) }
func __SPAffineTransform3DFlip(_ t: AffineTransform3D, _ axis: Axis3D) -> AffineTransform3D {
    __SPAffineTransform3DMakeWithMatrix(simd_double4x4(diagonal: simd_double4(simd_double3(1, 1, 1) - 2 * __SPVector3DAxisMask(axis), 1)) * __SPAffineTransform3DMatrix4x4(t.matrix))
}
func __SPAffineTransform3DAlmostEqualToTransform(_ a: AffineTransform3D, _ b: AffineTransform3D, _ tolerance: Double) -> Bool {
    __SPProjectiveTransform3DMatricesClose(__SPAffineTransform3DMatrix4x4(a.matrix), __SPAffineTransform3DMatrix4x4(b.matrix), tolerance)
}
func __SPProjectiveTransform3DMatricesClose(_ a: simd_double4x4, _ b: simd_double4x4, _ tolerance: Double) -> Bool {
    let d = a - b
    for c in [d.columns.0, d.columns.1, d.columns.2, d.columns.3] where !(abs(c.x) <= tolerance && abs(c.y) <= tolerance && abs(c.z) <= tolerance && abs(c.w) <= tolerance) { return false }
    return true
}

// MARK: Projective transform
@inline(__always) func __SPProjectiveTransform3DMake(_ scale: Size3D, _ rotation: Rotation3D, _ translation: Vector3D) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(__SPProjectiveTransform3DCompose(scale.vector, rotation.quaternion, translation.vector))
}
@inline(__always) func __SPProjectiveTransform3DMakeWithPose(_ p: Pose3D) -> ProjectiveTransform3D { __SPProjectiveTransform3DMakeWithMatrix(__SPPose3DGet4x4Matrix(p)) }
@inline(__always) func __SPProjectiveTransform3DMakeWithScaledPose(_ p: ScaledPose3D) -> ProjectiveTransform3D { __SPProjectiveTransform3DMakeWithMatrix(__SPScaledPose3DGet4x4Matrix(p)) }
@inline(__always) func __SPProjectiveTransform3DIsValid(_ t: ProjectiveTransform3D) -> Bool { __SPProjectiveTransform3DMatrixIsFinite(t.matrix) }
func __SPProjectiveTransform3DInverted(_ t: ProjectiveTransform3D) -> ProjectiveTransform3D {
    if __SPProjectiveTransform3DMatrixIsFinite(t.matrix), abs(simd_determinant(t.matrix)) > 0 { return __SPProjectiveTransform3DMakeWithMatrix(simd_inverse(t.matrix)) }
    return __SPProjectiveTransform3DMakeWithMatrix(__SPProjectiveTransform3DInvalidMatrix())
}
@inline(__always) func __SPProjectiveTransform3DGetTranslation(_ t: ProjectiveTransform3D) -> Vector3D {
    let c = t.matrix.columns.3
    return __SPVector3DMake(c.x, c.y, c.z)
}
@inline(__always) func __SPProjectiveTransform3DSetTranslation(_ t: inout ProjectiveTransform3D, _ v: Vector3D) {
    t.matrix.columns.3 = simd_double4(v.vector, t.matrix.columns.3.w)
}
func __SPProjectiveTransform3DGetRotation(_ t: ProjectiveTransform3D) -> Rotation3D {
    if let d = __SPProjectiveTransform3DDecompose(t.matrix) { return __SPRotation3DMakeWithQuaternion(d.rotation) }
    return __SPRotation3DMakeWithQuaternion(simd_quatd(vector: simd_double4(repeating: .nan)))
}
