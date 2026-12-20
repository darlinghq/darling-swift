import Darwin
import simd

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
func __SPProjectiveTransform3DFloatGetScale(_ t: ProjectiveTransform3DFloat) -> Size3DFloat {
    if let d = __SPProjectiveTransform3DFloatDecompose(t.matrix) { return __SPSize3DFloatMakeWithVector(simd_abs(d.scale)) }
    return __SPSize3DFloatMakeWithVector(simd_float3(repeating: .nan))
}
@inline(__always) func __SPProjectiveTransform3DFloatScaleBy(_ t: ProjectiveTransform3DFloat, _ x: Float, _ y: Float, _ z: Float) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(t.matrix * simd_float4x4(diagonal: simd_float4(x, y, z, 1)))
}
func __SPProjectiveTransform3DFloatMakeShear(_ axis: Axis3D, _ f1: Float, _ f2: Float) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(__SPAffineTransform3DFloatMatrix4x4(__SPAffineTransform3DFloatMakeShear(axis, f1, f2).matrix))
}
@inline(__always) func __SPProjectiveTransform3DFloatConcatenation(_ a: ProjectiveTransform3DFloat, _ b: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(a.matrix * b.matrix)
}
@inline(__always) func __SPProjectiveTransform3DFloatShear(_ t: ProjectiveTransform3DFloat, _ axis: Axis3D, _ f1: Float, _ f2: Float) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatConcatenation(t, __SPProjectiveTransform3DFloatMakeShear(axis, f1, f2))
}
@inline(__always) func __SPProjectiveTransform3DFloatIsUniformOverDimensions(_ t: ProjectiveTransform3DFloat, _ axes: Axis3D) -> Bool { __SPProjectiveTransform3DFloatUniformScale(t.matrix, axes) }
func __SPProjectiveTransform3DFloatFlip(_ t: ProjectiveTransform3DFloat, _ axis: Axis3D) -> ProjectiveTransform3DFloat {
    __SPProjectiveTransform3DFloatMakeWithMatrix(simd_float4x4(diagonal: simd_float4(simd_float3(1, 1, 1) - 2 * __SPVector3DFloatAxisMask(axis), 1)) * t.matrix)
}
@inline(__always) func __SPProjectiveTransform3DFloatAlmostEqualToTransform(_ a: ProjectiveTransform3DFloat, _ b: ProjectiveTransform3DFloat, _ tolerance: Float) -> Bool {
    __SPProjectiveTransform3DFloatMatricesClose(a.matrix, b.matrix, tolerance)
}

// MARK: Apply a transform to vector, size
@inline(__always) func __SPVector3DFloatApplyAffineTransform(_ v: Vector3DFloat, _ t: AffineTransform3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(__SPAffineTransform3DFloatApplyToDirection(t, v.vector)) }
@inline(__always) func __SPVector3DFloatApplyProjectiveTransform(_ v: Vector3DFloat, _ t: ProjectiveTransform3DFloat) -> Vector3DFloat { __SPVector3DFloatMakeWithVector(__SPProjectiveTransform3DFloatApplyToPoint(t, v.vector, 0)) }
func __SPVector3DFloatUnapplyAffineTransform(_ v: Vector3DFloat, _ t: AffineTransform3DFloat) -> Vector3DFloat {
    let inv = __SPAffineTransform3DFloatInverted(t)
    return __SPVector3DFloatApplyAffineTransform(v, inv)
}
func __SPVector3DFloatUnapplyProjectiveTransform(_ v: Vector3DFloat, _ t: ProjectiveTransform3DFloat) -> Vector3DFloat {
    let inv = __SPProjectiveTransform3DFloatInverted(t)
    return __SPVector3DFloatApplyProjectiveTransform(v, inv)
}
func __SPSize3DFloatUnapplyAffineTransform(_ s: Size3DFloat, _ t: AffineTransform3DFloat) -> Size3DFloat {
    let inv = __SPAffineTransform3DFloatInverted(t)
    if !__SPAffineTransform3DFloatIsValid(inv) { return __SPSize3DFloatMakeWithVector(simd_float3(repeating: .nan)) }
    return __SPRect3DFloatUnapplyAffineTransform(__SPRect3DFloatMakeAtOriginWithVector(.zero, s.vector), t).size
}
func __SPSize3DFloatUnapplyProjectiveTransform(_ s: Size3DFloat, _ t: ProjectiveTransform3DFloat) -> Size3DFloat {
    let inv = __SPProjectiveTransform3DFloatInverted(t)
    if !__SPProjectiveTransform3DFloatIsValid(inv) { return __SPSize3DFloatMakeWithVector(simd_float3(repeating: .nan)) }
    return __SPRect3DFloatUnapplyProjectiveTransform(__SPRect3DFloatMakeAtOriginWithVector(.zero, s.vector), t).size
}

