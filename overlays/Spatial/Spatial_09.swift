import Darwin
import simd

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func cos(_ angle: Angle2D) -> Swift.Double {
    return spAngle_cos(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func sin(_ angle: Angle2D) -> Swift.Double {
    return spAngle_sin(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func tan(_ angle: Angle2D) -> Swift.Double {
    return spAngle_tan(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func cosh(_ angle: Angle2D) -> Swift.Double {
    return spAngle_cosh(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func sinh(_ angle: Angle2D) -> Swift.Double {
    return spAngle_sinh(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func tanh(_ angle: Angle2D) -> Swift.Double {
    return spAngle_tanh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2D : Swift.Comparable {
  public static func < (lhs: Angle2D, rhs: Angle2D) -> Swift.Bool {
return lhs.radians < rhs.radians
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> ProjectiveTransform3D) -> some CoordinateSpace3D {
return spTransformedCoordinateSpace(base: self, baseFromMapTransform: baseFromMapTransform)
  }
  
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3DFloat {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> ProjectiveTransform3DFloat) -> some CoordinateSpace3DFloat {
return spTransformedCoordinateSpaceFloat(base: self, baseFromMapTransform: baseFromMapTransform)
  }
  
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol SpatialTypeProtocol<Scalar> : Swift.Decodable, Swift.Encodable, Swift.Equatable {
  associatedtype Scalar : Swift.Numeric where Self.Scalar == Self.AffineTransform.Scalar, Self.AffineTransform.Scalar == Self.Point.Scalar, Self.Point.Scalar == Self.Pose.Scalar, Self.Pose.Scalar == Self.ProjectiveTransform.Scalar, Self.ProjectiveTransform.Scalar == Self.Rect.Scalar, Self.Rect.Scalar == Self.Rotation.Scalar, Self.Rotation.Scalar == Self.Size.Scalar, Self.Size.Scalar == Self.Vector.Scalar
  associatedtype AffineTransform : Transform3DProtocol
  associatedtype ProjectiveTransform : Transform3DProtocol
  associatedtype Pose : Rotatable3DProtocol, Translatable3DProtocol
  associatedtype Rect : Primitive3DProtocol
  associatedtype Vector : Primitive3DProtocol
  associatedtype Point : Primitive3DProtocol
  associatedtype Size : Primitive3DProtocol
  associatedtype Rotation : Rotatable3DProtocol
  associatedtype Quaternion
  associatedtype AxisEnumeration
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3D : SpatialTypeProtocol {
  public typealias Scalar = Swift.Double
  public typealias AffineTransform = AffineTransform3D
  public typealias ProjectiveTransform = ProjectiveTransform3D
  public typealias Pose = Pose3D
  public typealias Rect = Rect3D
  public typealias Vector = Vector3D
  public typealias Point = Point3D
  public typealias Size = Size3D
  public typealias Rotation = Rotation3D
  public typealias Quaternion = simd.simd_quatd
  public typealias AxisEnumeration = AxisWithFactors
}
