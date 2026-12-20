import Darwin
import simd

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
func __SPProjectiveTransform3DGetScale(_ t: ProjectiveTransform3D) -> Size3D {
    if let d = __SPProjectiveTransform3DDecompose(t.matrix) { return __SPSize3DMakeWithVector(simd_abs(d.scale)) }
    return __SPSize3DMakeWithVector(simd_double3(repeating: .nan))
}
@inline(__always) func __SPProjectiveTransform3DScaleBy(_ t: ProjectiveTransform3D, _ x: Double, _ y: Double, _ z: Double) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(t.matrix * simd_double4x4(diagonal: simd_double4(x, y, z, 1)))
}
func __SPProjectiveTransform3DMakeShear(_ axis: Axis3D, _ f1: Double, _ f2: Double) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(__SPAffineTransform3DMatrix4x4(__SPAffineTransform3DMakeShear(axis, f1, f2).matrix))
}
@inline(__always) func __SPProjectiveTransform3DConcatenation(_ a: ProjectiveTransform3D, _ b: ProjectiveTransform3D) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(a.matrix * b.matrix)
}
@inline(__always) func __SPProjectiveTransform3DShear(_ t: ProjectiveTransform3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DConcatenation(t, __SPProjectiveTransform3DMakeShear(axis, f1, f2))
}
@inline(__always) func __SPProjectiveTransform3DIsUniformOverDimensions(_ t: ProjectiveTransform3D, _ axes: Axis3D) -> Bool { __SPProjectiveTransform3DUniformScale(t.matrix, axes) }
func __SPProjectiveTransform3DFlip(_ t: ProjectiveTransform3D, _ axis: Axis3D) -> ProjectiveTransform3D {
    __SPProjectiveTransform3DMakeWithMatrix(simd_double4x4(diagonal: simd_double4(simd_double3(1, 1, 1) - 2 * __SPVector3DAxisMask(axis), 1)) * t.matrix)
}
@inline(__always) func __SPProjectiveTransform3DAlmostEqualToTransform(_ a: ProjectiveTransform3D, _ b: ProjectiveTransform3D, _ tolerance: Double) -> Bool {
    __SPProjectiveTransform3DMatricesClose(a.matrix, b.matrix, tolerance)
}

// MARK: Apply a transform to vector, size
@inline(__always) func __SPVector3DApplyAffineTransform(_ v: Vector3D, _ t: AffineTransform3D) -> Vector3D { __SPVector3DMakeWithVector(__SPAffineTransform3DApplyToDirection(t, v.vector)) }
@inline(__always) func __SPVector3DApplyProjectiveTransform(_ v: Vector3D, _ t: ProjectiveTransform3D) -> Vector3D { __SPVector3DMakeWithVector(__SPProjectiveTransform3DApplyToPoint(t, v.vector, 0)) }
func __SPVector3DUnapplyAffineTransform(_ v: Vector3D, _ t: AffineTransform3D) -> Vector3D {
    let inv = __SPAffineTransform3DInverted(t)
    return __SPVector3DApplyAffineTransform(v, inv)
}
func __SPVector3DUnapplyProjectiveTransform(_ v: Vector3D, _ t: ProjectiveTransform3D) -> Vector3D {
    let inv = __SPProjectiveTransform3DInverted(t)
    return __SPVector3DApplyProjectiveTransform(v, inv)
}
func __SPSize3DUnapplyAffineTransform(_ s: Size3D, _ t: AffineTransform3D) -> Size3D {
    let inv = __SPAffineTransform3DInverted(t)
    if !__SPAffineTransform3DIsValid(inv) { return __SPSize3DMakeWithVector(simd_double3(repeating: .nan)) }
    return __SPRect3DUnapplyAffineTransform(__SPRect3DMakeAtOriginWithVector(.zero, s.vector), t).size
}
func __SPSize3DUnapplyProjectiveTransform(_ s: Size3D, _ t: ProjectiveTransform3D) -> Size3D {
    let inv = __SPProjectiveTransform3DInverted(t)
    if !__SPProjectiveTransform3DIsValid(inv) { return __SPSize3DMakeWithVector(simd_double3(repeating: .nan)) }
    return __SPRect3DUnapplyProjectiveTransform(__SPRect3DMakeAtOriginWithVector(.zero, s.vector), t).size
}

