import Darwin
import simd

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
func spRotation3D_spline(_ q0: simd_quatd, _ q1: simd_quatd, _ q2: simd_quatd, _ q3: simd_quatd, _ t: Double) -> simd_quatd {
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

@inline(__always) func spScaledPose3D_makeLookAt(_ forward: Vector3D, _ scale: Double, _ up: Vector3D) -> ScaledPose3D {
    spScaledPose3D_makeWithVector(.zero, spRotation3D_look(forward.vector, up.vector), scale)
}

// The Swift-visible API that the SDK's C header gives the Spatial structs (swift_name'd C functions): declared here as
// public extensions so the interface's own extensions and the protocol conformances resolve.

extension Point3D {
    public func distance(to other: Point3D) -> Double { simd_distance(vector, other.vector) } // DOUBLE-ONLY
    public func rotation(to other: Point3D) -> Rotation3D { spVector3D_rotationToVector(Vector3D(self), Vector3D(other)) } // DOUBLE-ONLY
    public func clamped(to rect: Rect3D) -> Point3D {
        spPoint3D_makeWithVector(simd_clamp(vector, rect.origin.vector, rect.origin.vector + rect.size.vector))
    }
    public func applying(_ transform: AffineTransform3D) -> Point3D { spPoint3D_makeWithVector(spAffineTransform3D_applyToPoint(transform, vector)) }
    public func applying(_ transform: ProjectiveTransform3D) -> Point3D { spPoint3D_makeWithVector(spProjectiveTransform3D_applyToPoint(transform, vector, 1)) }
    public func unapplying(_ transform: AffineTransform3D) -> Point3D {
        let inv = spAffineTransform3D_inverted(transform)
        return applying(inv)
    }
    public func unapplying(_ transform: ProjectiveTransform3D) -> Point3D {
        let inv = spProjectiveTransform3D_inverted(transform)
        return applying(inv)
    }
    public func translated(by offset: Vector3D) -> Point3D { spPoint3D_makeWithVector(vector + offset.vector) }
    public func rotated(by rotation: Rotation3D) -> Point3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Point3D { spPoint3D_makeWithVector(simd_act(quaternion, vector)) }
}

extension Size3D {
    public func applying(_ transform: AffineTransform3D) -> Size3D {
        spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spAffineTransform3D_applyToDirection(transform, $0) }.size
    }
    public func applying(_ transform: ProjectiveTransform3D) -> Size3D {
        spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spProjectiveTransform3D_applyToPoint(transform, $0, 0) }.size
    }
    public func rotated(by rotation: Rotation3D) -> Size3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Size3D {
        spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { simd_act(quaternion, $0) }.size
    }
    public func scaled(by size: Size3D) -> Size3D { spSize3D_makeWithVector(vector * size.vector) }
    public func uniformlyScaled(by scale: Double) -> Size3D { spSize3D_makeWithVector(vector * scale) }
    public func union(_ other: Size3D) -> Size3D { spSize3D_makeWithVector(simd_max(vector, other.vector)) }
    public func contains(_ other: Size3D) -> Bool { all(other.vector .<= vector) }
    public func contains(point: Point3D) -> Bool { all(point.vector .>= .zero) && all(point.vector .<= vector) }
}

extension Rect3D {
    public func applying(_ transform: AffineTransform3D) -> Rect3D { spRect3D_bounds(self) { spAffineTransform3D_applyToPoint(transform, $0) } }
    public func applying(_ transform: ProjectiveTransform3D) -> Rect3D { spRect3D_bounds(self) { spProjectiveTransform3D_applyToPoint(transform, $0, 1) } }
    public func translated(by offset: Vector3D) -> Rect3D { spRect3D_makeAtOriginWithVector(origin.vector + offset.vector, size.vector) }
    public func rotated(by rotation: Rotation3D) -> Rect3D { rotated(by: rotation.quaternion) }
    public func rotated(by quaternion: simd_quatd) -> Rect3D { spRect3D_bounds(self) { simd_act(quaternion, $0) } }
    public func scaled(by size: Size3D) -> Rect3D { spRect3D_scaleBy(self, size.width, size.height, size.depth) }
    public func uniformlyScaled(by scale: Double) -> Rect3D { spRect3D_scaleBy(self, scale, scale, scale) }
    public func union(_ other: Rect3D) -> Rect3D {
        let lo = simd_min(origin.vector, other.origin.vector)
        let hi = simd_max(origin.vector + size.vector, other.origin.vector + other.size.vector)
        return spRect3D_makeAtOriginWithVector(lo, hi - lo)
    }
    public func contains(_ other: Rect3D) -> Bool {
        all(other.origin.vector .>= origin.vector) && all(other.origin.vector + other.size.vector .<= origin.vector + size.vector)
    }
    public func contains(point: Point3D) -> Bool { all(point.vector .>= origin.vector) && all(point.vector .<= origin.vector + size.vector) }
    public func inset(by amount: Size3D) -> Rect3D {
        spRect3D_makeAtOriginWithVector(origin.vector + amount.vector, size.vector - 2 * amount.vector)
    }
}