// MARK: Pose
// A pose is a rigid transform (rotation, then translation); a scaled pose adds a uniform scale applied first.
@inline(__always) func __SPPose3DFloatMakeWithVector(_ p: simd_float3, _ q: simd_quatf) -> Pose3DFloat {
    var r = Pose3DFloat(); r.position = __SPPoint3DFloatMakeWithVector(p); r.rotation = __SPRotation3DFloatMakeWithQuaternion(q); return r
}
@inline(__always) func __SPPose3DFloatMake(_ p: Point3DFloat, _ r: Rotation3DFloat) -> Pose3DFloat { __SPPose3DFloatMakeWithVector(p.vector, r.quaternion) }
/// The orientation facing `forward` (-Z in the pose's frame) with `up` as the vertical hint.
func __SPRotation3DFloatLook(_ forward: simd_float3, _ up: simd_float3) -> simd_quatf {
    let f = simd_normalize(forward)
    var r = simd_cross(f, up)
    if simd_length_squared(r) < 1e-24 { r = simd_cross(f, abs(f.y) < 0.9 ? simd_float3(0, 1, 0) : simd_float3(1, 0, 0)) }
    r = simd_normalize(r)
    let u = simd_cross(r, f)
    return simd_quaternion(simd_float3x3(r, u, -f))
}
@inline(__always) func __SPPose3DFloatMakeLookAt(_ forward: Vector3DFloat, _ up: Vector3DFloat) -> Pose3DFloat {
    __SPPose3DFloatMakeWithVector(.zero, __SPRotation3DFloatLook(forward.vector, up.vector))
}
@inline(__always) func __SPPose3DFloatMakeLookAt(_ position: Point3DFloat, _ target: Point3DFloat, _ up: Vector3DFloat) -> Pose3DFloat {
    __SPPose3DFloatMakeWithVector(position.vector, __SPRotation3DFloatLook(target.vector - position.vector, up.vector))
}
var __SPPose3DFloatIdentity: Pose3DFloat { __SPPose3DFloatMakeWithVector(.zero, simd_quatf(vector: simd_float4(0, 0, 0, 1))) }
@inline(__always) func __SPPose3DFloatGet4x4Matrix(_ p: Pose3DFloat) -> simd_float4x4 { __SPProjectiveTransform3DFloatCompose(simd_float3(repeating: 1), p.rotation.quaternion, p.position.vector) }
func __SPPose3DFloatMakeWith4x4Matrix(_ m: simd_float4x4) -> Pose3DFloat {
    if let d = __SPProjectiveTransform3DFloatDecompose(m), all(simd_abs(simd_abs(d.scale) - 1) .< simd_float3(repeating: 1e-6)), d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return __SPPose3DFloatMakeWithVector(d.translation, d.rotation)
    }
    return __SPPose3DFloatMakeWithVector(simd_float3(repeating: .nan), simd_quatf(vector: simd_float4(repeating: .nan)))
}
@inline(__always) func __SPPose3DFloatMakeWithAffineTransform(_ t: AffineTransform3DFloat) -> Pose3DFloat { __SPPose3DFloatMakeWith4x4Matrix(__SPAffineTransform3DFloatMatrix4x4(t.matrix)) }
@inline(__always) func __SPPose3DFloatMakeWithProjectiveTransform(_ t: ProjectiveTransform3DFloat) -> Pose3DFloat { __SPPose3DFloatMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPPose3DFloatIsValid(_ p: Pose3DFloat) -> Bool {
    let v = p.position.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && __SPRotation3DFloatIsValid(p.rotation)
}
@inline(__always) func __SPPose3DFloatEqualToPose(_ a: Pose3DFloat, _ b: Pose3DFloat) -> Bool { all(a.position.vector .== b.position.vector) && __SPRotation3DFloatEqualToRotation(a.rotation, b.rotation) }
@inline(__always) func __SPPose3DFloatAlmostEqualToPose(_ a: Pose3DFloat, _ b: Pose3DFloat, _ tolerance: Float) -> Bool {
    simd_length(a.position.vector - b.position.vector) <= tolerance && __SPRotation3DFloatAlmostEqualToRotation(a.rotation, b.rotation, tolerance)
}
@inline(__always) func __SPPose3DFloatIsIdentity(_ p: Pose3DFloat) -> Bool { __SPPose3DFloatEqualToPose(p, __SPPose3DFloatIdentity) }
func __SPPose3DFloatGetInverse(_ p: Pose3DFloat) -> Pose3DFloat {
    let qi = simd_inverse(p.rotation.quaternion)
    return __SPPose3DFloatMakeWithVector(simd_act(qi, -p.position.vector), qi)
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func __SPPose3DFloatConcatenation(_ a: Pose3DFloat, _ b: Pose3DFloat) -> Pose3DFloat {
    __SPPose3DFloatMakeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector), simd_mul(a.rotation.quaternion, b.rotation.quaternion))
}
@inline(__always) func __SPPose3DFloatTranslate(_ p: Pose3DFloat, _ v: Vector3DFloat) -> Pose3DFloat { __SPPose3DFloatMakeWithVector(p.position.vector + v.vector, p.rotation.quaternion) }
@inline(__always) func __SPPose3DFloatRotateByQuaternion(_ p: Pose3DFloat, _ q: simd_quatf) -> Pose3DFloat {
    __SPPose3DFloatMakeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion))
}
@inline(__always) func __SPPose3DFloatRotate(_ p: Pose3DFloat, _ r: Rotation3DFloat) -> Pose3DFloat { __SPPose3DFloatRotateByQuaternion(p, r.quaternion) }
func __SPPose3DFloatFlip(_ p: Pose3DFloat, _ axis: Axis3D) -> Pose3DFloat {
    // Mirror the position and the rotation (as a reflected frame) across the plane normal to the axis.
    let k = simd_float3(1, 1, 1) - 2 * __SPVector3DFloatAxisMask(axis)
    let r = simd_matrix3x3(p.rotation.quaternion)
    let m = simd_float3x3(simd_float3(k.x, 0, 0), simd_float3(0, k.y, 0), simd_float3(0, 0, k.z)) * r * simd_float3x3(simd_float3(k.x, 0, 0), simd_float3(0, k.y, 0), simd_float3(0, 0, k.z))
    return __SPPose3DFloatMakeWithVector(p.position.vector * k, simd_quaternion(m))
}

