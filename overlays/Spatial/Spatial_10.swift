import Darwin
import simd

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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : SpatialTypeProtocol {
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
extension ScaledPose3D : SpatialTypeProtocol {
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
extension Rotation3D : SpatialTypeProtocol {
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
public protocol Primitive3DProtocol<Scalar> : Rotatable3DProtocol {
  static var zero: Self { get }
  static var infinity: Self { get }
  var isZero: Swift.Bool { get }
  var isFinite: Swift.Bool { get }
  var isNaN: Swift.Bool { get }
  func applying(_ transform: Self.AffineTransform) -> Self
  func applying(_ transform: Self.ProjectiveTransform) -> Self
  func applying(_ pose: Self.Pose) -> Self
  mutating func apply(_ transform: Self.AffineTransform)
  mutating func apply(_ transform: Self.ProjectiveTransform)
  mutating func apply(_ pose: Self.Pose)
  func unapplying(_ transform: Self.AffineTransform) -> Self
  mutating func unapply(_ transform: Self.AffineTransform)
  func unapplying(_ transform: Self.ProjectiveTransform) -> Self
  func unapplying(_ pose: Self.Pose) -> Self
  mutating func unapply(_ transform: Self.ProjectiveTransform)
  mutating func unapply(_ pose: Self.Pose)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Primitive3DProtocol where Self.Scalar == Swift.Float {
  public mutating func apply(_ transform: Self.AffineTransform) {
self = applying(transform)
  }
  public mutating func apply(_ transform: Self.ProjectiveTransform) {
self = applying(transform)
  }
  public mutating func apply(_ pose: Self.Pose) {
self = applying(pose)
  }
  public mutating func unapply(_ transform: Self.AffineTransform) {
self = unapplying(transform)
  }
  public mutating func unapply(_ transform: Self.ProjectiveTransform) {
self = unapplying(transform)
  }
  public mutating func unapply(_ pose: Self.Pose) {
self = unapplying(pose)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : Primitive3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol ClampableWithinRectProtocol<Scalar> : SpatialTypeProtocol {
  func clamped(to rect: Self.Rect) -> Self
  mutating func clamp(to rect: Self.Rect)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ClampableWithinRectProtocol where Self.Scalar == Swift.Float {
  public mutating func clamp(to rect: Self.Rect) {
        self = self.clamped(to: rect)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : ClampableWithinRectProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : ClampableWithinRectProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Translatable3DProtocol<Scalar> : SpatialTypeProtocol {
  func translated(by vector: Self.Vector) -> Self
  mutating func translate(by vector: Self.Vector)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Translatable3DProtocol where Self.Scalar == Swift.Float {
  public func translated(by vector: Self.Vector) -> Self {
        return self.translated(by: vector)
    }
  public mutating func translate(by vector: Self.Vector) {
        self = self.translated(by: vector)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Translatable3DProtocol {
  public func translated(by offset: Vector3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatTranslate(self, offset)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3D : Translatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Scalable3DProtocol<Scalar> : SpatialTypeProtocol {
  func scaledBy(x: Self.Scalar, y: Self.Scalar, z: Self.Scalar) -> Self
  mutating func scaleBy(x: Self.Scalar, y: Self.Scalar, z: Self.Scalar)
  func scaled(by size: Self.Size) -> Self
  mutating func scale(by size: Self.Size)
  func uniformlyScaled(by scale: Self.Scalar) -> Self
  mutating func uniformlyScale(by scale: Self.Scalar)
}
