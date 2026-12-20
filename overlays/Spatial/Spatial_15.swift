import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public static func - (lhs: Point3DFloat, rhs: Point3DFloat) -> Vector3DFloat {
        
        return Vector3DFloat(lhs.vector - rhs.vector)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public static func + (lhs: Point3DFloat, rhs: Vector3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Vector3DFloat, rhs: Point3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Point3DFloat, rhs: Vector3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Vector3DFloat, rhs: Point3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector - rhs.vector)
    }
  prefix public static func - (vector: Vector3DFloat) -> Vector3DFloat {
        
        return Vector3DFloat(-vector.vector)
    }
  public static func + (lhs: Vector3DFloat, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return Vector3DFloat(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Vector3DFloat, rhs: Vector3DFloat) {
        
        lhs = Vector3DFloat(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Vector3DFloat, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return Vector3DFloat(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Vector3DFloat, rhs: Vector3DFloat) {
        
        lhs = Vector3DFloat(lhs.vector - rhs.vector)
    }
  public static func * (lhs: Swift.Float, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return Vector3DFloat(lhs * rhs.vector)
    }
  public static func * (lhs: Vector3DFloat, rhs: Swift.Float) -> Vector3DFloat {
        
        return Vector3DFloat(lhs.vector * rhs)
    }
  public static func *= (lhs: inout Vector3DFloat, rhs: Swift.Float) {
        
        lhs = Vector3DFloat(lhs.vector * rhs)
    }
  public static func / (lhs: Vector3DFloat, rhs: Swift.Float) -> Vector3DFloat {
        
        return Vector3DFloat(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Vector3DFloat, rhs: Swift.Float) {
        
        lhs = Vector3DFloat(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3DFloat, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: Vector3DFloat) -> Vector3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func + (lhs: Size3DFloat, rhs: Vector3DFloat) -> Size3DFloat {
        
        return Size3DFloat(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Vector3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        
        return Size3DFloat(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Size3DFloat, rhs: Vector3DFloat) -> Size3DFloat {
        
        return Size3DFloat(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Vector3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        
        return Size3DFloat(lhs.vector - rhs.vector)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat {
  public static func * (lhs: Pose3DFloat, rhs: Ray3DFloat) -> Ray3DFloat {

        return rhs.applying(lhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public static func += (lhs: inout Point3DFloat, rhs: Vector3DFloat) {

        lhs = Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func -= (lhs: inout Point3DFloat, rhs: Vector3DFloat) {

        lhs = Point3DFloat(lhs.vector - rhs.vector)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public static func += (lhs: inout Size3DFloat, rhs: Vector3DFloat) {

        lhs = Size3DFloat(lhs.vector + rhs.vector)
    }
  public static func -= (lhs: inout Size3DFloat, rhs: Vector3DFloat) {

        lhs = Size3DFloat(lhs.vector - rhs.vector)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat {
  public static func * (lhs: Pose3DFloat, rhs: Pose3DFloat) -> Pose3DFloat {
        return spPose3DFloat_concatenation(lhs, rhs)
    }
  public static func *= (lhs: inout Pose3DFloat, rhs: Pose3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public static func * (lhs: ScaledPose3DFloat, rhs: Pose3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_concatenation(lhs, rhs)
    }
  public static func * (lhs: ScaledPose3DFloat, rhs: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_concatenation(lhs, rhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_concatenation(lhs, rhs)
    }
  public static func *= (lhs: inout ScaledPose3DFloat, rhs: ScaledPose3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
  public static func * (lhs: Rotation3DFloat, rhs: Swift.Float) -> Rotation3DFloat {

            return Rotation3DFloat.slerp(
                from: .identity,
                to: lhs,
                t: rhs,
                along: lhs.quaternion.real < 0 ? .longest : .shortest)
    }
  public static func * (lhs: Swift.Float, rhs: Rotation3DFloat) -> Rotation3DFloat {

        return rhs * lhs
    }
  public static func * (lhs: Rotation3DFloat, rhs: Rotation3DFloat) -> Rotation3DFloat {

        return Rotation3DFloat(lhs.quaternion * rhs.quaternion)
    }
  public static func *= (lhs: inout Rotation3DFloat, rhs: Rotation3DFloat) {
        lhs = rhs.rotated(by: lhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.AdditiveArithmetic {
  prefix public static func - (angle: Angle2DFloat) -> Angle2DFloat {
        return spAngleFloat_negate(angle)
    }
  prefix public static func + (angle: Angle2DFloat) -> Angle2DFloat {
        return angle
    }
  public static func + (lhs: Angle2DFloat, rhs: Angle2DFloat) -> Angle2DFloat {
        return Angle2DFloat(radians: lhs.radians + rhs.radians)
    }
  public static func += (lhs: inout Angle2DFloat, rhs: Angle2DFloat) {
        lhs = lhs + rhs
    }
  public static func - (lhs: Angle2DFloat, rhs: Angle2DFloat) -> Angle2DFloat {
        return Angle2DFloat(radians: lhs.radians - rhs.radians)
    }
  public static func -= (lhs: inout Angle2DFloat, rhs: Angle2DFloat) {
        lhs = lhs - rhs
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.AdditiveArithmetic {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public init(position: Point3DFloat = .zero, rotation: Rotation3DFloat, scale: Swift.Float = 1) {
        
        self = spScaledPose3DFloat_make(position, rotation, scale)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf, scale: Swift.Float = 1) {
        
        self = spScaledPose3DFloat_makeWithVector(position, rotation, scale)
    }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, scale: Swift.Float = 1, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = spScaledPose3DFloat_makeLookAt(position, target, scale, up)
    }
  public init(forward: Vector3DFloat, scale: Swift.Float = 1, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = spScaledPose3DFloat_makeLookAt(forward, scale, up)
    }
  public init?(transform: AffineTransform3DFloat) {
        
        let p = spScaledPose3DFloat_makeWithAffineTransform(transform)
        
        if spScaledPose3DFloat_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public init?(transform: ProjectiveTransform3DFloat) {
        
        let t = spScaledPose3DFloat_makeWithProjectiveTransform(transform)
        
        if spScaledPose3DFloat_isValid(t) {
            self = t
        } else {
            return nil
        }
    }
  public init?(_ matrix: simd.simd_float4x4) {
        
        let p = spScaledPose3DFloat_makeWith4x4Matrix(matrix)
        
        if spScaledPose3DFloat_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public var matrix: simd.simd_float4x4 {
    get {
        return spScaledPose3DFloat_get4x4Matrix(self)
    }
  }
  public var inverse: ScaledPose3DFloat {
    get {
        return spScaledPose3DFloat_getInverse(self)
    }
  }
  public func concatenating(_ transform: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_concatenation(self, transform)
    }
  public func concatenating(_ transform: Pose3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_concatenation(self, transform)
    }
  public static var identity: ScaledPose3DFloat {
    get {
        return spScaledPose3DFloat_identity
    }
  }
  public func flipped(along axis: Axis3D) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func rotated(by rotation: Rotation3DFloat) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> ScaledPose3DFloat {
        return spScaledPose3DFloat_rotateByQuaternion(self, quaternion)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.Equatable {
  public static func == (lhs: ScaledPose3DFloat, rhs: ScaledPose3DFloat) -> Swift.Bool {
        return spScaledPose3DFloat_equalToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: ScaledPose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spScaledPose3DFloat_almostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return spScaledPose3DFloat_isIdentity(self)
    }
  }
}