@inline(__always) func __SPScaledPose3DFloatMakeWithVector(_ p: simd_float3, _ q: simd_quatf, _ s: Float) -> ScaledPose3DFloat {
    var r = ScaledPose3DFloat(); r.position = __SPPoint3DFloatMakeWithVector(p); r.rotation = __SPRotation3DFloatMakeWithQuaternion(q); r.scale = s; return r
}
@inline(__always) func __SPScaledPose3DFloatMake(_ p: Point3DFloat, _ r: Rotation3DFloat, _ s: Float) -> ScaledPose3DFloat { __SPScaledPose3DFloatMakeWithVector(p.vector, r.quaternion, s) }
@inline(__always) func __SPScaledPose3DFloatMakeLookAt(_ position: Point3DFloat, _ target: Point3DFloat, _ s: Float, _ up: Vector3DFloat) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatMakeWithVector(position.vector, __SPRotation3DFloatLook(target.vector - position.vector, up.vector), s)
}
var __SPScaledPose3DFloatIdentity: ScaledPose3DFloat { __SPScaledPose3DFloatMakeWithVector(.zero, simd_quatf(vector: simd_float4(0, 0, 0, 1)), 1) }
@inline(__always) func __SPScaledPose3DFloatGet4x4Matrix(_ p: ScaledPose3DFloat) -> simd_float4x4 {
    __SPProjectiveTransform3DFloatCompose(simd_float3(repeating: p.scale), p.rotation.quaternion, p.position.vector)
}
func __SPScaledPose3DFloatMakeWith4x4Matrix(_ m: simd_float4x4) -> ScaledPose3DFloat {
    if let d = __SPProjectiveTransform3DFloatDecompose(m), abs(abs(d.scale.x) - abs(d.scale.y)) < 1e-6 * abs(d.scale.x), abs(abs(d.scale.x) - abs(d.scale.z)) < 1e-6 * abs(d.scale.x),
       d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return __SPScaledPose3DFloatMakeWithVector(d.translation, d.rotation, d.scale.x)
    }
    return __SPScaledPose3DFloatMakeWithVector(simd_float3(repeating: .nan), simd_quatf(vector: simd_float4(repeating: .nan)), .nan)
}
@inline(__always) func __SPScaledPose3DFloatMakeWithAffineTransform(_ t: AffineTransform3DFloat) -> ScaledPose3DFloat { __SPScaledPose3DFloatMakeWith4x4Matrix(__SPAffineTransform3DFloatMatrix4x4(t.matrix)) }
@inline(__always) func __SPScaledPose3DFloatMakeWithProjectiveTransform(_ t: ProjectiveTransform3DFloat) -> ScaledPose3DFloat { __SPScaledPose3DFloatMakeWith4x4Matrix(t.matrix) }
@inline(__always) func __SPScaledPose3DFloatIsValid(_ p: ScaledPose3DFloat) -> Bool {
    __SPPose3DFloatIsValid(__SPPose3DFloatMake(p.position, p.rotation)) && p.scale.isFinite && p.scale > 0
}
@inline(__always) func __SPScaledPose3DFloatEqualToPose(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat) -> Bool {
    __SPPose3DFloatEqualToPose(__SPPose3DFloatMake(a.position, a.rotation), __SPPose3DFloatMake(b.position, b.rotation)) && a.scale == b.scale
}
@inline(__always) func __SPScaledPose3DFloatAlmostEqualToPose(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat, _ tolerance: Float) -> Bool {
    __SPPose3DFloatAlmostEqualToPose(__SPPose3DFloatMake(a.position, a.rotation), __SPPose3DFloatMake(b.position, b.rotation), tolerance) && abs(a.scale - b.scale) <= tolerance
}
@inline(__always) func __SPScaledPose3DFloatIsIdentity(_ p: ScaledPose3DFloat) -> Bool { __SPScaledPose3DFloatEqualToPose(p, __SPScaledPose3DFloatIdentity) }
func __SPScaledPose3DFloatGetInverse(_ p: ScaledPose3DFloat) -> ScaledPose3DFloat {
    let qi = simd_inverse(p.rotation.quaternion)
    return __SPScaledPose3DFloatMakeWithVector(simd_act(qi, -p.position.vector) / p.scale, qi, 1 / p.scale)
}
/// Matrix order a * b: `b` is expressed in the frame of `a`.
@inline(__always) func __SPScaledPose3DFloatConcatenation(_ a: ScaledPose3DFloat, _ b: ScaledPose3DFloat) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatMakeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector * a.scale),
                                   simd_mul(a.rotation.quaternion, b.rotation.quaternion), a.scale * b.scale)
}
@inline(__always) func __SPScaledPose3DFloatConcatenation(_ a: ScaledPose3DFloat, _ b: Pose3DFloat) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatConcatenation(a, __SPScaledPose3DFloatMakeWithVector(b.position.vector, b.rotation.quaternion, 1))
}
@inline(__always) func __SPScaledPose3DFloatConcatenation(_ a: Pose3DFloat, _ b: ScaledPose3DFloat) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatConcatenation(__SPScaledPose3DFloatMakeWithVector(a.position.vector, a.rotation.quaternion, 1), b)
}
@inline(__always) func __SPScaledPose3DFloatTranslate(_ p: ScaledPose3DFloat, _ v: Vector3DFloat) -> ScaledPose3DFloat { __SPScaledPose3DFloatMakeWithVector(p.position.vector + v.vector, p.rotation.quaternion, p.scale) }
@inline(__always) func __SPScaledPose3DFloatRotateByQuaternion(_ p: ScaledPose3DFloat, _ q: simd_quatf) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatMakeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion), p.scale)
}
@inline(__always) func __SPScaledPose3DFloatRotate(_ p: ScaledPose3DFloat, _ r: Rotation3DFloat) -> ScaledPose3DFloat { __SPScaledPose3DFloatRotateByQuaternion(p, r.quaternion) }
func __SPScaledPose3DFloatFlip(_ p: ScaledPose3DFloat, _ axis: Axis3D) -> ScaledPose3DFloat {
    let f = __SPPose3DFloatFlip(__SPPose3DFloatMake(p.position, p.rotation), axis)
    return __SPScaledPose3DFloatMakeWithVector(f.position.vector, f.rotation.quaternion, p.scale)
}

