import Darwin
import simd

// Geometry of the Spatial value types, written for the Float flavour; the Float flavour is derived from it
// textually (gen.py). Conventions: right-handed coordinates, quaternions act as q v q^-1, a concatenation applies
// the receiver first and the argument second.

// MARK: Angle
@inline(__always) func __SPAngleFloatSin(_ a: Angle2DFloat) -> Float { sin(a.radians) }
@inline(__always) func __SPAngleFloatCos(_ a: Angle2DFloat) -> Float { cos(a.radians) }
@inline(__always) func __SPAngleFloatTan(_ a: Angle2DFloat) -> Float { tan(a.radians) }
@inline(__always) func __SPAngleFloatSinh(_ a: Angle2DFloat) -> Float { sinh(a.radians) }
@inline(__always) func __SPAngleFloatCosh(_ a: Angle2DFloat) -> Float { cosh(a.radians) }
@inline(__always) func __SPAngleFloatTanh(_ a: Angle2DFloat) -> Float { tanh(a.radians) }
@inline(__always) func __SPAngleFloatAsin(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: asin(x)) }
@inline(__always) func __SPAngleFloatAcos(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: acos(x)) }
@inline(__always) func __SPAngleFloatAtan(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atan(x)) }
@inline(__always) func __SPAngleFloatAsinh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: asinh(x)) }
@inline(__always) func __SPAngleFloatAcosh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: acosh(x)) }
@inline(__always) func __SPAngleFloatAtanh(_ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atanh(x)) }
@inline(__always) func __SPAngleFloatAtan2(_ y: Float, _ x: Float) -> Angle2DFloat { Angle2DFloat(radians: atan2(y, x)) }
@inline(__always) func __SPAngleFloatNegate(_ a: Angle2DFloat) -> Angle2DFloat { Angle2DFloat(radians: -a.radians) }
/// The angle wrapped into (-pi, pi].
func __SPAngleFloatNormalize(_ a: Angle2DFloat) -> Angle2DFloat {
    let twoPi = 2 * Float.pi
    var r = a.radians.truncatingRemainder(dividingBy: twoPi)
    if r > Float.pi { r -= twoPi } else if r <= -Float.pi { r += twoPi }
    return Angle2DFloat(radians: r)
}

// MARK: Vector, point, size, rotation axis constructors
@inline(__always) func __SPVector3DFloatMakeWithVector(_ v: simd_float3) -> Vector3DFloat { var r = Vector3DFloat(); r.vector = v; return r }
@inline(__always) func __SPVector3DFloatMake(_ x: Float, _ y: Float, _ z: Float) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(simd_float3(x, y, z)) }
@inline(__always) func __SPVector3DFloatMakeWithSize(_ s: Size3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(s.vector) }
@inline(__always) func __SPVector3DFloatMakeWithPoint(_ p: Point3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(p.vector) }
@inline(__always) func __SPVector3DFloatMakeWithRotationAxis(_ a: RotationAxis3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(a.vector) }

@inline(__always) func __SPPoint3DFloatMakeWithVector(_ v: simd_float3) -> Point3DFloat { var r = Point3DFloat(); r.vector = v; return r }
@inline(__always) func __SPPoint3DFloatMake(_ x: Float, _ y: Float, _ z: Float) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(simd_float3(x, y, z)) }
@inline(__always) func __SPPoint3DFloatMakeWithSize(_ s: Size3DFloat) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(s.vector) }

@inline(__always) func __SPSize3DFloatMakeWithVector(_ v: simd_float3) -> Size3DFloat { var r = Size3DFloat(); r.vector = v; return r }
@inline(__always) func __SPSize3DFloatMakeWithVector(_ v: Vector3DFloat) -> Size3DFloat { __SPSize3DFloatMakeWithVector(v.vector) }
@inline(__always) func __SPSize3DFloatMake(_ w: Float, _ h: Float, _ d: Float) -> Size3DFloat { __SPSize3DFloatMakeWithVector(simd_float3(w, h, d)) }
@inline(__always) func __SPSize3DFloatMakeWithPoint(_ p: Point3DFloat) -> Size3DFloat { __SPSize3DFloatMakeWithVector(p.vector) }