// MARK: Pose
// A pose is a rigid transform (rotation, then translation); a scaled pose adds a uniform scale applied first.
@inline(__always) func __SPPose3DMakeWithVector(_ p: simd_double3, _ q: simd_quatd) -> Pose3D {
    var r = Pose3D(); r.position = __SPPoint3DMakeWithVector(p); r.rotation = __SPRotation3DMakeWithQuaternion(q); return r
}
@inline(__always) func __SPPose3DMake(_ p: Point3D, _ r: Rotation3D) -> Pose3D { __SPPose3DMakeWithVector(p.vector, r.quaternion) }
/// The orientation facing `forward` (-Z in the pose's frame) with `up` as the vertical hint.
func __SPRotation3DLook(_ forward: simd_double3, _ up: simd_double3) -> simd_quatd {
    let f = simd_normalize(forward)
    var r = simd_cross(f, up)
    if simd_length_squared(r) < 1e-24 { r = simd_cross(f, abs(f.y) < 0.9 ? simd_double3(0, 1, 0) : simd_double3(1, 0, 0)) }
    r = simd_normalize(r)
    let u = simd_cross(r, f)
    return simd_quaternion(simd_double3x3(r, u, -f))
}
@inline(__always) func __SPPose3DMakeLookAt(_ forward: Vector3D, _ up: Vector3D) -> Pose3D {
    __SPPose3DMakeWithVector(.zero, __SPRotation3DLook(forward.vector, up.vector))
}
@inline(__always) func __SPPose3DMakeLookAt(_ position: Point3D, _ target: Point3D, _ up: Vector3D) -> Pose3D {
    __SPPose3DMakeWithVector(position.vector, __SPRotation3DLook(target.vector - position.vector, up.vector))
}
var __SPPose3DIdentity: Pose3D { __SPPose3DMakeWithVector(.zero, simd_quatd(vector: simd_double4(0, 0, 0, 1))) }
@inline(__always) func __SPPose3DGet4x4Matrix(_ p: Pose3D) -> simd_double4x4 { __SPProjectiveTransform3DCompose(simd_double3(repeating: 1), p.rotation.quaternion, p.position.vector) }
func __SPPose3DMakeWith4x4Matrix(_ m: simd_double4x4) -> Pose3D {
    if let d = __SPProjectiveTransform3DDecompose(m), all(simd_abs(simd_abs(d.scale) - 1) .< simd_double3(repeating: 1e-6)), d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return __SPPose3DMakeWithVector(d.translation, d.rotation)
    }
    return __SPPose3DMakeWithVector(simd_double3(repeating: .nan), simd_quatd(vector: simd_double4(repeating: .nan)))
}
@inline(__always) func __SPPose3DMakeWithAffineTransform(_ t: AffineTransform3D) -> Pose3D { __SPPose3DMakeWith4x4Matrix(__SPAffineTransform3DMatrix4x4(t.matrix)) }
@inline(__always) func __SPPose3DMakeWithProjectiveTransform(_ t: ProjectiveTransform3D) -> Pose3D { __SPPose3DMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPPose3DIsValid(_ p: Pose3D) -> Bool {
    let v = p.position.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && __SPRotation3DIsValid(p.rotation)
}
@inline(__always) func __SPPose3DEqualToPose(_ a: Pose3D, _ b: Pose3D) -> Bool { all(a.position.vector .== b.position.vector) && __SPRotation3DEqualToRotation(a.rotation, b.rotation) }
@inline(__always) func __SPPose3DAlmostEqualToPose(_ a: Pose3D, _ b: Pose3D, _ tolerance: Double) -> Bool {
    simd_length(a.position.vector - b.position.vector) <= tolerance && __SPRotation3DAlmostEqualToRotation(a.rotation, b.rotation, tolerance)
}
@inline(__always) func __SPPose3DIsIdentity(_ p: Pose3D) -> Bool { __SPPose3DEqualToPose(p, __SPPose3DIdentity) }
func __SPPose3DGetInverse(_ p: Pose3D) -> Pose3D {
    let qi = simd_inverse(p.rotation.quaternion)
    return __SPPose3DMakeWithVector(simd_act(qi, -p.position.vector), qi)
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func __SPPose3DConcatenation(_ a: Pose3D, _ b: Pose3D) -> Pose3D {
    __SPPose3DMakeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector), simd_mul(a.rotation.quaternion, b.rotation.quaternion))
}
@inline(__always) func __SPPose3DTranslate(_ p: Pose3D, _ v: Vector3D) -> Pose3D { __SPPose3DMakeWithVector(p.position.vector + v.vector, p.rotation.quaternion) }
@inline(__always) func __SPPose3DRotateByQuaternion(_ p: Pose3D, _ q: simd_quatd) -> Pose3D {
    __SPPose3DMakeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion))
}
@inline(__always) func __SPPose3DRotate(_ p: Pose3D, _ r: Rotation3D) -> Pose3D { __SPPose3DRotateByQuaternion(p, r.quaternion) }
func __SPPose3DFlip(_ p: Pose3D, _ axis: Axis3D) -> Pose3D {
    // Mirror the position and the rotation (as a reflected frame) across the plane normal to the axis.
    let k = simd_double3(1, 1, 1) - 2 * __SPVector3DAxisMask(axis)
    let r = simd_matrix3x3(p.rotation.quaternion)
    let m = simd_double3x3(simd_double3(k.x, 0, 0), simd_double3(0, k.y, 0), simd_double3(0, 0, k.z)) * r * simd_double3x3(simd_double3(k.x, 0, 0), simd_double3(0, k.y, 0), simd_double3(0, 0, k.z))
    return __SPPose3DMakeWithVector(p.position.vector * k, simd_quaternion(m))
}