// MARK: Pose application
@inline(__always) func __SPPose3DFloatApplyToDirection(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v) }
@inline(__always) func __SPPose3DFloatUnapplyToDirection(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v) }
@inline(__always) func __SPPose3DFloatApplyToPoint(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v) + p.position.vector }
@inline(__always) func __SPPose3DFloatUnapplyToPoint(_ p: Pose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) }
@inline(__always) func __SPScaledPose3DFloatApplyToDirection(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v * p.scale) }
@inline(__always) func __SPScaledPose3DFloatUnapplyToDirection(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v) / p.scale }
@inline(__always) func __SPScaledPose3DFloatApplyToPoint(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(p.rotation.quaternion, v * p.scale) + p.position.vector }
@inline(__always) func __SPScaledPose3DFloatUnapplyToPoint(_ p: ScaledPose3DFloat, _ v: simd_float3) -> simd_float3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) / p.scale }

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
extension simd_float4x3 {
    init(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3, _ c3: simd_float3) { self.init(columns: (c0, c1, c2, c3)) }
    init(_ c: [simd_float3]) { self.init(columns: (c[0], c[1], c[2], c[3])) }
    static func == (a: simd_float4x3, b: simd_float4x3) -> Bool { all(a.columns.0 .== b.columns.0) && all(a.columns.1 .== b.columns.1) && all(a.columns.2 .== b.columns.2) && all(a.columns.3 .== b.columns.3) }
}
extension simd_float3x3 {
    init(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) { self.init(columns: (c0, c1, c2)) }
    var transpose: simd_float3x3 { simd_transpose(self) }
    static func * (a: simd_float3x3, b: simd_float3x3) -> simd_float3x3 { simd_mul(a, b) }
}
extension simd_quatf {
    var real: Float { vector.w }
    var imag: simd_float3 { simd_float3(vector.x, vector.y, vector.z) }
    static func * (a: simd_quatf, b: simd_quatf) -> simd_quatf { simd_mul(a, b) }
}
extension simd_float4 {
    init(_ v: simd_float3, _ w: Float) { self.init(v.x, v.y, v.z, w) }
}
extension simd_float3 {
    init(_ v: simd_float4) { self.init(v.x, v.y, v.z) }
}

