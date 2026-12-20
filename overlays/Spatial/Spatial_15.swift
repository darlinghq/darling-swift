import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public static func * (lhs: AffineTransform3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public static func * (lhs: AffineTransform3DFloat, rhs: AffineTransform3DFloat) -> AffineTransform3DFloat {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout AffineTransform3DFloat, rhs: AffineTransform3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout ProjectiveTransform3DFloat, rhs: ProjectiveTransform3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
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
        return __SPPose3DFloatConcatenation(lhs, rhs)
    }
  public static func *= (lhs: inout Pose3DFloat, rhs: Pose3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public static func * (lhs: ScaledPose3DFloat, rhs: Pose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(lhs, rhs)
    }
  public static func * (lhs: ScaledPose3DFloat, rhs: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(lhs, rhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(lhs, rhs)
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
                along: lhs.quaternion.real >= 0 ? .shortest : .longest)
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
        return __SPAngleFloatNegate(angle)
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
        
        self = __SPScaledPose3DFloatMake(position, rotation, scale)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf, scale: Swift.Float = 1) {
        
        self = __SPScaledPose3DFloatMakeWithVector(position, rotation, scale)
    }
  public init(position: Point3DFloat = .zero, target: Point3DFloat, scale: Swift.Float = 1, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = __SPScaledPose3DFloatMakeLookAt(position, target, scale, up)
    }
  public init(forward: Vector3DFloat, scale: Swift.Float = 1, up: Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
        
        self = __SPScaledPose3DFloatMakeLookAt(forward, scale, up)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: AffineTransform3DFloat) {
        
        let p = __SPScaledPose3DFloatMakeWithAffineTransform(transform)
        
        if __SPScaledPose3DFloatIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: ProjectiveTransform3DFloat) {
        
        let t = __SPScaledPose3DFloatMakeWithProjectiveTransform(transform)
        
        if __SPScaledPose3DFloatIsValid(t) {
            self = t
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_float4x4) {
        
        let p = __SPScaledPose3DFloatMakeWith4x4Matrix(matrix)
        
        if __SPScaledPose3DFloatIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  public var matrix: simd.simd_float4x4 {
    get {
        return __SPScaledPose3DFloatGet4x4Matrix(self)
    }
  }
}