@inline(__always) func __SPScaledPose3DMakeWithVector(_ p: simd_double3, _ q: simd_quatd, _ s: Double) -> ScaledPose3D {
    var r = ScaledPose3D(); r.position = __SPPoint3DMakeWithVector(p); r.rotation = __SPRotation3DMakeWithQuaternion(q); r.scale = s; return r
}
@inline(__always) func __SPScaledPose3DMake(_ p: Point3D, _ r: Rotation3D, _ s: Double) -> ScaledPose3D { __SPScaledPose3DMakeWithVector(p.vector, r.quaternion, s) }
@inline(__always) func __SPScaledPose3DMakeLookAt(_ position: Point3D, _ target: Point3D, _ s: Double, _ up: Vector3D) -> ScaledPose3D {
    __SPScaledPose3DMakeWithVector(position.vector, __SPRotation3DLook(target.vector - position.vector, up.vector), s)
}
var __SPScaledPose3DIdentity: ScaledPose3D { __SPScaledPose3DMakeWithVector(.zero, simd_quatd(vector: simd_double4(0, 0, 0, 1)), 1) }
@inline(__always) func __SPScaledPose3DGet4x4Matrix(_ p: ScaledPose3D) -> simd_double4x4 {
    __SPProjectiveTransform3DCompose(simd_double3(repeating: p.scale), p.rotation.quaternion, p.position.vector)
}
func __SPScaledPose3DMakeWith4x4Matrix(_ m: simd_double4x4) -> ScaledPose3D {
    if let d = __SPProjectiveTransform3DDecompose(m), abs(abs(d.scale.x) - abs(d.scale.y)) < 1e-6 * abs(d.scale.x), abs(abs(d.scale.x) - abs(d.scale.z)) < 1e-6 * abs(d.scale.x),
       d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return __SPScaledPose3DMakeWithVector(d.translation, d.rotation, d.scale.x)
    }
    return __SPScaledPose3DMakeWithVector(simd_double3(repeating: .nan), simd_quatd(vector: simd_double4(repeating: .nan)), .nan)
}
@inline(__always) func __SPScaledPose3DMakeWithAffineTransform(_ t: AffineTransform3D) -> ScaledPose3D { __SPScaledPose3DMakeWith4x4Matrix(__SPAffineTransform3DMatrix4x4(t.matrix)) }
@inline(__always) func __SPScaledPose3DMakeWithProjectiveTransform(_ t: ProjectiveTransform3D) -> ScaledPose3D { __SPScaledPose3DMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPScaledPose3DIsValid(_ p: ScaledPose3D) -> Bool {
    __SPPose3DIsValid(__SPPose3DMake(p.position, p.rotation)) && p.scale.isFinite && p.scale > 0
}
@inline(__always) func __SPScaledPose3DEqualToPose(_ a: ScaledPose3D, _ b: ScaledPose3D) -> Bool {
    __SPPose3DEqualToPose(__SPPose3DMake(a.position, a.rotation), __SPPose3DMake(b.position, b.rotation)) && a.scale == b.scale
}
@inline(__always) func __SPScaledPose3DAlmostEqualToPose(_ a: ScaledPose3D, _ b: ScaledPose3D, _ tolerance: Double) -> Bool {
    __SPPose3DAlmostEqualToPose(__SPPose3DMake(a.position, a.rotation), __SPPose3DMake(b.position, b.rotation), tolerance) && abs(a.scale - b.scale) <= tolerance
}
@inline(__always) func __SPScaledPose3DIsIdentity(_ p: ScaledPose3D) -> Bool { __SPScaledPose3DEqualToPose(p, __SPScaledPose3DIdentity) }
func __SPScaledPose3DGetInverse(_ p: ScaledPose3D) -> ScaledPose3D {
    let qi = simd_inverse(p.rotation.quaternion)
    return __SPScaledPose3DMakeWithVector(simd_act(qi, -p.position.vector) / p.scale, qi, 1 / p.scale)
}
/// Matrix order a * b: `b` is expressed in the frame of `a`.
@inline(__always) func __SPScaledPose3DConcatenation(_ a: ScaledPose3D, _ b: ScaledPose3D) -> ScaledPose3D {
    __SPScaledPose3DMakeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector * a.scale),
                                   simd_mul(a.rotation.quaternion, b.rotation.quaternion), a.scale * b.scale)
}
@inline(__always) func __SPScaledPose3DConcatenation(_ a: ScaledPose3D, _ b: Pose3D) -> ScaledPose3D {
    __SPScaledPose3DConcatenation(a, __SPScaledPose3DMakeWithVector(b.position.vector, b.rotation.quaternion, 1))
}
@inline(__always) func __SPScaledPose3DConcatenation(_ a: Pose3D, _ b: ScaledPose3D) -> ScaledPose3D {
    __SPScaledPose3DConcatenation(__SPScaledPose3DMakeWithVector(a.position.vector, a.rotation.quaternion, 1), b)
}
@inline(__always) func __SPScaledPose3DTranslate(_ p: ScaledPose3D, _ v: Vector3D) -> ScaledPose3D { __SPScaledPose3DMakeWithVector(p.position.vector + v.vector, p.rotation.quaternion, p.scale) }
@inline(__always) func __SPScaledPose3DRotateByQuaternion(_ p: ScaledPose3D, _ q: simd_quatd) -> ScaledPose3D {
    __SPScaledPose3DMakeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion), p.scale)
}
@inline(__always) func __SPScaledPose3DRotate(_ p: ScaledPose3D, _ r: Rotation3D) -> ScaledPose3D { __SPScaledPose3DRotateByQuaternion(p, r.quaternion) }
func __SPScaledPose3DFlip(_ p: ScaledPose3D, _ axis: Axis3D) -> ScaledPose3D {
    let f = __SPPose3DFlip(__SPPose3DMake(p.position, p.rotation), axis)
    return __SPScaledPose3DMakeWithVector(f.position.vector, f.rotation.quaternion, p.scale)
}