/// Catmull-Rom style spline through q1 and q2 (squad with tangents from the neighbours).
func __SPRotation3DFloatSpline(_ q0: simd_quatf, _ q1: simd_quatf, _ q2: simd_quatf, _ q3: simd_quatf, _ t: Float) -> simd_quatf {
    func log(_ q: simd_quatf) -> simd_float3 {
        let v = q.imag, s = simd_length(v)
        return s < 1e-15 ? .zero : v * (atan2(s, q.real) / s)
    }
    func exp(_ v: simd_float3) -> simd_quatf {
        let a = simd_length(v)
        if a < 1e-15 { return simd_quatf(vector: simd_float4(0, 0, 0, 1)) }
        let s = sin(a) / a
        return simd_quatf(vector: simd_float4(v.x * s, v.y * s, v.z * s, cos(a)))
    }
    func near(_ a: simd_quatf, _ b: simd_quatf) -> simd_quatf { simd_dot(a.vector, b.vector) < 0 ? simd_quatf(vector: -b.vector) : b }
    func tangent(_ prev: simd_quatf, _ cur: simd_quatf, _ next: simd_quatf) -> simd_quatf {
        let inv = simd_inverse(cur)
        let a = log(simd_mul(inv, near(cur, next))), b = log(simd_mul(inv, near(cur, prev)))
        return simd_mul(cur, exp((a + b) * -0.25))
    }
    let p1 = q1, p2 = near(q1, q2)
    let a1 = tangent(near(q1, q0), p1, p2), a2 = tangent(p1, p2, near(p2, q3))
    let outer = simd_slerp(p1, p2, t), inner = simd_slerp(a1, a2, t)
    return simd_slerp(outer, inner, 2 * t * (1 - t))
}

