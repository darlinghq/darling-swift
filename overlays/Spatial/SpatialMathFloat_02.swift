import Darwin
import simd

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
func spRotation3DFloat_spline(_ q0: simd_quatf, _ q1: simd_quatf, _ q2: simd_quatf, _ q3: simd_quatf, _ t: Float) -> simd_quatf {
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

@inline(__always) func spScaledPose3DFloat_makeLookAt(_ forward: Vector3DFloat, _ scale: Float, _ up: Vector3DFloat) -> ScaledPose3DFloat {
    spScaledPose3DFloat_makeWithVector(.zero, spRotation3DFloat_look(forward.vector, up.vector), scale)
}

// The Swift-visible API that the SDK's C header gives the Spatial structs (swift_name'd C functions): declared here as
// public extensions so the interface's own extensions and the protocol conformances resolve.

extension Point3DFloat {
    public func clamped(to rect: Rect3DFloat) -> Point3DFloat {
        spPoint3DFloat_makeWithVector(simd_clamp(vector, rect.origin.vector, rect.origin.vector + rect.size.vector))
    }
    public func applying(_ transform: AffineTransform3DFloat) -> Point3DFloat { spPoint3DFloat_makeWithVector(spAffineTransform3DFloat_applyToPoint(transform, vector)) }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat { spPoint3DFloat_makeWithVector(spProjectiveTransform3DFloat_applyToPoint(transform, vector, 1)) }
    public func unapplying(_ transform: AffineTransform3DFloat) -> Point3DFloat {
        let inv = spAffineTransform3DFloat_inverted(transform)
        return applying(inv)
    }
    public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat {
        let inv = spProjectiveTransform3DFloat_inverted(transform)
        return applying(inv)
    }
    public func translated(by offset: Vector3DFloat) -> Point3DFloat { spPoint3DFloat_makeWithVector(vector + offset.vector) }
    public func rotated(by rotation: Rotation3DFloat) -> Point3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Point3DFloat { spPoint3DFloat_makeWithVector(simd_act(quaternion, vector)) }
}

extension Size3DFloat {
    public func applying(_ transform: AffineTransform3DFloat) -> Size3DFloat {
        spRect3DFloat_bounds(spRect3DFloat_makeAtOriginWithVector(.zero, vector)) { spAffineTransform3DFloat_applyToDirection(transform, $0) }.size
    }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Size3DFloat {
        spRect3DFloat_bounds(spRect3DFloat_makeAtOriginWithVector(.zero, vector)) { spProjectiveTransform3DFloat_applyToPoint(transform, $0, 0) }.size
    }
    public func rotated(by rotation: Rotation3DFloat) -> Size3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Size3DFloat {
        spRect3DFloat_bounds(spRect3DFloat_makeAtOriginWithVector(.zero, vector)) { simd_act(quaternion, $0) }.size
    }
    public func scaled(by size: Size3DFloat) -> Size3DFloat { spSize3DFloat_makeWithVector(vector * size.vector) }
    public func uniformlyScaled(by scale: Float) -> Size3DFloat { spSize3DFloat_makeWithVector(vector * scale) }
    public func union(_ other: Size3DFloat) -> Size3DFloat { spSize3DFloat_makeWithVector(simd_max(vector, other.vector)) }
    public func contains(_ other: Size3DFloat) -> Bool { all(other.vector .<= vector) }
    public func contains(point: Point3DFloat) -> Bool { all(point.vector .>= .zero) && all(point.vector .<= vector) }
}

extension Rect3DFloat {
    public func applying(_ transform: AffineTransform3DFloat) -> Rect3DFloat { spRect3DFloat_bounds(self) { spAffineTransform3DFloat_applyToPoint(transform, $0) } }
    public func applying(_ transform: ProjectiveTransform3DFloat) -> Rect3DFloat { spRect3DFloat_bounds(self) { spProjectiveTransform3DFloat_applyToPoint(transform, $0, 1) } }
    public func translated(by offset: Vector3DFloat) -> Rect3DFloat { spRect3DFloat_makeAtOriginWithVector(origin.vector + offset.vector, size.vector) }
    public func rotated(by rotation: Rotation3DFloat) -> Rect3DFloat { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatf) -> Rect3DFloat { spRect3DFloat_bounds(self) { simd_act(quaternion, $0) } }
    public func scaled(by size: Size3DFloat) -> Rect3DFloat { spRect3DFloat_scaleBy(self, size.width, size.height, size.depth) }
    public func uniformlyScaled(by scale: Float) -> Rect3DFloat { spRect3DFloat_scaleBy(self, scale, scale, scale) }
    public func union(_ other: Rect3DFloat) -> Rect3DFloat {
        let lo = simd_min(origin.vector, other.origin.vector)
        let hi = simd_max(origin.vector + size.vector, other.origin.vector + other.size.vector)
        return spRect3DFloat_makeAtOriginWithVector(lo, hi - lo)
    }
    public func contains(_ other: Rect3DFloat) -> Bool {
        all(other.origin.vector .>= origin.vector) && all(other.origin.vector + other.size.vector .<= origin.vector + size.vector)
    }
    public func contains(point: Point3DFloat) -> Bool { all(point.vector .>= origin.vector) && all(point.vector .<= origin.vector + size.vector) }
    public func inset(by amount: Size3DFloat) -> Rect3DFloat {
        spRect3DFloat_makeAtOriginWithVector(origin.vector + amount.vector, size.vector - 2 * amount.vector)
    }
}

extension Ray3DFloat {
    public func translated(by offset: Vector3DFloat) -> Ray3DFloat { Ray3DFloat(origin: origin.translated(by: offset), direction: direction) }
}

extension AffineTransform3DFloat {
    public init(_ matrix: simd_float4x3) { self.init(); self.matrix = matrix }
    public init(scale: Size3DFloat) { self = spAffineTransform3DFloat_make(scale, .zero, .zero) }
    public init(rotation: Rotation3DFloat) { self = spAffineTransform3DFloat_make(Size3DFloat.one, rotation, .zero) }
    public init(translation: Vector3DFloat) { self = spAffineTransform3DFloat_make(Size3DFloat.one, .zero, translation) }
    public var matrix4x4: simd_float4x4 { spAffineTransform3DFloat_matrix4x4(matrix) }
    public static var identity: AffineTransform3DFloat { spAffineTransform3DFloat_make(Size3DFloat.one, .zero, .zero) }
    public var isIdentity: Bool { spProjectiveTransform3DFloat_matricesClose(matrix4x4, AffineTransform3DFloat.identity.matrix4x4, 0) }
    public var isTranslation: Bool { spProjectiveTransform3DFloat_isTranslation(matrix4x4) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { spProjectiveTransform3DFloat_isRectilinear(matrix4x4) }
    public func concatenating(_ transform: AffineTransform3DFloat) -> AffineTransform3DFloat { spAffineTransform3DFloat_concatenation(self, transform) }
    public func translated(by offset: Vector3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(translation: offset)) }
    public func rotated(by rotation: Rotation3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatf) -> AffineTransform3DFloat { rotated(by: spRotation3DFloat_makeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(scale: size)) }
    public func uniformlyScaled(by scale: Float) -> AffineTransform3DFloat { scaledBy(x: scale, y: scale, z: scale) }
}

extension ProjectiveTransform3DFloat {
    public init(_ matrix: simd_float4x4) { self = spProjectiveTransform3DFloat_makeWithMatrix(matrix) }
    public init(scale: Size3DFloat) { self = spProjectiveTransform3DFloat_make(scale, .zero, .zero) }
    public init(rotation: Rotation3DFloat) { self = spProjectiveTransform3DFloat_make(Size3DFloat.one, rotation, .zero) }
    public init(translation: Vector3DFloat) { self = spProjectiveTransform3DFloat_make(Size3DFloat.one, .zero, translation) }
    public static var identity: ProjectiveTransform3DFloat { spProjectiveTransform3DFloat_make(Size3DFloat.one, .zero, .zero) }
    public var isIdentity: Bool { spProjectiveTransform3DFloat_matricesClose(matrix, ProjectiveTransform3DFloat.identity.matrix, 0) }
    public var isTranslation: Bool { spProjectiveTransform3DFloat_isTranslation(matrix) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { spProjectiveTransform3DFloat_isRectilinear(matrix) }
    public func concatenating(_ transform: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat { spProjectiveTransform3DFloat_concatenation(self, transform) }
    public func translated(by offset: Vector3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(translation: offset)) }
    public func rotated(by rotation: Rotation3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatf) -> ProjectiveTransform3DFloat { rotated(by: spRotation3DFloat_makeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(scale: size)) }
    public func uniformlyScaled(by scale: Float) -> ProjectiveTransform3DFloat { scaledBy(x: scale, y: scale, z: scale) }
}

@inline(__always) func spProjectiveTransform3DFloat_isTranslation(_ m: simd_float4x4) -> Bool {
    spProjectiveTransform3DFloat_matricesClose(simd_float4x4(m.columns.0, m.columns.1, m.columns.2, simd_float4(0, 0, 0, 1)),
                                           simd_float4x4(diagonal: simd_float4(1, 1, 1, 1)), 0) && m.columns.3.w == 1
}
/// Whether the linear part maps each axis onto an axis (a scale combined with quarter turns).
func spProjectiveTransform3DFloat_isRectilinear(_ m: simd_float4x4) -> Bool {
    let cols = [m.columns.0, m.columns.1, m.columns.2]
    var rows = Set<Int>()
    for c in cols {
        let nonzero = [c.x, c.y, c.z].enumerated().filter { $0.element != 0 }
        guard nonzero.count == 1, rows.insert(nonzero[0].offset).inserted else { return false }
    }
    return true
}

extension Angle2DFloat {
    public static var zero: Angle2DFloat { Angle2DFloat(radians: 0) }
}
@inline(__always) func spPoint3DFloat_makeWithVector(_ v: Vector3DFloat) -> Point3DFloat { spPoint3DFloat_makeWithVector(v.vector) }
@inline(__always) func spRotationAxis3DFloat_makeWithVector(_ v: Vector3DFloat) -> RotationAxis3DFloat { spRotationAxis3DFloat_makeWithVector(v.vector) }
@inline(__always) func spPoint3DFloat_almostEqualToPoint(_ a: Point3DFloat, _ b: Point3DFloat, _ tolerance: Float) -> Bool { simd_length(a.vector - b.vector) <= tolerance }
extension AffineTransform3DFloat {
    init(truncating m: simd_float4x4) { self = spAffineTransform3DFloat_makeWithMatrix(m) }
}
