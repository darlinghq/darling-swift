import Darwin
import simd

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
        
        self = __SPPose3DFloatMake(position, rotation)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
        
        self = __SPPose3DFloatMakeWithVector(position, rotation)
    }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = __SPPose3DFloatMakeLookAt(position, target, up)
    }
  public init(forward: Vector3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = __SPPose3DFloatMakeLookAt(forward, up)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: AffineTransform3DFloat) {
        
        let p = __SPPose3DFloatMakeWithAffineTransform(transform)
        
        if __SPPose3DFloatIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: ProjectiveTransform3DFloat) {
        
        let t = __SPPose3DFloatMakeWithProjectiveTransform(transform)
        
        if __SPPose3DFloatIsValid(t) {
            self = t
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_float4x4) {
        
        let p = __SPPose3DFloatMakeWith4x4Matrix(matrix)
        
        if __SPPose3DFloatIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  public var matrix: simd.simd_float4x4 {
    get {
        return __SPPose3DFloatGet4x4Matrix(self)
    }
  }
  public var inverse: Pose3DFloat {
    get {
        return __SPPose3DFloatGetInverse(self)
    }
  }
  public func concatenating(_ transform: Pose3DFloat) -> Pose3DFloat {
        return __SPPose3DFloatConcatenation(self, transform)
    }
  public static var identity: Pose3DFloat {
    get {
        return __SPPose3DFloatIdentity
    }
  }
  public func flipped(along axis: Axis3D) -> Pose3DFloat {
        return __SPPose3DFloatFlip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func translated(by offset: Vector3DFloat) -> Pose3DFloat {
        return __SPPose3DFloatTranslate(self, offset)
    }
  public func rotated(by rotation: Rotation3DFloat) -> Pose3DFloat {
        return __SPPose3DFloatRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> Pose3DFloat {
        return __SPPose3DFloatRotateByQuaternion(self, quaternion)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Swift.Equatable {
  public static func == (lhs: Pose3DFloat, rhs: Pose3DFloat) -> Swift.Bool {
        return __SPPose3DFloatEqualToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Pose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPPose3DFloatAlmostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return __SPPose3DFloatIsIdentity(self)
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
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
self = __SPRotation3DFloatMakeWithQuaternion(simd_quaternion(angle.radians, simd_normalize(axis.vector)))
  }
  public init(forward: Vector3DFloat, up: Vector3DFloat) {
self = __SPRotation3DFloatMakeWithQuaternion(__SPRotation3DFloatLook(forward.vector, up.vector))
  }
  public init(_ quaternion: simd.simd_quatf) {
self = __SPRotation3DFloatMakeWithQuaternion(quaternion)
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
return __SPRotationAxis3DFloatMakeWithVector(a)
    }
    set {
self = Rotation3DFloat(angle: angle, axis: newValue)
    }
  }
  public init(position: Point3DFloat = Point3DFloat(x: 0, y: 0, z: 0), target: Point3DFloat, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
self = __SPRotation3DFloatMakeWithQuaternion(__SPRotation3DFloatLook(target.vector - position.vector, up.vector))
  }
  public init(forward: Vector3DFloat) {
self = __SPRotation3DFloatMakeWithQuaternion(__SPRotation3DFloatLook(forward.vector, simd_float3(0, 1, 0)))
  }
  public init() {
self = __SPRotation3DFloatMakeWithQuaternion(simd_quatf(vector: simd_float4(0, 0, 0, 1)))
  }
  public func rotated(by rotation: Rotation3DFloat) -> Rotation3DFloat {
return __SPRotation3DFloatMakeWithQuaternion(simd_mul(rotation.quaternion, quaternion))
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Rotation3DFloat {
return __SPRotation3DFloatMakeWithQuaternion(simd_mul(quaternion, self.quaternion))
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
return __SPRotation3DFloatMakeWithQuaternion(simd_slerp(from.quaternion, target, t))
  }
  public static func spline(leftEndpoint r0: Rotation3DFloat, from r1: Rotation3DFloat, to r2: Rotation3DFloat, rightEndpoint r3: Rotation3DFloat, t: Swift.Float) -> Rotation3DFloat {
return __SPRotation3DFloatMakeWithQuaternion(__SPRotation3DFloatSpline(r0.quaternion, r1.quaternion, r2.quaternion, r3.quaternion, t))
  }
  public func swingTwist(twistAxis: RotationAxis3DFloat) -> (swing: Rotation3DFloat, twist: Rotation3DFloat) {
let axis = simd_normalize(twistAxis.vector)
let v = quaternion.imag
let projected = axis * simd_dot(v, axis)
var twist = simd_quatf(vector: simd_float4(projected, quaternion.real))
if simd_length_squared(twist.vector) == 0 { twist = simd_quatf(vector: simd_float4(0, 0, 0, 1)) } else { twist = simd_normalize(twist) }
let swing = simd_mul(quaternion, simd_inverse(twist))
return (__SPRotation3DFloatMakeWithQuaternion(swing), __SPRotation3DFloatMakeWithQuaternion(twist))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Swift.Equatable {
  public static func == (lhs: Rotation3DFloat, rhs: Rotation3DFloat) -> Swift.Bool {
        __SPRotation3DFloatEqualToRotation(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Rotation3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPRotation3DFloatAlmostEqualToRotation(self, other, tolerance)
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(quaternion.vector, forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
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
        self = __SPPoint3DFloatMake(x, y, z)
    }
  public init(_ xyz: simd.simd_float3) {
        self = __SPPoint3DFloatMakeWithVector(xyz)
    }
  public init(_ xyz: Vector3DFloat) {
        self = __SPPoint3DFloatMakeWithVector(xyz)
    }
  public init(_ size: Size3DFloat) {
        self = __SPPoint3DFloatMakeWithSize(size)
    }
  public func applying(_ pose: Pose3DFloat) -> Point3DFloat {
return __SPPoint3DFloatMakeWithVector(__SPPose3DFloatApplyToPoint(pose, vector))
  }
  public func unapplying(_ pose: Pose3DFloat) -> Point3DFloat {
return __SPPoint3DFloatMakeWithVector(__SPPose3DFloatUnapplyToPoint(pose, vector))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Point3DFloat {
return __SPPoint3DFloatMakeWithVector(__SPScaledPose3DFloatApplyToPoint(scaledPose, vector))
  }
  public func unapplying(_ pose: ScaledPose3DFloat) -> Point3DFloat {
return __SPPoint3DFloatMakeWithVector(__SPScaledPose3DFloatUnapplyToPoint(pose, vector))
  }
  public func isApproximatelyEqual(to other: Point3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      
        return __SPPoint3DFloatAlmostEqualToPoint(self, other, tolerance)
    }
  public func distance(to other: Point3DFloat) -> Swift.Float {
return simd_distance(vector, other.vector)
  }
}