@inline(__always) func __SPScaledPose3DFloatMakeLookAt(_ forward: Vector3DFloat, _ scale: Float, _ up: Vector3DFloat) -> ScaledPose3DFloat {
    __SPScaledPose3DFloatMakeWithVector(.zero, __SPRotation3DFloatLook(forward.vector, up.vector), scale)
}

// The Swift-visible API that the SDK's C header gives the Spatial structs (swift_name'd C functions): declared here as
// public extensions so the interface's own extensions and the protocol conformances resolve.

extension Point3DFloat {
    public func clamped(to rect: Rect3DFloat) -> Point3DFloat {
        __SPPoint3DFloatMakeWithVector(simd_clamp(vector, rect.origin.vector, rect.origin.vector + rect.size.vector))
    }
    public func applying(_ transform: AffineTransform3DFloat) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(__SPAffineTransform3DFloatApplyToPoint(transform, vector)) }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(__SPProjectiveTransform3DFloatApplyToPoint(transform, vector, 1)) }
    public func unapplying(_ transform: AffineTransform3DFloat) -> Point3DFloat {
        let inv = __SPAffineTransform3DFloatInverted(transform)
        return applying(inv)
    }
    public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat {
        let inv = __SPProjectiveTransform3DFloatInverted(transform)
        return applying(inv)
    }
    public func translated(by offset: Vector3DFloat) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(vector + offset.vector) }
    public func rotated(by rotation: Rotation3DFloat) -> Point3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Point3DFloat { __SPPoint3DFloatMakeWithVector(simd_act(quaternion, vector)) }
}

extension Size3DFloat {
    public func applying(_ transform: AffineTransform3DFloat) -> Size3DFloat {
        __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPAffineTransform3DFloatApplyToDirection(transform, $0) }.size
    }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Size3DFloat {
        __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPProjectiveTransform3DFloatApplyToPoint(transform, $0, 0) }.size
    }
    public func rotated(by rotation: Rotation3DFloat) -> Size3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Size3DFloat {
        __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { simd_act(quaternion, $0) }.size
    }
    public func scaled(by size: Size3DFloat) -> Size3DFloat { __SPSize3DFloatMakeWithVector(vector * size.vector) }
    public func uniformlyScaled(by scale: Float) -> Size3DFloat { __SPSize3DFloatMakeWithVector(vector * scale) }
    public func union(_ other: Size3DFloat) -> Size3DFloat { __SPSize3DFloatMakeWithVector(simd_max(vector, other.vector)) }
    public func contains(_ other: Size3DFloat) -> Bool { all(other.vector .<= vector) }
    public func contains(point: Point3DFloat) -> Bool { all(point.vector .>= .zero) && all(point.vector .<= vector) }
}

extension Rect3DFloat {
    public func applying(_ transform: AffineTransform3DFloat) -> Rect3DFloat { __SPRect3DFloatBounds(self) { __SPAffineTransform3DFloatApplyToPoint(transform, $0) } }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Rect3DFloat { __SPRect3DFloatBounds(self) { __SPProjectiveTransform3DFloatApplyToPoint(transform, $0, 1) } }
    public func translated(by offset: Vector3DFloat) -> Rect3DFloat { __SPRect3DFloatMakeAtOriginWithVector(origin.vector + offset.vector, size.vector) }
    public func rotated(by rotation: Rotation3DFloat) -> Rect3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Rect3DFloat { __SPRect3DFloatBounds(self) { simd_act(quaternion, $0) } }
    public func scaled(by size: Size3DFloat) -> Rect3DFloat { __SPRect3DFloatScaleBy(self, size.width, size.height, size.depth) }
    public func uniformlyScaled(by scale: Float) -> Rect3DFloat { __SPRect3DFloatScaleBy(self, scale, scale, scale) }
    public func union(_ other: Rect3DFloat) -> Rect3DFloat {
        let lo = simd_min(origin.vector, other.origin.vector)
        let hi = simd_max(origin.vector + size.vector, other.origin.vector + other.size.vector)
        return __SPRect3DFloatMakeAtOriginWithVector(lo, hi - lo)
    }
    public func contains(_ other: Rect3DFloat) -> Bool {
        all(other.origin.vector .>= origin.vector) && all(other.origin.vector + other.size.vector .<= origin.vector + size.vector)
    }
    public func contains(point: Point3DFloat) -> Bool { all(point.vector .>= origin.vector) && all(point.vector .<= origin.vector + size.vector) }
    public func inset(by amount: Size3DFloat) -> Rect3DFloat {
        __SPRect3DFloatMakeAtOriginWithVector(origin.vector + amount.vector, size.vector - 2 * amount.vector)
    }
}