// MARK: Pose application
@inline(__always) func __SPPose3DApplyToDirection(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v) }
@inline(__always) func __SPPose3DUnapplyToDirection(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v) }
@inline(__always) func __SPPose3DApplyToPoint(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v) + p.position.vector }
@inline(__always) func __SPPose3DUnapplyToPoint(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) }
@inline(__always) func __SPScaledPose3DApplyToDirection(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v * p.scale) }
@inline(__always) func __SPScaledPose3DUnapplyToDirection(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v) / p.scale }
@inline(__always) func __SPScaledPose3DApplyToPoint(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v * p.scale) + p.position.vector }
@inline(__always) func __SPScaledPose3DUnapplyToPoint(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) / p.scale }

// MARK: simd shims
// The SDK's simd Swift module (matrix and quaternion operators and initialisers) is not part of Darling's simd overlay,
// so the few operations used here are declared on the C types.
extension simd_double4x4 {
    init(_ c0: simd_double4, _ c1: simd_double4, _ c2: simd_double4, _ c3: simd_double4) { self.init(columns: (c0, c1, c2, c3)) }
    init(_ c: [simd_double4]) { self.init(columns: (c[0], c[1], c[2], c[3])) }
    init(diagonal d: simd_double4) { self.init(columns: (simd_double4(d.x, 0, 0, 0), simd_double4(0, d.y, 0, 0), simd_double4(0, 0, d.z, 0), simd_double4(0, 0, 0, d.w))) }
    static func * (a: simd_double4x4, b: simd_double4x4) -> simd_double4x4 { simd_mul(a, b) }
    static func * (a: simd_double4x4, v: simd_double4) -> simd_double4 { simd_mul(a, v) }
    static func - (a: simd_double4x4, b: simd_double4x4) -> simd_double4x4 { simd_sub(a, b) }
    static func == (a: simd_double4x4, b: simd_double4x4) -> Bool { all(a.columns.0 .== b.columns.0) && all(a.columns.1 .== b.columns.1) && all(a.columns.2 .== b.columns.2) && all(a.columns.3 .== b.columns.3) }
}
extension simd_double4x3 {
    init(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3, _ c3: simd_double3) { self.init(columns: (c0, c1, c2, c3)) }
    init(_ c: [simd_double3]) { self.init(columns: (c[0], c[1], c[2], c[3])) }
    static func == (a: simd_double4x3, b: simd_double4x3) -> Bool { all(a.columns.0 .== b.columns.0) && all(a.columns.1 .== b.columns.1) && all(a.columns.2 .== b.columns.2) && all(a.columns.3 .== b.columns.3) }
}
extension simd_double3x3 {
    init(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) { self.init(columns: (c0, c1, c2)) }
    var transpose: simd_double3x3 { simd_transpose(self) }
    static func * (a: simd_double3x3, b: simd_double3x3) -> simd_double3x3 { simd_mul(a, b) }
}
extension simd_quatd {
    var real: Double { vector.w }
    var imag: simd_double3 { simd_double3(vector.x, vector.y, vector.z) }
    static func * (a: simd_quatd, b: simd_quatd) -> simd_quatd { simd_mul(a, b) }
}
extension simd_double4 {
    init(_ v: simd_double3, _ w: Double) { self.init(v.x, v.y, v.z, w) }
}
extension simd_double3 {
    init(_ v: simd_double4) { self.init(v.x, v.y, v.z) }
}

