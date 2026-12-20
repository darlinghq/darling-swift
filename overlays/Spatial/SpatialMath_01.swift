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
@inline(__always) func spProjectiveTransform3D_make(_ scale: Size3D, _ rotation: Rotation3D, _ translation: Vector3D) -> ProjectiveTransform3D {
    spProjectiveTransform3D_makeWithMatrix(spProjectiveTransform3D_compose(scale.vector, rotation.quaternion, translation.vector))
}
@inline(__always) func spProjectiveTransform3D_makeWithPose(_ p: Pose3D) -> ProjectiveTransform3D { spProjectiveTransform3D_makeWithMatrix(spPose3D_get4x4Matrix(p)) }
@inline(__always) func spProjectiveTransform3D_makeWithScaledPose(_ p: ScaledPose3D) -> ProjectiveTransform3D { spProjectiveTransform3D_makeWithMatrix(spScaledPose3D_get4x4Matrix(p)) }
@inline(__always) func spProjectiveTransform3D_isValid(_ t: ProjectiveTransform3D) -> Bool { spProjectiveTransform3D_matrixIsFinite(t.matrix) }
func spProjectiveTransform3D_inverted(_ t: ProjectiveTransform3D) -> ProjectiveTransform3D {
    if spProjectiveTransform3D_matrixIsFinite(t.matrix), abs(simd_determinant(t.matrix)) > 0 { return spProjectiveTransform3D_makeWithMatrix(simd_inverse(t.matrix)) }
    return spProjectiveTransform3D_makeWithMatrix(spProjectiveTransform3D_invalidMatrix())
}
@inline(__always) func spProjectiveTransform3D_getTranslation(_ t: ProjectiveTransform3D) -> Vector3D {
    let c = t.matrix.columns.3
    return spVector3D_make(c.x, c.y, c.z)
}
@inline(__always) func spProjectiveTransform3D_setTranslation(_ t: inout ProjectiveTransform3D, _ v: Vector3D) {
    t.matrix.columns.3 = simd_double4(v.vector, t.matrix.columns.3.w)
}
func spProjectiveTransform3D_getRotation(_ t: ProjectiveTransform3D) -> Rotation3D {
    if let d = spProjectiveTransform3D_decompose(t.matrix) { return spRotation3D_makeWithQuaternion(d.rotation) }
    return spRotation3D_makeWithQuaternion(simd_quatd(vector: simd_double4(repeating: .nan)))
}
func spProjectiveTransform3D_getScale(_ t: ProjectiveTransform3D) -> Size3D {
    if let d = spProjectiveTransform3D_decompose(t.matrix) { return spSize3D_makeWithVector(simd_abs(d.scale)) }
    return spSize3D_makeWithVector(simd_double3(repeating: .nan))
}
@inline(__always) func spProjectiveTransform3D_scaleBy(_ t: ProjectiveTransform3D, _ x: Double, _ y: Double, _ z: Double) -> ProjectiveTransform3D {
    spProjectiveTransform3D_makeWithMatrix(t.matrix * simd_double4x4(diagonal: simd_double4(x, y, z, 1)))
}
func spProjectiveTransform3D_makeShear(_ axis: Axis3D, _ f1: Double, _ f2: Double) -> ProjectiveTransform3D {
    spProjectiveTransform3D_makeWithMatrix(spAffineTransform3D_matrix4x4(spAffineTransform3D_makeShear(axis, f1, f2).matrix))
}
@inline(__always) func spProjectiveTransform3D_concatenation(_ a: ProjectiveTransform3D, _ b: ProjectiveTransform3D) -> ProjectiveTransform3D {
    spProjectiveTransform3D_makeWithMatrix(a.matrix * b.matrix)
}
@inline(__always) func spProjectiveTransform3D_shear(_ t: ProjectiveTransform3D, _ axis: Axis3D, _ f1: Double, _ f2: Double) -> ProjectiveTransform3D {
    spProjectiveTransform3D_concatenation(t, spProjectiveTransform3D_makeShear(axis, f1, f2))
}
@inline(__always) func spProjectiveTransform3D_isUniformOverDimensions(_ t: ProjectiveTransform3D, _ axes: Axis3D) -> Bool { spProjectiveTransform3D_uniformScale(t.matrix, axes) }
func spProjectiveTransform3D_flip(_ t: ProjectiveTransform3D, _ axis: Axis3D) -> ProjectiveTransform3D {
    spProjectiveTransform3D_makeWithMatrix(simd_double4x4(diagonal: simd_double4(simd_double3(1, 1, 1) - 2 * spVector3D_axisMask(axis), 1)) * t.matrix)
}
@inline(__always) func spProjectiveTransform3D_almostEqualToTransform(_ a: ProjectiveTransform3D, _ b: ProjectiveTransform3D, _ tolerance: Double) -> Bool {
    spProjectiveTransform3D_matricesClose(a.matrix, b.matrix, tolerance)
}