extension Ray3DFloat {
    public func translated(by offset: Vector3DFloat) -> Ray3DFloat { Ray3DFloat(origin: origin.translated(by: offset), direction: direction) }
}

extension AffineTransform3DFloat {
    public init(_ matrix: simd_float4x3) { self.init(); self.matrix = matrix }
    public init(scale: Size3DFloat) { self = __SPAffineTransform3DFloatMake(scale, .zero, .zero) }
    public init(rotation: Rotation3DFloat) { self = __SPAffineTransform3DFloatMake(Size3DFloat.one, rotation, .zero) }
    public init(translation: Vector3DFloat) { self = __SPAffineTransform3DFloatMake(Size3DFloat.one, .zero, translation) }
    public var matrix4x4: simd_float4x4 { __SPAffineTransform3DFloatMatrix4x4(matrix) }
    public static var identity: AffineTransform3DFloat { __SPAffineTransform3DFloatMake(Size3DFloat.one, .zero, .zero) }
    public var isIdentity: Bool { __SPProjectiveTransform3DFloatMatricesClose(matrix4x4, AffineTransform3DFloat.identity.matrix4x4, 0) }
    public var isTranslation: Bool { __SPProjectiveTransform3DFloatIsTranslation(matrix4x4) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { __SPProjectiveTransform3DFloatIsRectilinear(matrix4x4) }
    public func concatenating(_ transform: AffineTransform3DFloat) -> AffineTransform3DFloat { __SPAffineTransform3DFloatConcatenation(self, transform) }
    public func translated(by offset: Vector3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(translation: offset)) }
    public func rotated(by rotation: Rotation3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatf) -> AffineTransform3DFloat { rotated(by: __SPRotation3DFloatMakeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(scale: size)) }
    public func uniformlyScaled(by scale: Float) -> AffineTransform3DFloat { scaledBy(x: scale, y: scale, z: scale) }
}

extension ProjectiveTransform3DFloat {
    public init(_ matrix: simd_float4x4) { self = __SPProjectiveTransform3DFloatMakeWithMatrix(matrix) }
    public init(scale: Size3DFloat) { self = __SPProjectiveTransform3DFloatMake(scale, .zero, .zero) }
    public init(rotation: Rotation3DFloat) { self = __SPProjectiveTransform3DFloatMake(Size3DFloat.one, rotation, .zero) }
    public init(translation: Vector3DFloat) { self = __SPProjectiveTransform3DFloatMake(Size3DFloat.one, .zero, translation) }
    public static var identity: ProjectiveTransform3DFloat { __SPProjectiveTransform3DFloatMake(Size3DFloat.one, .zero, .zero) }
    public var isIdentity: Bool { __SPProjectiveTransform3DFloatMatricesClose(matrix, ProjectiveTransform3DFloat.identity.matrix, 0) }
    public var isTranslation: Bool { __SPProjectiveTransform3DFloatIsTranslation(matrix) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { __SPProjectiveTransform3DFloatIsRectilinear(matrix) }
    public func concatenating(_ transform: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat { __SPProjectiveTransform3DFloatConcatenation(self, transform) }
    public func translated(by offset: Vector3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(translation: offset)) }
    public func rotated(by rotation: Rotation3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatf) -> ProjectiveTransform3DFloat { rotated(by: __SPRotation3DFloatMakeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(scale: size)) }
    public func uniformlyScaled(by scale: Float) -> ProjectiveTransform3DFloat { scaledBy(x: scale, y: scale, z: scale) }
}

@inline(__always) func __SPProjectiveTransform3DFloatIsTranslation(_ m: simd_float4x4) -> Bool {
    __SPProjectiveTransform3DFloatMatricesClose(simd_float4x4(m.columns.0, m.columns.1, m.columns.2, simd_float4(0, 0, 0, 1)),
                                           simd_float4x4(diagonal: simd_float4(1, 1, 1, 1)), 0) && m.columns.3.w == 1
}