/// Catmull-Rom style spline through q1 and q2 (squad with tangents from the neighbours).
func __SPRotation3DSpline(_ q0: simd_quatd, _ q1: simd_quatd, _ q2: simd_quatd, _ q3: simd_quatd, _ t: Double) -> simd_quatd {
    func log(_ q: simd_quatd) -> simd_double3 {
        let v = q.imag, s = simd_length(v)
        return s < 1e-15 ? .zero : v * (atan2(s, q.real) / s)
    }
    func exp(_ v: simd_double3) -> simd_quatd {
        let a = simd_length(v)
        if a < 1e-15 { return simd_quatd(vector: simd_double4(0, 0, 0, 1)) }
        let s = sin(a) / a
        return simd_quatd(vector: simd_double4(v.x * s, v.y * s, v.z * s, cos(a)))
    }
    func near(_ a: simd_quatd, _ b: simd_quatd) -> simd_quatd { simd_dot(a.vector, b.vector) < 0 ? simd_quatd(vector: -b.vector) : b }
    func tangent(_ prev: simd_quatd, _ cur: simd_quatd, _ next: simd_quatd) -> simd_quatd {
        let inv = simd_inverse(cur)
        let a = log(simd_mul(inv, near(cur, next))), b = log(simd_mul(inv, near(cur, prev)))
        return simd_mul(cur, exp((a + b) * -0.25))
    }
    let p1 = q1, p2 = near(q1, q2)
    let a1 = tangent(near(q1, q0), p1, p2), a2 = tangent(p1, p2, near(p2, q3))
    let outer = simd_slerp(p1, p2, t), inner = simd_slerp(a1, a2, t)
    return simd_slerp(outer, inner, 2 * t * (1 - t))
}

@inline(__always) func __SPScaledPose3DMakeLookAt(_ forward: Vector3D, _ scale: Double, _ up: Vector3D) -> ScaledPose3D {
    __SPScaledPose3DMakeWithVector(.zero, __SPRotation3DLook(forward.vector, up.vector), scale)
}