extension Ray3D {
    public func translated(by offset: Vector3D) -> Ray3D { Ray3D(origin: origin.translated(by: offset), direction: direction) }
}

extension AffineTransform3D {
    public init(_ matrix: simd_double4x3) { self.init(); self.matrix = matrix }
    public init(scale: Size3D) { self = spAffineTransform3D_make(scale, .zero, .zero) }
    public init(rotation: Rotation3D) { self = spAffineTransform3D_make(Size3D.one, rotation, .zero) }
    public init(translation: Vector3D) { self = spAffineTransform3D_make(Size3D.one, .zero, translation) }
    public var matrix4x4: simd_double4x4 { spAffineTransform3D_matrix4x4(matrix) }
    public static var identity: AffineTransform3D { spAffineTransform3D_make(Size3D.one, .zero, .zero) }
    public var isIdentity: Bool { spProjectiveTransform3D_matricesClose(matrix4x4, AffineTransform3D.identity.matrix4x4, 0) }
    public var isTranslation: Bool { spProjectiveTransform3D_isTranslation(matrix4x4) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { spProjectiveTransform3D_isRectilinear(matrix4x4) }
    public func concatenating(_ transform: AffineTransform3D) -> AffineTransform3D { spAffineTransform3D_concatenation(self, transform) }
    public func translated(by offset: Vector3D) -> AffineTransform3D { concatenating(AffineTransform3D(translation: offset)) }
    public func rotated(by rotation: Rotation3D) -> AffineTransform3D { concatenating(AffineTransform3D(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatd) -> AffineTransform3D { rotated(by: spRotation3D_makeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3D) -> AffineTransform3D { concatenating(AffineTransform3D(scale: size)) }
    public func uniformlyScaled(by scale: Double) -> AffineTransform3D { scaledBy(x: scale, y: scale, z: scale) }
}

extension ProjectiveTransform3D {
    public init(_ matrix: simd_double4x4) { self = spProjectiveTransform3D_makeWithMatrix(matrix) }
    public init(scale: Size3D) { self = spProjectiveTransform3D_make(scale, .zero, .zero) }
    public init(rotation: Rotation3D) { self = spProjectiveTransform3D_make(Size3D.one, rotation, .zero) }
    public init(translation: Vector3D) { self = spProjectiveTransform3D_make(Size3D.one, .zero, translation) }
    public static var identity: ProjectiveTransform3D { spProjectiveTransform3D_make(Size3D.one, .zero, .zero) }
    public var isIdentity: Bool { spProjectiveTransform3D_matricesClose(matrix, ProjectiveTransform3D.identity.matrix, 0) }
    public var isTranslation: Bool { spProjectiveTransform3D_isTranslation(matrix) }
    public var isUniform: Bool { isUniform(overDimensions: [.x, .y, .z]) }
    public var isRectilinear: Bool { spProjectiveTransform3D_isRectilinear(matrix) }
    public func concatenating(_ transform: ProjectiveTransform3D) -> ProjectiveTransform3D { spProjectiveTransform3D_concatenation(self, transform) }
    public func translated(by offset: Vector3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(translation: offset)) }
    public func rotated(by rotation: Rotation3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(rotation: rotation)) }
    public func rotated(by quaternion: simd_quatd) -> ProjectiveTransform3D { rotated(by: spRotation3D_makeWithQuaternion(quaternion)) }
    public func scaled(by size: Size3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(scale: size)) }
    public func uniformlyScaled(by scale: Double) -> ProjectiveTransform3D { scaledBy(x: scale, y: scale, z: scale) }
}

@inline(__always) func spProjectiveTransform3D_isTranslation(_ m: simd_double4x4) -> Bool {
    spProjectiveTransform3D_matricesClose(simd_double4x4(m.columns.0, m.columns.1, m.columns.2, simd_double4(0, 0, 0, 1)),
                                           simd_double4x4(diagonal: simd_double4(1, 1, 1, 1)), 0) && m.columns.3.w == 1
}
/// Whether the linear part maps each axis onto an axis (a scale combined with quarter turns).
func spProjectiveTransform3D_isRectilinear(_ m: simd_double4x4) -> Bool {
    let cols = [m.columns.0, m.columns.1, m.columns.2]
    var rows = Set<Int>()
    for c in cols {
        let nonzero = [c.x, c.y, c.z].enumerated().filter { $0.element != 0 }
        guard nonzero.count == 1, rows.insert(nonzero[0].offset).inserted else { return false }
    }
    return true
}

extension Angle2D {
    public static var zero: Angle2D { Angle2D(radians: 0) }
}
@inline(__always) func spPoint3D_makeWithVector(_ v: Vector3D) -> Point3D { spPoint3D_makeWithVector(v.vector) }
@inline(__always) func spRotationAxis3D_makeWithVector(_ v: Vector3D) -> RotationAxis3D { spRotationAxis3D_makeWithVector(v.vector) }
@inline(__always) func spPoint3D_almostEqualToPoint(_ a: Point3D, _ b: Point3D, _ tolerance: Double) -> Bool { simd_length(a.vector - b.vector) <= tolerance }
extension AffineTransform3D {
    init(truncating m: simd_double4x4) { self = spAffineTransform3D_makeWithMatrix(m) }
}
