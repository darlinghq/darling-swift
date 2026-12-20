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