// The Swift-visible API that the SDK's C header gives the Spatial structs (swift_name'd C functions): declared here as
// public extensions so the interface's own extensions and the protocol conformances resolve.

extension Point3D {
    public func distance(to other: Point3D) -> Double { simd_distance(vector, other.vector) } // DOUBLE-ONLY
    public func rotation(to other: Point3D) -> Rotation3D { __SPVector3DRotationToVector(Vector3D(self), Vector3D(other)) } // DOUBLE-ONLY
    public func clamped(to rect: Rect3D) -> Point3D {
        __SPPoint3DMakeWithVector(simd_clamp(vector, rect.origin.vector, rect.origin.vector + rect.size.vector))
    }
    public func applying(_ transform: AffineTransform3D) -> Point3D { __SPPoint3DMakeWithVector(__SPAffineTransform3DApplyToPoint(transform, vector)) }
    public func applying(_ transform: ProjectiveTransform3D) -> Point3D { __SPPoint3DMakeWithVector(__SPProjectiveTransform3DApplyToPoint(transform, vector, 1)) }
    public func unapplying(_ transform: AffineTransform3D) -> Point3D {
        let inv = __SPAffineTransform3DInverted(transform)
        return applying(inv)
    }
    public func unapplying(_ transform: ProjectiveTransform3D) -> Point3D {
        let inv = __SPProjectiveTransform3DInverted(transform)
        return applying(inv)
    }
    public func translated(by offset: Vector3D) -> Point3D { __SPPoint3DMakeWithVector(vector + offset.vector) }
    public func rotated(by rotation: Rotation3D) -> Point3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Point3D { __SPPoint3DMakeWithVector(simd_act(quaternion, vector)) }
}

extension Size3D {
    public func applying(_ transform: AffineTransform3D) -> Size3D {
        __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPAffineTransform3DApplyToDirection(transform, $0) }.size
    }
    public func applying(_ transform: ProjectiveTransform3D) -> Size3D {
        __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPProjectiveTransform3DApplyToPoint(transform, $0, 0) }.size
    }
    public func rotated(by rotation: Rotation3D) -> Size3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Size3D {
        __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { simd_act(quaternion, $0) }.size
    }
    public func scaled(by size: Size3D) -> Size3D { __SPSize3DMakeWithVector(vector * size.vector) }
    public func uniformlyScaled(by scale: Double) -> Size3D { __SPSize3DMakeWithVector(vector * scale) }
    public func union(_ other: Size3D) -> Size3D { __SPSize3DMakeWithVector(simd_max(vector, other.vector)) }
    public func contains(_ other: Size3D) -> Bool { all(other.vector .<= vector) }
    public func contains(point: Point3D) -> Bool { all(point.vector .>= .zero) && all(point.vector .<= vector) }
}

extension Rect3D {
    public func applying(_ transform: AffineTransform3D) -> Rect3D { __SPRect3DBounds(self) { __SPAffineTransform3DApplyToPoint(transform, $0) } }
    public func applying(_ transform: ProjectiveTransform3D) -> Rect3D { __SPRect3DBounds(self) { __SPProjectiveTransform3DApplyToPoint(transform, $0, 1) } }
    public func translated(by offset: Vector3D) -> Rect3D { __SPRect3DMakeAtOriginWithVector(origin.vector + offset.vector, size.vector) }
    public func rotated(by rotation: Rotation3D) -> Rect3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Rect3D { __SPRect3DBounds(self) { simd_act(quaternion, $0) } }
    public func scaled(by size: Size3D) -> Rect3D { __SPRect3DScaleBy(self, size.width, size.height, size.depth) }
    public func uniformlyScaled(by scale: Double) -> Rect3D { __SPRect3DScaleBy(self, scale, scale, scale) }
    public func union(_ other: Rect3D) -> Rect3D {
        let lo = simd_min(origin.vector, other.origin.vector)
        let hi = simd_max(origin.vector + size.vector, other.origin.vector + other.size.vector)
        return __SPRect3DMakeAtOriginWithVector(lo, hi - lo)
    }
    public func contains(_ other: Rect3D) -> Bool {
        all(other.origin.vector .>= origin.vector) && all(other.origin.vector + other.size.vector .<= origin.vector + size.vector)
    }
    public func contains(point: Point3D) -> Bool { all(point.vector .>= origin.vector) && all(point.vector .<= origin.vector + size.vector) }
    public func inset(by amount: Size3D) -> Rect3D {
        __SPRect3DMakeAtOriginWithVector(origin.vector + amount.vector, size.vector - 2 * amount.vector)
    }
}

