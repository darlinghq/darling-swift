import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Equatable {
  public static func == (lhs: AffineTransform3D, rhs: AffineTransform3D) -> Swift.Bool {
        return lhs.matrix == rhs.matrix
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(matrix.columns.0)
hasher.combine(matrix.columns.1)
hasher.combine(matrix.columns.2)
hasher.combine(matrix.columns.3)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(matrix.columns.0, forKey: "col0")
try container.encode(matrix.columns.1, forKey: "col1")
try container.encode(matrix.columns.2, forKey: "col2")
try container.encode(matrix.columns.3, forKey: "col3")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
let c0 = try container.decode(simd_double3.self, forKey: "col0")
let c1 = try container.decode(simd_double3.self, forKey: "col1")
let c2 = try container.decode(simd_double3.self, forKey: "col2")
let c3 = try container.decode(simd_double3.self, forKey: "col3")
self.matrix = simd_double4x3(c0, c1, c2, c3)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AffineTransform3D {
  public func changeBasis(from: AffineTransform3D = .identity, to: AffineTransform3D) -> AffineTransform3D? {
let toInverse = spAffineTransform3D_inverted(to), fromInverse = spAffineTransform3D_inverted(from)
guard spAffineTransform3D_isValid(toInverse), spAffineTransform3D_isValid(fromInverse) else { return nil }
let c1 = spAffineTransform3D_concatenation(toInverse, from), c2 = spAffineTransform3D_concatenation(fromInverse, to)
return spAffineTransform3D_concatenation(spAffineTransform3D_concatenation(c1, self), c2)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(matrix: simd_double4x3([[\(matrix.columns.0.x), \(matrix.columns.0.y), \(matrix.columns.0.z)], [\(matrix.columns.1.x), \(matrix.columns.1.y), \(matrix.columns.1.z)], [\(matrix.columns.2.x), \(matrix.columns.2.y), \(matrix.columns.2.z)], [\(matrix.columns.3.x), \(matrix.columns.3.y), \(matrix.columns.3.z)]]))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AffineTransform3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "matrix", value: matrix as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension AffineTransform3D {
  @_alwaysEmitIntoClient public var columns: (Vector3D, Vector3D, Vector3D, Vector3D) {
    get {
        return (
            Vector3D(matrix.columns.0),
            Vector3D(matrix.columns.1),
            Vector3D(matrix.columns.2),
            Vector3D(matrix.columns.3)
        )
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat {
  public init(origin: Point3DFloat = .zero, direction: Vector3DFloat) {
self.init()
self.origin = origin
let d = direction.vector, n = simd_length(d)
self.direction = spVector3DFloat_makeWithVector(n > 0 ? d / n : d)
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
self.init(origin: spPoint3DFloat_makeWithVector(origin), direction: spVector3DFloat_makeWithVector(direction))
  }
  public func intersects(_ rect: Rect3DFloat) -> Swift.Bool {
let lo = rect.origin.vector, hi = rect.origin.vector + rect.size.vector
var tmin = -Float.infinity, tmax = Float.infinity
for i in 0..<3 {
if direction.vector[i] == 0 {
if origin.vector[i] < lo[i] || origin.vector[i] > hi[i] { return false }
} else {
let t1 = (lo[i] - origin.vector[i]) / direction.vector[i], t2 = (hi[i] - origin.vector[i]) / direction.vector[i]
tmin = max(tmin, min(t1, t2)); tmax = min(tmax, max(t1, t2))
}
}
return tmax >= max(tmin, 0)
  }
  public func applying(_ pose: Pose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(spPose3DFloat_applyToPoint(pose, origin.vector)), direction: spVector3DFloat_makeWithVector(spPose3DFloat_applyToDirection(pose, direction.vector)))
  }
  public mutating func apply(_ pose: Pose3DFloat) {
self = applying(pose)
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(spScaledPose3DFloat_unapplyToPoint(scaledPose, origin.vector)), direction: spVector3DFloat_makeWithVector(spScaledPose3DFloat_unapplyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(spScaledPose3DFloat_applyToPoint(scaledPose, origin.vector)), direction: spVector3DFloat_makeWithVector(spScaledPose3DFloat_applyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ transform: AffineTransform3DFloat) -> Ray3DFloat {
let p0 = { spAffineTransform3DFloat_applyToPoint(transform, $0) }(origin.vector)
let p1 = { spAffineTransform3DFloat_applyToPoint(transform, $0) }(origin.vector + direction.vector)
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(p0), direction: spVector3DFloat_makeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: AffineTransform3DFloat) -> Ray3DFloat {
let inv = spAffineTransform3DFloat_inverted(transform)
return applying(inv)
  }
  public func applying(_ transform: ProjectiveTransform3DFloat) -> Ray3DFloat {
let p0 = { spProjectiveTransform3DFloat_applyToPoint(transform, $0, 1) }(origin.vector)
let p1 = { spProjectiveTransform3DFloat_applyToPoint(transform, $0, 1) }(origin.vector + direction.vector)
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(p0), direction: spVector3DFloat_makeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Ray3DFloat {
let inv = spProjectiveTransform3DFloat_inverted(transform)
return applying(inv)
  }
  public func unapplying(_ pose: Pose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(spPose3DFloat_unapplyToPoint(pose, origin.vector)), direction: spVector3DFloat_makeWithVector(spPose3DFloat_unapplyToDirection(pose, direction.vector)))
  }
  public func rotated(by rotation: Rotation3DFloat, around pivot: Point3DFloat) -> Ray3DFloat {
return rotated(by: rotation.quaternion, around: pivot)
  }
  public func rotated(by quaternion: simd.simd_quatf, around pivot: Point3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(simd_act(quaternion, origin.vector - pivot.vector) + pivot.vector), direction: spVector3DFloat_makeWithVector(simd_act(quaternion, direction.vector)))
  }
  public var isNaN: Swift.Bool {
    get {
return origin.isNaN || direction.isNaN
    }
  }
  public var isFinite: Swift.Bool {
    get {
return origin.isFinite && direction.isFinite
    }
  }
  public var isZero: Swift.Bool {
    get {
return origin.isZero && direction.isZero
    }
  }
  public func rotated(by rotation: Rotation3DFloat) -> Ray3DFloat {
return rotated(by: rotation.quaternion)
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Ray3DFloat {
return Ray3DFloat(origin: spPoint3DFloat_makeWithVector(simd_act(quaternion, origin.vector)), direction: spVector3DFloat_makeWithVector(simd_act(quaternion, direction.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.Equatable {
  public static func == (lhs: Ray3DFloat, rhs: Ray3DFloat) -> Swift.Bool {
        return lhs.origin == rhs.origin && lhs.direction == rhs.direction
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(origin)
hasher.combine(direction)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
let o = try container.decode(Point3DFloat.self, forKey: "origin")
let d = try container.decode(Vector3DFloat.self, forKey: "direction")
self.init(origin: o, direction: d)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(origin: \(origin), direction: \(direction))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "origin", value: origin as Any), (label: "direction", value: direction as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat {
  public init(position: Point3DFloat = .zero, rotation: Rotation3DFloat) {
        
        self = spPose3DFloat_make(position, rotation)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
        
        self = spPose3DFloat_makeWithVector(position, rotation)
    }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = spPose3DFloat_makeLookAt(position, target, up)
    }
  public init(forward: Vector3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = spPose3DFloat_makeLookAt(forward, up)
    }
  public init?(transform: AffineTransform3DFloat) {
        
        let p = spPose3DFloat_makeWithAffineTransform(transform)
        
        if spPose3DFloat_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public init?(transform: ProjectiveTransform3DFloat) {
        
        let t = spPose3DFloat_makeWithProjectiveTransform(transform)
        
        if spPose3DFloat_isValid(t) {
            self = t
        } else {
            return nil
        }
    }
  public init?(_ matrix: simd.simd_float4x4) {
        
        let p = spPose3DFloat_makeWith4x4Matrix(matrix)
        
        if spPose3DFloat_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public var matrix: simd.simd_float4x4 {
    get {
        return spPose3DFloat_get4x4Matrix(self)
    }
  }
  public var inverse: Pose3DFloat {
    get {
        return spPose3DFloat_getInverse(self)
    }
  }
  public func concatenating(_ transform: Pose3DFloat) -> Pose3DFloat {
        return spPose3DFloat_concatenation(self, transform)
    }
  public static var identity: Pose3DFloat {
    get {
        return spPose3DFloat_identity
    }
  }
  public func flipped(along axis: Axis3D) -> Pose3DFloat {
        return spPose3DFloat_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func translated(by offset: Vector3DFloat) -> Pose3DFloat {
        return spPose3DFloat_translate(self, offset)
    }
  public func rotated(by rotation: Rotation3DFloat) -> Pose3DFloat {
        return spPose3DFloat_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> Pose3DFloat {
        return spPose3DFloat_rotateByQuaternion(self, quaternion)
    }
}
