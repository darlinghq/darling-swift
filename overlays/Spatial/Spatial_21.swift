import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Swift.Equatable {
  public static func == (lhs: Pose3DFloat, rhs: Pose3DFloat) -> Swift.Bool {
        return spPose3DFloat_equalToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Pose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spPose3DFloat_almostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return spPose3DFloat_isIdentity(self)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(position)
hasher.combine(rotation)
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
extension Pose3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.position = try container.decode(Point3DFloat.self, forKey: "position")
self.rotation = try container.decode(Rotation3DFloat.self, forKey: "rotation")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(position: \(position), rotation: \(rotation))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "position", value: position as Any), (label: "rotation", value: rotation as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : @unchecked Swift.Sendable {
  public init(angle: Angle2DFloat, axis: RotationAxis3DFloat) {
self = spRotation3DFloat_makeWithQuaternion(simd_quaternion(angle.radians, simd_normalize(axis.vector)))
  }
  public init(forward: Vector3DFloat, up: Vector3DFloat) {
self = spRotation3DFloat_makeWithQuaternion(spRotation3DFloat_look(forward.vector, up.vector))
  }
  public init(_ quaternion: simd.simd_quatf) {
self = spRotation3DFloat_makeWithQuaternion(quaternion)
  }
  public var angle: Angle2DFloat {
    get {
return Angle2DFloat(radians: simd_angle(quaternion))
    }
    set {
self = Rotation3DFloat(angle: newValue, axis: axis)
    }
  }
  public var axis: RotationAxis3DFloat {
    get {
let a = simd_axis(quaternion)
return spRotationAxis3DFloat_makeWithVector(a)
    }
    set {
self = Rotation3DFloat(angle: angle, axis: newValue)
    }
  }
  public init(position: Point3DFloat = Point3DFloat(x: 0, y: 0, z: 0), target: Point3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
self = spRotation3DFloat_makeWithQuaternion(spRotation3DFloat_look(target.vector - position.vector, up.vector))
  }
  public init(forward: Vector3DFloat) {
self = spRotation3DFloat_makeWithQuaternion(spRotation3DFloat_look(forward.vector, simd_float3(0, 1, 0)))
  }
  public init() {
self = spRotation3DFloat_makeWithQuaternion(simd_quatf(vector: simd_float4(0, 0, 0, 1)))
  }
  public func rotated(by rotation: Rotation3DFloat) -> Rotation3DFloat {
return spRotation3DFloat_makeWithQuaternion(simd_mul(rotation.quaternion, quaternion))
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Rotation3DFloat {
return spRotation3DFloat_makeWithQuaternion(simd_mul(quaternion, self.quaternion))
  }
  public static func slerp(from: Rotation3DFloat, to: Rotation3DFloat, t: Swift.Float, along path: Rotation3D.SlerpPath = .shortest) -> Rotation3DFloat {
let dot = simd_dot(from.quaternion.vector, to.quaternion.vector)
let useLong: Bool
switch path {
case .shortest: useLong = false
case .longest: useLong = true
case .automatic: useLong = false
}
let goesLong = useLong ? dot > 0 : dot < 0
let target = goesLong ? simd_quatf(vector: -to.quaternion.vector) : to.quaternion
return spRotation3DFloat_makeWithQuaternion(simd_slerp(from.quaternion, target, t))
  }
  public static func spline(leftEndpoint r0: Rotation3DFloat, from r1: Rotation3DFloat, to r2: Rotation3DFloat, rightEndpoint r3: Rotation3DFloat, t: Swift.Float) -> Rotation3DFloat {
return spRotation3DFloat_makeWithQuaternion(spRotation3DFloat_spline(r0.quaternion, r1.quaternion, r2.quaternion, r3.quaternion, t))
  }
  public func swingTwist(twistAxis: RotationAxis3DFloat) -> (swing: Rotation3DFloat, twist: Rotation3DFloat) {
let axis = simd_normalize(twistAxis.vector)
let v = quaternion.imag
let projected = axis * simd_dot(v, axis)
var twist = simd_quatf(vector: simd_float4(projected, quaternion.real))
if simd_length_squared(twist.vector) == 0 { twist = simd_quatf(vector: simd_float4(0, 0, 0, 1)) } else { twist = simd_normalize(twist) }
let swing = simd_mul(quaternion, simd_inverse(twist))
return (spRotation3DFloat_makeWithQuaternion(swing), spRotation3DFloat_makeWithQuaternion(twist))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Swift.Equatable {
  public static func == (lhs: Rotation3DFloat, rhs: Rotation3DFloat) -> Swift.Bool {
        spRotation3DFloat_equalToRotation(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Rotation3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spRotation3DFloat_almostEqualToRotation(self, other, tolerance)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(quaternion.vector)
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
extension Rotation3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(quaternion.vector, forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.quaternion = simd_quatf(vector: try container.decode(simd_float4.self, forKey: "vector"))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(quaternion: simd_quatf(real: \(quaternion.vector.w), imag: SIMD3<Float>(\(quaternion.vector.x), \(quaternion.vector.y), \(quaternion.vector.z))))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "quaternion", value: quaternion as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension EulerAnglesFloat {
  public init(x: Angle2DFloat, y: Angle2DFloat, z: Angle2DFloat, order: EulerAngles.Order) {
self.init(angles: simd_float3(x.radians, y.radians, z.radians), order: order)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
        self = spPoint3DFloat_make(x, y, z)
    }
  public init(_ xyz: simd.simd_float3) {
        self = spPoint3DFloat_makeWithVector(xyz)
    }
  public init(_ xyz: Vector3DFloat) {
        self = spPoint3DFloat_makeWithVector(xyz)
    }
  public init(_ size: Size3DFloat) {
        self = spPoint3DFloat_makeWithSize(size)
    }
  public func applying(_ pose: Pose3DFloat) -> Point3DFloat {
return spPoint3DFloat_makeWithVector(spPose3DFloat_applyToPoint(pose, vector))
  }
  public func unapplying(_ pose: Pose3DFloat) -> Point3DFloat {
return spPoint3DFloat_makeWithVector(spPose3DFloat_unapplyToPoint(pose, vector))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Point3DFloat {
return spPoint3DFloat_makeWithVector(spScaledPose3DFloat_applyToPoint(scaledPose, vector))
  }
  public func unapplying(_ pose: ScaledPose3DFloat) -> Point3DFloat {
return spPoint3DFloat_makeWithVector(spScaledPose3DFloat_unapplyToPoint(pose, vector))
  }
  public func isApproximatelyEqual(to other: Point3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      
        return spPoint3DFloat_almostEqualToPoint(self, other, tolerance)
    }
  public func distance(to other: Point3DFloat) -> Swift.Float {
return simd_distance(vector, other.vector)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Swift.Equatable {
  public static func == (lhs: Point3DFloat, rhs: Point3DFloat) -> Swift.Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.x = try container.decode(Float.self, forKey: "x")
self.y = try container.decode(Float.self, forKey: "y")
self.z = try container.decode(Float.self, forKey: "z")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(x)
hasher.combine(y)
hasher.combine(z)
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
extension Point3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Axis3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Axis3D {
  public static var x: Axis3D {
    get {
        return spAxisX
    }
  }
  public static var y: Axis3D {
    get {
        return spAxisY
    }
  }
}