extension Ray3D {
    public func translated(by offset: Vector3D) -> Ray3D { Ray3D(origin: origin.translated(by: offset), direction: direction) }
}

extension AffineTransform3D {
    public init(_ matrix: simd_double4x3) { self.init(); self.matrix = matrix }
    public init(scale: Size3D) { self = __SPAffineTransform3DMake(scale, .zero, .zero) }
    public init(rotation: Rotation3D) { self = __SPAffineTransform3DMake(Size3D.one, rotation, .zero) }
    public init(translation: Vector3D) { self = __SPAffineTransform3DMake(Size3D.one, .zero, translation) }
    public var matrix4x4: simd_double4x4 { __SPAffineTransform3DMatrix4x4(matrix) }
    public static var identity: AffineTransform3D { __SPAffineTransform3DMake(Size3D.one, .zero, .zero) }
    public var isIdentity: Bool { __SPProjectiveTransform3DMatricesClose(matrix4x4, AffineTransform3D.identity.matrix4x4, 0) }
    public var isTranslation: Bool { __SPProjectiveTransform3DIsTranslation(matrix4x4) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { __SPProjectiveTransform3DIsRectilinear(matrix4x4) }
    public func concatenating(_ transform: AffineTransform3D) -> AffineTransform3D { __SPAffineTransform3DConcatenation(self, transform) }
    public func translated(by offset: Vector3D) -> AffineTransform3D { concatenating(AffineTransform3D(translation: offset)) }
    public func rotated(by rotation: Rotation3D) -> AffineTransform3D { concatenating(AffineTransform3D(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatd) -> AffineTransform3D { rotated(by: __SPRotation3DMakeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3D) -> AffineTransform3D { concatenating(AffineTransform3D(scale: size)) }
    public func uniformlyScaled(by scale: Double) -> AffineTransform3D { scaledBy(x: scale, y: scale, z: scale) }
}

extension ProjectiveTransform3D {
    public init(_ matrix: simd_double4x4) { self = __SPProjectiveTransform3DMakeWithMatrix(matrix) }
    public init(scale: Size3D) { self = __SPProjectiveTransform3DMake(scale, .zero, .zero) }
    public init(rotation: Rotation3D) { self = __SPProjectiveTransform3DMake(Size3D.one, rotation, .zero) }
    public init(translation: Vector3D) { self = __SPProjectiveTransform3DMake(Size3D.one, .zero, translation) }
    public static var identity: ProjectiveTransform3D { __SPProjectiveTransform3DMake(Size3D.one, .zero, .zero) }
    public var isIdentity: Bool { __SPProjectiveTransform3DMatricesClose(matrix, ProjectiveTransform3D.identity.matrix, 0) }
    public var isTranslation: Bool { __SPProjectiveTransform3DIsTranslation(matrix) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { __SPProjectiveTransform3DIsRectilinear(matrix) }
    public func concatenating(_ transform: ProjectiveTransform3D) -> ProjectiveTransform3D { __SPProjectiveTransform3DConcatenation(self, transform) }
    public func translated(by offset: Vector3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(translation: offset)) }
    public func rotated(by rotation: Rotation3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatd) -> ProjectiveTransform3D { rotated(by: __SPRotation3DMakeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(scale: size)) }
    public func uniformlyScaled(by scale: Double) -> ProjectiveTransform3D { scaledBy(x: scale, y: scale, z: scale) }
}

@inline(__always) func __SPProjectiveTransform3DIsTranslation(_ m: simd_double4x4) -> Bool {
    __SPProjectiveTransform3DMatricesClose(simd_double4x4(m.columns.0, m.columns.1, m.columns.2, simd_double4(0, 0, 0, 1)),
                                           simd_double4x4(diagonal: simd_double4(1, 1, 1, 1)), 0) && m.columns.3.w == 1
}