// MARK: Apply a transform to vector, size
@inline(__always) func spVector3D_applyAffineTransform(_ v: Vector3D, _ t: AffineTransform3D) -> Vector3D { spVector3D_makeWithVector(spAffineTransform3D_applyToDirection(t, v.vector)) }
@inline(__always) func spVector3D_applyProjectiveTransform(_ v: Vector3D, _ t: ProjectiveTransform3D) -> Vector3D { spVector3D_makeWithVector(spProjectiveTransform3D_applyToPoint(t, v.vector, 0)) }
func spVector3D_unapplyAffineTransform(_ v: Vector3D, _ t: AffineTransform3D) -> Vector3D {
    let inv = spAffineTransform3D_inverted(t)
    return spVector3D_applyAffineTransform(v, inv)
}
func spVector3D_unapplyProjectiveTransform(_ v: Vector3D, _ t: ProjectiveTransform3D) -> Vector3D {
    let inv = spProjectiveTransform3D_inverted(t)
    return spVector3D_applyProjectiveTransform(v, inv)
}
func spSize3D_unapplyAffineTransform(_ s: Size3D, _ t: AffineTransform3D) -> Size3D {
    let inv = spAffineTransform3D_inverted(t)
    if !spAffineTransform3D_isValid(inv) { return spSize3D_makeWithVector(simd_double3(repeating: .nan)) }
    return spRect3D_unapplyAffineTransform(spRect3D_makeAtOriginWithVector(.zero, s.vector), t).size
}
func spSize3D_unapplyProjectiveTransform(_ s: Size3D, _ t: ProjectiveTransform3D) -> Size3D {
    let inv = spProjectiveTransform3D_inverted(t)
    if !spProjectiveTransform3D_isValid(inv) { return spSize3D_makeWithVector(simd_double3(repeating: .nan)) }
    return spRect3D_unapplyProjectiveTransform(spRect3D_makeAtOriginWithVector(.zero, s.vector), t).size
}