@inline(__always) func __SPRotationAxis3DFloatMakeWithVector(_ v: simd_float3) -> RotationAxis3DFloat { var r = RotationAxis3DFloat(); r.vector = v; return r }
@inline(__always) func __SPRotationAxis3DFloatMake(_ x: Float, _ y: Float, _ z: Float) -> RotationAxis3DFloat { __SPRotationAxis3DFloatMakeWithVector(simd_float3(x, y, z)) }

// MARK: Vector algebra
@inline(__always) func __SPVector3DFloatDotProduct(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Float { simd_dot(a.vector, b.vector) }
@inline(__always) func __SPVector3DFloatCrossProduct(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(simd_cross(a.vector, b.vector)) }
@inline(__always) func __SPVector3DFloatLength(_ a: Vector3DFloat) -> Float { simd_length(a.vector) }
@inline(__always) func __SPVector3DFloatLengthSquared(_ a: Vector3DFloat) -> Float { simd_length_squared(a.vector) }
@inline(__always) func __SPVector3DFloatNormalize(_ a: Vector3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(a.vector / simd_length(a.vector)) }
@inline(__always) func __SPVector3DFloatProject(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Vector3DFloat {
    __SPVector3DFloatMakeWithVector(b.vector * (simd_dot(a.vector, b.vector) / simd_dot(b.vector, b.vector)))
}
@inline(__always) func __SPVector3DFloatReflect(_ a: Vector3DFloat, _ n: Vector3DFloat) -> Vector3DFloat {
    __SPVector3DFloatMakeWithVector(a.vector - 2 * simd_dot(a.vector, n.vector) * n.vector)
}
@inline(__always) func __SPVector3DFloatScaleBy(_ a: Vector3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Vector3DFloat {
    __SPVector3DFloatMakeWithVector(a.vector * simd_float3(x, y, z))
}
@inline(__always) func __SPVector3DFloatScaleBySize(_ a: Vector3DFloat, _ s: Size3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(a.vector * s.vector) }
@inline(__always) func __SPVector3DFloatScaleUniform(_ a: Vector3DFloat, _ s: Float) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(a.vector * s) }
@inline(__always) func __SPVector3DFloatRotateByQuaternion(_ a: Vector3DFloat, _ q: simd_quatf) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(simd_act(q, a.vector)) }
@inline(__always) func __SPVector3DFloatRotate(_ a: Vector3DFloat, _ r: Rotation3DFloat) -> Vector3DFloat { __SPVector3DFloatRotateByQuaternion(a, r.quaternion) }
/// The shortest-arc rotation taking the direction of `a` onto the direction of `b`.
func __SPVector3DFloatRotationToVector(_ a: Vector3DFloat, _ b: Vector3DFloat) -> Rotation3DFloat {
    var r = Rotation3DFloat()
    r.quaternion = simd_quaternion(simd_normalize(a.vector), simd_normalize(b.vector))
    return r
}

// The shear of the point (x, y, z) along `axis`: the sheared coordinate gains the two factors times the other two.
@inline(__always) func __SPVector3DFloatShearComponents(_ v: simd_float3, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> simd_float3 {
    var r = v
    switch axis.rawValue {
    case 1: r.x = v.x + f1 * v.y + f2 * v.z
    case 2: r.y = v.y + f1 * v.x + f2 * v.z
    default: r.z = v.z + f1 * v.x + f2 * v.y
    }
    return r
}
@inline(__always) func __SPVector3DFloatShear(_ a: Vector3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Vector3DFloat {
    __SPVector3DFloatMakeWithVector(__SPVector3DFloatShearComponents(a.vector, axis, f1, f2))
}

// MARK: Size
@inline(__always) func __SPSize3DFloatIsValid(_ s: Size3DFloat) -> Bool { s.vector.x.isFinite && s.vector.y.isFinite && s.vector.z.isFinite }
@inline(__always) func __SPSize3DFloatScaleBy(_ a: Size3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Size3DFloat {
    __SPSize3DFloatMakeWithVector(a.vector * simd_float3(x, y, z))
}
@inline(__always) func __SPSize3DFloatShear(_ a: Size3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Size3DFloat {
    __SPSize3DFloatMakeWithVector(__SPVector3DFloatShearComponents(a.vector, axis, f1, f2))
}
/// The component-wise minimum: the extent two boxes anchored at the same corner share.
@inline(__always) func __SPSize3DFloatIntersection(_ a: Size3DFloat, _ b: Size3DFloat) -> Size3DFloat { __SPSize3DFloatMakeWithVector(simd_min(a.vector, b.vector)) }
func __SPSize3DFloatContainsAnyPoint(_ s: Size3DFloat, _ points: UnsafePointer<Point3DFloat>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= .zero) && all(p .<= s.vector) { return true }
    }
    return false
}

// MARK: Rotation, quaternion
@inline(__always) func __SPRotation3DFloatMakeWithQuaternion(_ q: simd_quatf) -> Rotation3DFloat { var r = Rotation3DFloat(); r.quaternion = q; return r }
@inline(__always) func __SPRotation3DFloatIsValid(_ r: Rotation3DFloat) -> Bool {
    let v = r.quaternion.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && v.w.isFinite && simd_length_squared(v) > 0
}
@inline(__always) func __SPRotation3DFloatEqualToRotation(_ a: Rotation3DFloat, _ b: Rotation3DFloat) -> Bool { all(a.quaternion.vector .== b.quaternion.vector) }
/// Two rotations are close when their quaternions are, up to sign (q and -q are the same rotation).
func __SPRotation3DFloatAlmostEqualToRotation(_ a: Rotation3DFloat, _ b: Rotation3DFloat, _ tolerance: Float) -> Bool {
    let d = min(simd_length(a.quaternion.vector - b.quaternion.vector), simd_length(a.quaternion.vector + b.quaternion.vector))
    return d <= tolerance
}

// MARK: Rect
@inline(__always) func __SPRect3DFloatMakeAtOriginWithVector(_ o: simd_float3, _ s: simd_float3) -> Rect3DFloat {
    var r = Rect3DFloat(); r.origin = __SPPoint3DFloatMakeWithVector(o); r.size = __SPSize3DFloatMakeWithVector(s); return r
}
@inline(__always) func __SPRect3DFloatMakeAtCenterWithVector(_ c: simd_float3, _ s: simd_float3) -> Rect3DFloat {
    __SPRect3DFloatMakeAtOriginWithVector(c - s * 0.5, s)
}
/// A rect with a non-finite origin stands for "no rect" (the null rect).
func __SPRect3DFloatNull() -> Rect3DFloat {
    __SPRect3DFloatMakeAtOriginWithVector(simd_float3(repeating: .infinity), .zero)
}
@inline(__always) func __SPRect3DFloatIsNull(_ r: Rect3DFloat) -> Bool { !(r.origin.vector.x.isFinite && r.origin.vector.y.isFinite && r.origin.vector.z.isFinite) }
func __SPRect3DFloatContainsAnyPoint(_ r: Rect3DFloat, _ points: UnsafePointer<Point3DFloat>?, _ count: Int32) -> Bool {
    guard let points else { return false }
    let lo = r.origin.vector, hi = r.origin.vector + r.size.vector
    for i in 0..<Int(count) {
        let p = points[i].vector
        if all(p .>= lo) && all(p .<= hi) { return true }
    }
    return false
}
func __SPRect3DFloatIntersection(_ a: Rect3DFloat, _ b: Rect3DFloat) -> Rect3DFloat {
    let lo = simd_max(a.origin.vector, b.origin.vector)
    let hi = simd_min(a.origin.vector + a.size.vector, b.origin.vector + b.size.vector)
    if any(hi .< lo) { return __SPRect3DFloatNull() }
    return __SPRect3DFloatMakeAtOriginWithVector(lo, hi - lo)
}
/// The box through the images of the eight corners of `r` under `f`.
func __SPRect3DFloatBounds(_ r: Rect3DFloat, _ f: (simd_float3) -> simd_float3) -> Rect3DFloat {
    var lo = simd_float3(repeating: .infinity), hi = simd_float3(repeating: -.infinity)
    let o = r.origin.vector, s = r.size.vector
    for i in 0..<8 {
        let c = o + simd_float3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)
        let p = f(c)
        lo = simd_min(lo, p); hi = simd_max(hi, p)
    }
    return __SPRect3DFloatMakeAtOriginWithVector(lo, hi - lo)
}
@inline(__always) func __SPRect3DFloatScaleBy(_ r: Rect3DFloat, _ x: Float, _ y: Float, _ z: Float) -> Rect3DFloat {
    let k = simd_float3(x, y, z)
    return __SPRect3DFloatBounds(r) { $0 * k }
}
func __SPRect3DFloatShear(_ r: Rect3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> Rect3DFloat {
    __SPRect3DFloatBounds(r) { __SPVector3DFloatShearComponents($0, axis, f1, f2) }
}
func __SPRect3DFloatUnapplyAffineTransform(_ r: Rect3DFloat, _ t: AffineTransform3DFloat) -> Rect3DFloat {
    let inv = __SPAffineTransform3DFloatInverted(t)
    if !__SPAffineTransform3DFloatIsValid(inv) { return __SPRect3DFloatNull() }
    return __SPRect3DFloatBounds(r) { __SPAffineTransform3DFloatApplyToPoint(inv, $0) }
}
func __SPRect3DFloatUnapplyProjectiveTransform(_ r: Rect3DFloat, _ t: ProjectiveTransform3DFloat) -> Rect3DFloat {
    let inv = __SPProjectiveTransform3DFloatInverted(t)
    if !__SPProjectiveTransform3DFloatIsValid(inv) { return __SPRect3DFloatNull() }
    return __SPRect3DFloatBounds(r) { __SPProjectiveTransform3DFloatApplyToPoint(inv, $0, 1) }
}

// MARK: Matrices
// An affine transform stores the first three rows of a 4x4 matrix as four columns of three: the linear part in
// columns 0..2 and the translation in column 3.
@inline(__always) func __SPAffineTransform3DFloatMatrix4x4(_ m: simd_float4x3) -> simd_float4x4 {
    simd_float4x4(simd_float4(m.columns.0, 0), simd_float4(m.columns.1, 0), simd_float4(m.columns.2, 0), simd_float4(m.columns.3, 1))
}
@inline(__always) func __SPAffineTransform3DFloatApplyToPoint(_ t: AffineTransform3DFloat, _ p: simd_float3) -> simd_float3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z + t.matrix.columns.3
}
@inline(__always) func __SPAffineTransform3DFloatApplyToDirection(_ t: AffineTransform3DFloat, _ p: simd_float3) -> simd_float3 {
    t.matrix.columns.0 * p.x + t.matrix.columns.1 * p.y + t.matrix.columns.2 * p.z
}
/// Applies a projective transform to (p, w); w = 1 is a point (with the perspective divide), w = 0 a direction.
@inline(__always) func __SPProjectiveTransform3DFloatApplyToPoint(_ t: ProjectiveTransform3DFloat, _ p: simd_float3, _ w: Float) -> simd_float3 {
    let h = t.matrix * simd_float4(p, w)
    return w == 0 ? simd_float3(h.x, h.y, h.z) : simd_float3(h.x, h.y, h.z) / h.w
}
@inline(__always) func __SPAffineTransform3DFloatMakeWithMatrix(_ m: simd_float4x4) -> AffineTransform3DFloat {
    var t = AffineTransform3DFloat()
    t.matrix = simd_float4x3(simd_float3(m.columns.0.x, m.columns.0.y, m.columns.0.z), simd_float3(m.columns.1.x, m.columns.1.y, m.columns.1.z),
                              simd_float3(m.columns.2.x, m.columns.2.y, m.columns.2.z), simd_float3(m.columns.3.x, m.columns.3.y, m.columns.3.z))
    return t
}
@inline(__always) func __SPProjectiveTransform3DFloatMakeWithMatrix(_ m: simd_float4x4) -> ProjectiveTransform3DFloat { var t = ProjectiveTransform3DFloat(); t.matrix = m; return t }
@inline(__always) func __SPProjectiveTransform3DFloatInvalidMatrix() -> simd_float4x4 { simd_float4x4(simd_float4(repeating: .nan), simd_float4(repeating: .nan), simd_float4(repeating: .nan), simd_float4(repeating: .nan)) }
@inline(__always) func __SPProjectiveTransform3DFloatMatrixIsFinite(_ m: simd_float4x4) -> Bool {
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) { return false }
    return true
}
/// The matrix of scale (applied first), rotation, translation.
func __SPProjectiveTransform3DFloatCompose(_ scale: simd_float3, _ q: simd_quatf, _ t: simd_float3) -> simd_float4x4 {
    let r = simd_matrix3x3(q)
    return simd_float4x4(simd_float4(r.columns.0 * scale.x, 0), simd_float4(r.columns.1 * scale.y, 0), simd_float4(r.columns.2 * scale.z, 0), simd_float4(t, 1))
}
/// The per-column scale of the linear part and its rotation, nil when the part is degenerate or sheared.
func __SPProjectiveTransform3DFloatDecompose(_ m: simd_float4x4) -> (scale: simd_float3, rotation: simd_quatf, translation: simd_float3)? {
    guard __SPProjectiveTransform3DFloatMatrixIsFinite(m) else { return nil }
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
@inline(__always) func __SPAffineTransform3DFloatMake(_ scale: Size3DFloat, _ rotation: Rotation3DFloat, _ translation: Vector3DFloat) -> AffineTransform3DFloat {
    __SPAffineTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatCompose(scale.vector, rotation.quaternion, translation.vector))
}
func __SPAffineTransform3DFloatMakeWith4x4Matrix(_ m: simd_float4x4) -> AffineTransform3DFloat {
    // Only matrices whose last row is (0, 0, 0, 1) are affine; anything else is invalid.
    if __SPProjectiveTransform3DFloatMatrixIsFinite(m), m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 { return __SPAffineTransform3DFloatMakeWithMatrix(m) }
    return __SPAffineTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatInvalidMatrix())
}
@inline(__always) func __SPAffineTransform3DFloatMakeWithProjective(_ t: ProjectiveTransform3DFloat) -> AffineTransform3DFloat { __SPAffineTransform3DFloatMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPAffineTransform3DFloatMakeWithPose(_ p: Pose3DFloat) -> AffineTransform3DFloat { __SPAffineTransform3DFloatMakeWithMatrix(__SPPose3DFloatGet4x4Matrix(p)) }
@inline(__always) func __SPAffineTransform3DFloatMakeWithScaledPose(_ p: ScaledPose3DFloat) -> AffineTransform3DFloat { __SPAffineTransform3DFloatMakeWithMatrix(__SPScaledPose3DFloatGet4x4Matrix(p)) }
func __SPAffineTransform3DFloatIsValid(_ t: AffineTransform3DFloat) -> Bool {
    let m = t.matrix
    for c in [m.columns.0, m.columns.1, m.columns.2, m.columns.3] where !(c.x.isFinite && c.y.isFinite && c.z.isFinite) { return false }
    return true
}
func __SPAffineTransform3DFloatInverted(_ t: AffineTransform3DFloat) -> AffineTransform3DFloat {
    let m = __SPAffineTransform3DFloatMatrix4x4(t.matrix)
    if abs(simd_determinant(m)) > 0 { return __SPAffineTransform3DFloatMakeWithMatrix(simd_inverse(m)) }
    return __SPAffineTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatInvalidMatrix())
}
@inline(__always) func __SPAffineTransform3DFloatGetTranslation(_ t: AffineTransform3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(t.matrix.columns.3) }
@inline(__always) func __SPAffineTransform3DFloatSetTranslation(_ t: inout AffineTransform3DFloat, _ v: Vector3DFloat) { t.matrix.columns.3 = v.vector }
func __SPAffineTransform3DFloatGetRotation(_ t: AffineTransform3DFloat) -> Rotation3DFloat {
    if let d = __SPProjectiveTransform3DFloatDecompose(__SPAffineTransform3DFloatMatrix4x4(t.matrix)) { return __SPRotation3DFloatMakeWithQuaternion(d.rotation) }
    return __SPRotation3DFloatMakeWithQuaternion(simd_quatf(vector: simd_float4(repeating: .nan)))
}
@inline(__always) func __SPAffineTransform3DFloatScaleBy(_ t: AffineTransform3DFloat, _ x: Float, _ y: Float, _ z: Float) -> AffineTransform3DFloat {
    __SPAffineTransform3DFloatMakeWithMatrix(__SPAffineTransform3DFloatMatrix4x4(t.matrix) * simd_float4x4(diagonal: simd_float4(x, y, z, 1)))
}
func __SPAffineTransform3DFloatMakeShear(_ axis: Axis3D, _ f1: Float, _ f2: Float) -> AffineTransform3DFloat {
    let id = simd_float4x4(diagonal: simd_float4(1, 1, 1, 1))
    let c = [id.columns.0, id.columns.1, id.columns.2].enumerated().map { i, col -> simd_float4 in
        let v = __SPVector3DFloatShearComponents(simd_float3(col.x, col.y, col.z), axis, f1, f2)
        return simd_float4(v, 0)
    }
    return __SPAffineTransform3DFloatMakeWithMatrix(simd_float4x4(c[0], c[1], c[2], simd_float4(0, 0, 0, 1)))
}
@inline(__always) func __SPAffineTransform3DFloatShear(_ t: AffineTransform3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> AffineTransform3DFloat {
    __SPAffineTransform3DFloatConcatenation(t, __SPAffineTransform3DFloatMakeShear(axis, f1, f2))
}
/// `a` then `b`.
@inline(__always) func __SPAffineTransform3DFloatConcatenation(_ a: AffineTransform3DFloat, _ b: AffineTransform3DFloat) -> AffineTransform3DFloat {
    __SPAffineTransform3DFloatMakeWithMatrix(__SPAffineTransform3DFloatMatrix4x4(b.matrix) * __SPAffineTransform3DFloatMatrix4x4(a.matrix))
}
func __SPVector3DFloatAxisMask(_ axes: Axis3D) -> simd_float3 {
    simd_float3((axes.rawValue & 1) != 0 ? 1 : 0, (axes.rawValue & 2) != 0 ? 1 : 0, (axes.rawValue & 4) != 0 ? 1 : 0)
}
/// Whether the scale of the linear part is equal over the given axes.
func __SPProjectiveTransform3DFloatUniformScale(_ m: simd_float4x4, _ axes: Axis3D) -> Bool {
    guard let d = __SPProjectiveTransform3DFloatDecompose(m) else { return false }
    let mask = __SPVector3DFloatAxisMask(axes)
    let picked = (0..<3).filter { mask[$0] != 0 }.map { abs(d.scale[$0]) }
    guard let first = picked.first else { return true }
    return picked.allSatisfy { abs($0 - first) <= 1e-9 * max(1, first) }
}
@inline(__always) func __SPAffineTransform3DFloatIsUniformOverDimensions(_ t: AffineTransform3DFloat, _ axes: Axis3D) -> Bool { __SPProjectiveTransform3DFloatUniformScale(__SPAffineTransform3DFloatMatrix4x4(t.matrix), axes) }
func __SPAffineTransform3DFloatFlip(_ t: AffineTransform3DFloat, _ axis: Axis3D) -> AffineTransform3DFloat {
    __SPAffineTransform3DFloatMakeWithMatrix(simd_float4x4(diagonal: simd_float4(simd_float3(1, 1, 1) - 2 * __SPVector3DFloatAxisMask(axis), 1)) * __SPAffineTransform3DFloatMatrix4x4(t.matrix))
}
func __SPAffineTransform3DFloatAlmostEqualToTransform(_ a: AffineTransform3DFloat, _ b: AffineTransform3DFloat, _ tolerance: Float) -> Bool {
    __SPProjectiveTransform3DFloatMatricesClose(__SPAffineTransform3DFloatMatrix4x4(a.matrix), __SPAffineTransform3DFloatMatrix4x4(b.matrix), tolerance)
}
func __SPProjectiveTransform3DFloatMatricesClose(_ a: simd_float4x4, _ b: simd_float4x4, _ tolerance: Float) -> Bool {
    let d = a - b
    for c in [d.columns.0, d.columns.1, d.columns.2, d.columns.3] where !(abs(c.x) <= tolerance && abs(c.y) <= tolerance && abs(c.z) <= tolerance && abs(c.w) <= tolerance) { return false }
    return true
}

// MARK: Projective transform
@inline(__always) func __SPProjectiveTransform3DFloatMake(_ scale: Size3DFloat, _ rotation: Rotation3DFloat, _ translation: Vector3DFloat) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatCompose(scale.vector, rotation.quaternion, translation.vector))
}
@inline(__always) func __SPProjectiveTransform3DFloatMakeWithPose(_ p: Pose3DFloat) -> ProjectiveTransform3DFloat { __SPProjectiveTransform3DFloatMakeWithMatrix(__SPPose3DFloatGet4x4Matrix(p)) }
@inline(__always) func __SPProjectiveTransform3DFloatMakeWithScaledPose(_ p: ScaledPose3DFloat) -> ProjectiveTransform3DFloat { __SPProjectiveTransform3DFloatMakeWithMatrix(__SPScaledPose3DFloatGet4x4Matrix(p)) }
@inline(__always) func __SPProjectiveTransform3DFloatIsValid(_ t: ProjectiveTransform3DFloat) -> Bool { __SPProjectiveTransform3DFloatMatrixIsFinite(t.matrix) }
func __SPProjectiveTransform3DFloatInverted(_ t: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
    if __SPProjectiveTransform3DFloatMatrixIsFinite(t.matrix), abs(simd_determinant(t.matrix)) > 0 { return __SPProjectiveTransform3DFloatMakeWithMatrix(simd_inverse(t.matrix)) }
    return __SPProjectiveTransform3DFloatMakeWithMatrix(__SPProjectiveTransform3DFloatInvalidMatrix())
}
@inline(__always) func __SPProjectiveTransform3DFloatGetTranslation(_ t: ProjectiveTransform3DFloat) -> Vector3DFloat {
    let c = t.matrix.columns.3
    return __SPVector3DFloatMake(c.x, c.y, c.z)
}
@inline(__always) func __SPProjectiveTransform3DFloatSetTranslation(_ t: inout ProjectiveTransform3DFloat, _ v: Vector3DFloat) {
    t.matrix.columns.3 = simd_float4(v.vector, t.matrix.columns.3.w)
}
func __SPProjectiveTransform3DFloatGetRotation(_ t: ProjectiveTransform3DFloat) -> Rotation3DFloat {
    if let d = __SPProjectiveTransform3DFloatDecompose(t.matrix) { return __SPRotation3DFloatMakeWithQuaternion(d.rotation) }
    return __SPRotation3DFloatMakeWithQuaternion(simd_quatf(vector: simd_float4(repeating: .nan)))
}
