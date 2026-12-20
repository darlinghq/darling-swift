import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  public static func * (lhs: AffineTransform3D, rhs: Rect3D) -> Rect3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3D, rhs: Rect3D) -> Rect3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3D, rhs: Rect3D) -> Rect3D {
        
        return rhs.applying(lhs)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  public static func * (lhs: AffineTransform3D, rhs: AffineTransform3D) -> AffineTransform3D {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout AffineTransform3D, rhs: AffineTransform3D) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
  public static func * (lhs: ProjectiveTransform3D, rhs: ProjectiveTransform3D) -> ProjectiveTransform3D {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout ProjectiveTransform3D, rhs: ProjectiveTransform3D) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public func * <T>(lhs: Rotation3D, rhs: T) -> T where T : Rotatable3D {
    
    let result = rhs.rotated(by: lhs)
    
    return result
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  public static func - (lhs: Point3D, rhs: Point3D) -> Vector3D {
        
        return Vector3D(lhs.vector - rhs.vector)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D {
  public static func + (lhs: Point3D, rhs: Vector3D) -> Point3D {
        
        return Point3D(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Vector3D, rhs: Point3D) -> Point3D {
        
        return Point3D(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Point3D, rhs: Vector3D) -> Point3D {
        
        return Point3D(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Vector3D, rhs: Point3D) -> Point3D {
        
        return Point3D(lhs.vector - rhs.vector)
    }
  prefix public static func - (vector: Vector3D) -> Vector3D {
        
        return Vector3D(-vector.vector)
    }
  public static func + (lhs: Vector3D, rhs: Vector3D) -> Vector3D {
        
        return Vector3D(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Vector3D, rhs: Vector3D) {
        
        lhs = Vector3D(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Vector3D, rhs: Vector3D) -> Vector3D {
        
        return Vector3D(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Vector3D, rhs: Vector3D) {
        
        lhs = Vector3D(lhs.vector - rhs.vector)
    }
  public static func * (lhs: Swift.Double, rhs: Vector3D) -> Vector3D {
        
        return Vector3D(lhs * rhs.vector)
    }
  public static func * (lhs: Vector3D, rhs: Swift.Double) -> Vector3D {
        
        return Vector3D(lhs.vector * rhs)
    }
  public static func *= (lhs: inout Vector3D, rhs: Swift.Double) {
        
        lhs = Vector3D(lhs.vector * rhs)
    }
  public static func / (lhs: Vector3D, rhs: Swift.Double) -> Vector3D {
        
        return Vector3D(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Vector3D, rhs: Swift.Double) {
        
        lhs = Vector3D(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3D, rhs: Vector3D) -> Vector3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3D, rhs: Vector3D) -> Vector3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3D, rhs: Vector3D) -> Vector3D {
        
        return rhs.applying(lhs)
    }
  public static func + (lhs: Size3D, rhs: Vector3D) -> Size3D {
        
        return Size3D(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Vector3D, rhs: Size3D) -> Size3D {
        
        return Size3D(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Size3D, rhs: Vector3D) -> Size3D {
        
        return Size3D(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Vector3D, rhs: Size3D) -> Size3D {
        
        return Size3D(lhs.vector - rhs.vector)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D {
  public static func * (lhs: Pose3D, rhs: Ray3D) -> Ray3D {

        return rhs.applying(lhs)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  public static func += (lhs: inout Point3D, rhs: Vector3D) {

        lhs = Point3D(lhs.vector + rhs.vector)
    }
  public static func -= (lhs: inout Point3D, rhs: Vector3D) {

        lhs = Point3D(lhs.vector - rhs.vector)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  public static func += (lhs: inout Size3D, rhs: Vector3D) {

        lhs = Size3D(lhs.vector + rhs.vector)
    }
  public static func -= (lhs: inout Size3D, rhs: Vector3D) {

        lhs = Size3D(lhs.vector - rhs.vector)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D {
  public static func * (lhs: Pose3D, rhs: Pose3D) -> Pose3D {
        return __SPPose3DConcatenation(lhs, rhs)
    }
  public static func *= (lhs: inout Pose3D, rhs: Pose3D) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rotation3D {
  public static func * (lhs: Rotation3D, rhs: Swift.Double) -> Rotation3D {

            return Rotation3D.slerp(
                from: .identity,
                to: lhs,
                t: rhs,
                along: lhs.quaternion.real >= 0 ? .shortest : .longest)
    }
  public static func * (lhs: Swift.Double, rhs: Rotation3D) -> Rotation3D {

        return rhs * lhs
    }
  public static func * (lhs: Rotation3D, rhs: Rotation3D) -> Rotation3D {

        return Rotation3D(lhs.quaternion * rhs.quaternion)
    }
  public static func *= (lhs: inout Rotation3D, rhs: Rotation3D) {
        lhs = rhs.rotated(by: lhs)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Angle2D : Swift.AdditiveArithmetic {
  prefix public static func - (angle: Angle2D) -> Angle2D {
        return __SPAngleNegate(angle)
    }
  prefix public static func + (angle: Angle2D) -> Angle2D {
        return angle
    }
  public static func + (lhs: Angle2D, rhs: Angle2D) -> Angle2D {
        return Angle2D(radians: lhs.radians + rhs.radians)
    }
  public static func += (lhs: inout Angle2D, rhs: Angle2D) {
        lhs = lhs + rhs
    }
  public static func - (lhs: Angle2D, rhs: Angle2D) -> Angle2D {
        return Angle2D(radians: lhs.radians - rhs.radians)
    }
  public static func -= (lhs: inout Angle2D, rhs: Angle2D) {
        lhs = lhs - rhs
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D {
  public static func * (lhs: ScaledPose3D, rhs: Pose3D) -> ScaledPose3D {
        return __SPScaledPose3DConcatenation(lhs, rhs)
    }
  public static func * (lhs: ScaledPose3D, rhs: ScaledPose3D) -> ScaledPose3D {
        return __SPScaledPose3DConcatenation(lhs, rhs)
    }
  public static func * (lhs: Pose3D, rhs: ScaledPose3D) -> ScaledPose3D {
        return __SPScaledPose3DConcatenation(lhs, rhs)
    }
  public static func *= (lhs: inout ScaledPose3D, rhs: ScaledPose3D) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D {
  public init(position: Point3D = .zero, rotation: Rotation3D, scale: Swift.Double = 1) {
        
        self = __SPScaledPose3DMake(position, rotation, scale)
    }
  public init(position: simd.simd_double3 = .zero, rotation: simd.simd_quatd, scale: Swift.Double = 1) {
        
        self = __SPScaledPose3DMakeWithVector(position, rotation, scale)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf, scale: Swift.Float = 1) {
        
        let quaternion = simd_quatd(vector: simd_double(rotation.vector))
        
        self = __SPScaledPose3DMakeWithVector(simd_double(position),
                                              quaternion,
                                              Double(scale))
    }
  public init(position: Point3D = .zero, target: Point3D, scale: Swift.Double = 1, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = __SPScaledPose3DMakeLookAt(position, target, scale, up)
    }
  public init(forward: Vector3D, scale: Swift.Double = 1, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = __SPScaledPose3DMakeLookAt(forward, scale, up)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: AffineTransform3D) {
        
        let p = __SPScaledPose3DMakeWithAffineTransform(transform)
        
        if __SPScaledPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: ProjectiveTransform3D) {
        
        let t = __SPScaledPose3DMakeWithProjectiveTransform(transform)
        
        if __SPScaledPose3DIsValid(t) {
            self = t
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_double4x4) {
        
        let p = __SPScaledPose3DMakeWith4x4Matrix(matrix)
        
        if __SPScaledPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_float4x4) {
        
        let m = simd_double4x4(simd_double(matrix.columns.0),
                               simd_double(matrix.columns.1),
                               simd_double(matrix.columns.2),
                               simd_double(matrix.columns.3))
        
        let p = __SPScaledPose3DMakeWith4x4Matrix(m)
        
        if __SPScaledPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  public var matrix: simd.simd_double4x4 {
    get {
        return __SPScaledPose3DGet4x4Matrix(self)
    }
  }
}