// MARK: Pose
// A pose is a rigid transform (rotation, then translation); a scaled pose adds a uniform scale applied first.
@inline(__always) func spPose3D_makeWithVector(_ p: simd_double3, _ q: simd_quatd) -> Pose3D {
    var r = Pose3D(); r.position = spPoint3D_makeWithVector(p); r.rotation = spRotation3D_makeWithQuaternion(q); return r
}
@inline(__always) func spPose3D_make(_ p: Point3D, _ r: Rotation3D) -> Pose3D { spPose3D_makeWithVector(p.vector, r.quaternion) }
/// Rotation taking the +Z basis to `forward`, with `up` fixing the roll. A forward parallel to `up` yields NaN (X127).
func spRotation3D_look(_ forward: simd_double3, _ up: simd_double3) -> simd_quatd {
    let zAxis = simd_normalize(forward)
    let xAxis = simd_normalize(simd_cross(up, zAxis))
    let yAxis = simd_cross(zAxis, xAxis)
    return simd_quaternion(simd_double3x3(xAxis, yAxis, zAxis))
}
@inline(__always) func spPose3D_makeLookAt(_ forward: Vector3D, _ up: Vector3D) -> Pose3D {
    spPose3D_makeWithVector(.zero, spRotation3D_look(forward.vector, up.vector))
}
@inline(__always) func spPose3D_makeLookAt(_ position: Point3D, _ target: Point3D, _ up: Vector3D) -> Pose3D {
    spPose3D_makeWithVector(position.vector, spRotation3D_look(target.vector - position.vector, up.vector))
}
var spPose3D_identity: Pose3D { spPose3D_makeWithVector(.zero, simd_quatd(vector: simd_double4(0, 0, 0, 1))) }
@inline(__always) func spPose3D_get4x4Matrix(_ p: Pose3D) -> simd_double4x4 { spProjectiveTransform3D_compose(simd_double3(repeating: 1), p.rotation.quaternion, p.position.vector) }
func spPose3D_makeWith4x4Matrix(_ m: simd_double4x4) -> Pose3D {
    if let d = spProjectiveTransform3D_decompose(m), all(simd_abs(simd_abs(d.scale) - 1) .< simd_double3(repeating: 1e-6)), d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return spPose3D_makeWithVector(d.translation, d.rotation)
    }
    return spPose3D_makeWithVector(simd_double3(repeating: .nan), simd_quatd(vector: simd_double4(repeating: .nan)))
}
@inline(__always) func spPose3D_makeWithAffineTransform(_ t: AffineTransform3D) -> Pose3D { spPose3D_makeWith4x4Matrix(spAffineTransform3D_matrix4x4(t.matrix)) }
@inline(__always) func spPose3D_makeWithProjectiveTransform(_ t: ProjectiveTransform3D) -> Pose3D { spPose3D_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spPose3D_isValid(_ p: Pose3D) -> Bool {
    let v = p.position.vector
    return v.x.isFinite && v.y.isFinite && v.z.isFinite && spRotation3D_isValid(p.rotation)
}
@inline(__always) func spPose3D_equalToPose(_ a: Pose3D, _ b: Pose3D) -> Bool { all(a.position.vector .== b.position.vector) && spRotation3D_equalToRotation(a.rotation, b.rotation) }
@inline(__always) func spPose3D_almostEqualToPose(_ a: Pose3D, _ b: Pose3D, _ tolerance: Double) -> Bool {
    simd_length(a.position.vector - b.position.vector) <= tolerance && spRotation3D_almostEqualToRotation(a.rotation, b.rotation, tolerance)
}
@inline(__always) func spPose3D_isIdentity(_ p: Pose3D) -> Bool { spPose3D_equalToPose(p, spPose3D_identity) }
func spPose3D_getInverse(_ p: Pose3D) -> Pose3D {
    let qi = simd_inverse(p.rotation.quaternion)
    return spPose3D_makeWithVector(simd_act(qi, -p.position.vector), qi)
}
/// Matrix order a * b: `b` is applied first.
@inline(__always) func spPose3D_concatenation(_ a: Pose3D, _ b: Pose3D) -> Pose3D {
    spPose3D_makeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector), simd_mul(a.rotation.quaternion, b.rotation.quaternion))
}
@inline(__always) func spPose3D_translate(_ p: Pose3D, _ v: Vector3D) -> Pose3D { spPose3D_makeWithVector(p.position.vector + v.vector, p.rotation.quaternion) }
@inline(__always) func spPose3D_rotateByQuaternion(_ p: Pose3D, _ q: simd_quatd) -> Pose3D {
    spPose3D_makeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion))
}
@inline(__always) func spPose3D_rotate(_ p: Pose3D, _ r: Rotation3D) -> Pose3D { spPose3D_rotateByQuaternion(p, r.quaternion) }
func spPose3D_flip(_ p: Pose3D, _ axis: Axis3D) -> Pose3D {
    // Mirror the position and the rotation (as a reflected frame) across the plane normal to the axis.
    let k = simd_double3(1, 1, 1) - 2 * spVector3D_axisMask(axis)
    let r = simd_matrix3x3(p.rotation.quaternion)
    let m = simd_double3x3(simd_double3(k.x, 0, 0), simd_double3(0, k.y, 0), simd_double3(0, 0, k.z)) * r * simd_double3x3(simd_double3(k.x, 0, 0), simd_double3(0, k.y, 0), simd_double3(0, 0, k.z))
    return spPose3D_makeWithVector(p.position.vector * k, simd_quaternion(m))
}

@inline(__always) func spScaledPose3D_makeWithVector(_ p: simd_double3, _ q: simd_quatd, _ s: Double) -> ScaledPose3D {
    var r = ScaledPose3D(); r.position = spPoint3D_makeWithVector(p); r.rotation = spRotation3D_makeWithQuaternion(q); r.scale = s; return r
}
@inline(__always) func spScaledPose3D_make(_ p: Point3D, _ r: Rotation3D, _ s: Double) -> ScaledPose3D { spScaledPose3D_makeWithVector(p.vector, r.quaternion, s) }
@inline(__always) func spScaledPose3D_makeLookAt(_ position: Point3D, _ target: Point3D, _ s: Double, _ up: Vector3D) -> ScaledPose3D {
    spScaledPose3D_makeWithVector(position.vector, spRotation3D_look(target.vector - position.vector, up.vector), s)
}
var spScaledPose3D_identity: ScaledPose3D { spScaledPose3D_makeWithVector(.zero, simd_quatd(vector: simd_double4(0, 0, 0, 1)), 1) }
@inline(__always) func spScaledPose3D_get4x4Matrix(_ p: ScaledPose3D) -> simd_double4x4 {
    spProjectiveTransform3D_compose(simd_double3(repeating: p.scale), p.rotation.quaternion, p.position.vector)
}
func spScaledPose3D_makeWith4x4Matrix(_ m: simd_double4x4) -> ScaledPose3D {
    if let d = spProjectiveTransform3D_decompose(m), abs(abs(d.scale.x) - abs(d.scale.y)) < 1e-6 * abs(d.scale.x), abs(abs(d.scale.x) - abs(d.scale.z)) < 1e-6 * abs(d.scale.x),
       d.scale.x > 0, d.scale.y > 0, d.scale.z > 0, m.columns.0.w == 0, m.columns.1.w == 0, m.columns.2.w == 0, m.columns.3.w == 1 {
        return spScaledPose3D_makeWithVector(d.translation, d.rotation, d.scale.x)
    }
    return spScaledPose3D_makeWithVector(simd_double3(repeating: .nan), simd_quatd(vector: simd_double4(repeating: .nan)), .nan)
}
@inline(__always) func spScaledPose3D_makeWithAffineTransform(_ t: AffineTransform3D) -> ScaledPose3D { spScaledPose3D_makeWith4x4Matrix(spAffineTransform3D_matrix4x4(t.matrix)) }
@inline(__always) func spScaledPose3D_makeWithProjectiveTransform(_ t: ProjectiveTransform3D) -> ScaledPose3D { spScaledPose3D_makeWith4x4Matrix(t.matrix) }
@inline(__always) func spScaledPose3D_isValid(_ p: ScaledPose3D) -> Bool {
    spPose3D_isValid(spPose3D_make(p.position, p.rotation)) && p.scale.isFinite && p.scale > 0
}
@inline(__always) func spScaledPose3D_equalToPose(_ a: ScaledPose3D, _ b: ScaledPose3D) -> Bool {
    spPose3D_equalToPose(spPose3D_make(a.position, a.rotation), spPose3D_make(b.position, b.rotation)) && a.scale == b.scale
}
@inline(__always) func spScaledPose3D_almostEqualToPose(_ a: ScaledPose3D, _ b: ScaledPose3D, _ tolerance: Double) -> Bool {
    spPose3D_almostEqualToPose(spPose3D_make(a.position, a.rotation), spPose3D_make(b.position, b.rotation), tolerance) && abs(a.scale - b.scale) <= tolerance
}
@inline(__always) func spScaledPose3D_isIdentity(_ p: ScaledPose3D) -> Bool { spScaledPose3D_equalToPose(p, spScaledPose3D_identity) }
func spScaledPose3D_getInverse(_ p: ScaledPose3D) -> ScaledPose3D {
    let qi = simd_inverse(p.rotation.quaternion)
    return spScaledPose3D_makeWithVector(simd_act(qi, -p.position.vector) / p.scale, qi, 1 / p.scale)
}
/// Matrix order a * b: `b` is expressed in the frame of `a`.
@inline(__always) func spScaledPose3D_concatenation(_ a: ScaledPose3D, _ b: ScaledPose3D) -> ScaledPose3D {
    spScaledPose3D_makeWithVector(a.position.vector + simd_act(a.rotation.quaternion, b.position.vector * a.scale),
                                   simd_mul(a.rotation.quaternion, b.rotation.quaternion), a.scale * b.scale)
}
@inline(__always) func spScaledPose3D_concatenation(_ a: ScaledPose3D, _ b: Pose3D) -> ScaledPose3D {
    spScaledPose3D_concatenation(a, spScaledPose3D_makeWithVector(b.position.vector, b.rotation.quaternion, 1))
}
@inline(__always) func spScaledPose3D_concatenation(_ a: Pose3D, _ b: ScaledPose3D) -> ScaledPose3D {
    spScaledPose3D_concatenation(spScaledPose3D_makeWithVector(a.position.vector, a.rotation.quaternion, 1), b)
}
@inline(__always) func spScaledPose3D_translate(_ p: ScaledPose3D, _ v: Vector3D) -> ScaledPose3D { spScaledPose3D_makeWithVector(p.position.vector + v.vector, p.rotation.quaternion, p.scale) }
@inline(__always) func spScaledPose3D_rotateByQuaternion(_ p: ScaledPose3D, _ q: simd_quatd) -> ScaledPose3D {
    spScaledPose3D_makeWithVector(p.position.vector, simd_mul(q, p.rotation.quaternion), p.scale)
}
@inline(__always) func spScaledPose3D_rotate(_ p: ScaledPose3D, _ r: Rotation3D) -> ScaledPose3D { spScaledPose3D_rotateByQuaternion(p, r.quaternion) }
func spScaledPose3D_flip(_ p: ScaledPose3D, _ axis: Axis3D) -> ScaledPose3D {
    let f = spPose3D_flip(spPose3D_make(p.position, p.rotation), axis)
    return spScaledPose3D_makeWithVector(f.position.vector, f.rotation.quaternion, p.scale)
}

// MARK: Pose application
@inline(__always) func spPose3D_applyToDirection(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v) }
@inline(__always) func spPose3D_unapplyToDirection(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v) }
@inline(__always) func spPose3D_applyToPoint(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v) + p.position.vector }
@inline(__always) func spPose3D_unapplyToPoint(_ p: Pose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) }
@inline(__always) func spScaledPose3D_applyToDirection(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v * p.scale) }
@inline(__always) func spScaledPose3D_unapplyToDirection(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v) / p.scale }
@inline(__always) func spScaledPose3D_applyToPoint(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(p.rotation.quaternion, v * p.scale) + p.position.vector }
@inline(__always) func spScaledPose3D_unapplyToPoint(_ p: ScaledPose3D, _ v: simd_double3) -> simd_double3 { simd_act(simd_inverse(p.rotation.quaternion), v - p.position.vector) / p.scale }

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
