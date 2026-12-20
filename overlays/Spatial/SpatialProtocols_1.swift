import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol ProjectiveTransformable3D {
  func applying(_ transform: Spatial.ProjectiveTransform3D) -> Self
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol SpatialTypeProtocol<Scalar> : Swift.Decodable, Swift.Encodable, Swift.Equatable {
  associatedtype Scalar : Swift.Numeric where Self.Scalar == Self.AffineTransform.Scalar, Self.AffineTransform.Scalar == Self.Point.Scalar, Self.Point.Scalar == Self.Pose.Scalar, Self.Pose.Scalar == Self.ProjectiveTransform.Scalar, Self.ProjectiveTransform.Scalar == Self.Rect.Scalar, Self.Rect.Scalar == Self.Rotation.Scalar, Self.Rotation.Scalar == Self.Size.Scalar, Self.Size.Scalar == Self.Vector.Scalar
  associatedtype AffineTransform : Spatial.Transform3DProtocol
  associatedtype ProjectiveTransform : Spatial.Transform3DProtocol
  associatedtype Pose : Spatial.Rotatable3DProtocol, Spatial.Translatable3DProtocol
  associatedtype Rect : Spatial.Primitive3DProtocol
  associatedtype Vector : Spatial.Primitive3DProtocol
  associatedtype Point : Spatial.Primitive3DProtocol
  associatedtype Size : Spatial.Primitive3DProtocol
  associatedtype Rotation : Spatial.Rotatable3DProtocol
  associatedtype Quaternion
  associatedtype AxisEnumeration
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Primitive3DProtocol<Scalar> : Spatial.Rotatable3DProtocol {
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
public protocol ClampableWithinRectProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  func clamped(to rect: Self.Rect) -> Self
  mutating func clamp(to rect: Self.Rect)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Translatable3DProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  func translated(by vector: Self.Vector) -> Self
  mutating func translate(by vector: Self.Vector)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Scalable3DProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  func scaledBy(x: Self.Scalar, y: Self.Scalar, z: Self.Scalar) -> Self
  mutating func scaleBy(x: Self.Scalar, y: Self.Scalar, z: Self.Scalar)
  func scaled(by size: Self.Size) -> Self
  mutating func scale(by size: Self.Size)
  func uniformlyScaled(by scale: Self.Scalar) -> Self
  mutating func uniformlyScale(by scale: Self.Scalar)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Rotatable3DProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  func rotated(by rotation: Self.Rotation) -> Self
  mutating func rotate(by rotation: Self.Rotation)
  func rotated(by quaternion: Self.Quaternion) -> Self
  mutating func rotate(by quaternion: Self.Quaternion)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Shearable3DProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  func sheared(_ shear: Self.AxisEnumeration) -> Self
  mutating func shear(_ shear: Self.AxisEnumeration)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Transform3DProtocol : Spatial.SpatialTypeProtocol {
  init(shear: Self.AxisEnumeration)
  init(scale: Self.Size)
  init(rotation: Self.Rotation)
  init(translation: Self.Vector)
  init(scale: Self.Size, rotation: Self.Rotation, translation: Self.Vector)
  var isIdentity: Swift.Bool { get }
  static var identity: Self { get }
  var isTranslation: Swift.Bool { get }
  var isUniform: Swift.Bool { get }
  func isUniform(overDimensions: Spatial.Dimension3DSet) -> Swift.Bool
  var isRectilinear: Swift.Bool { get }
  func concatenating(_ transform: Self) -> Self
  var inverse: Self? { get }
  func isApproximatelyEqual(to other: Self, tolerance: Self.Scalar) -> Swift.Bool
  var translation: Self.Vector { get set }
  var rotation: Self.Rotation? { get }
  mutating func flip(along axis: Spatial.Axis3D)
  func flipped(along axis: Spatial.Axis3D) -> Self
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol VolumetricProtocol<Scalar> : Spatial.SpatialTypeProtocol {
  var size: Self.Size { get }
  func contains(_ other: Self) -> Swift.Bool
  func contains(point: Self.Point) -> Swift.Bool
  func union(_ other: Self) -> Self
  func intersection(_ other: Self) -> Self?
  mutating func formIntersection(_ other: Self)
  mutating func formUnion(_ other: Self)
  func contains(anyOf points: [Self.Point]) -> Swift.Bool
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpaceValue3D<Value> {
  associatedtype Value : Spatial.ProjectiveTransformable3D
  func resolve<Space>(in otherSpace: Space) throws -> Self.Value where Space : Spatial.CoordinateSpace3D
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpace3D {
  associatedtype AncestorCoordinateSpace : Spatial.CoordinateSpace3D
  var ancestorSpace: Self.AncestorCoordinateSpace? { get }
  func ancestorFromSpaceTransform() throws -> Spatial.ProjectiveTransform3D
  func transform(from targetCoordinateSpace: Self) throws -> Spatial.ProjectiveTransform3D
  @_spi(SpatialInternal) var coordinateSpaceID: Swift.String? { get }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3D {
  @_spi(SpatialInternal) public var coordinateSpaceID: Swift.String? {
    return nil
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Primitive3D : Swift.Decodable, Swift.Encodable, Swift.Equatable {
  static var zero: Self { get }
  static var infinity: Self { get }
  var isZero: Swift.Bool { get }
  var isFinite: Swift.Bool { get }
  var isNaN: Swift.Bool { get }
  func applying(_ transform: Spatial.AffineTransform3D) -> Self
  func applying(_ transform: Spatial.ProjectiveTransform3D) -> Self
  func applying(_ pose: Spatial.Pose3D) -> Self
  mutating func apply(_ transform: Spatial.AffineTransform3D)
  mutating func apply(_ transform: Spatial.ProjectiveTransform3D)
  mutating func apply(_ pose: Spatial.Pose3D)
  func unapplying(_ transform: Spatial.AffineTransform3D) -> Self
  mutating func unapply(_ transform: Spatial.AffineTransform3D)
  func unapplying(_ transform: Spatial.ProjectiveTransform3D) -> Self
  func unapplying(_ pose: Spatial.Pose3D) -> Self
  mutating func unapply(_ transform: Spatial.ProjectiveTransform3D)
  mutating func unapply(_ pose: Spatial.Pose3D)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Translatable3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  func translated(by size: Spatial.Size3D) -> Self
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  mutating func translate(by size: Spatial.Size3D)
  func translated(by vector: Spatial.Vector3D) -> Self
  mutating func translate(by vector: Spatial.Vector3D)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Scalable3D {
  func scaledBy(x: Swift.Double, y: Swift.Double, z: Swift.Double) -> Self
  mutating func scaleBy(x: Swift.Double, y: Swift.Double, z: Swift.Double)
  func scaled(by size: Spatial.Size3D) -> Self
  mutating func scale(by size: Spatial.Size3D)
  func uniformlyScaled(by scale: Swift.Double) -> Self
  mutating func uniformlyScale(by scale: Swift.Double)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Rotatable3D {
  func rotated(by rotation: Spatial.Rotation3D) -> Self
  mutating func rotate(by rotation: Spatial.Rotation3D)
  func rotated(by quaternion: simd.simd_quatd) -> Self
  mutating func rotate(by quaternion: simd.simd_quatd)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Shearable3D {
  func sheared(_ shear: Spatial.AxisWithFactors) -> Self
  mutating func shear(_ shear: Spatial.AxisWithFactors)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Volumetric {
  var size: Spatial.Size3D { get }
  func contains(_ other: Self) -> Swift.Bool
  func contains(point: Spatial.Point3D) -> Swift.Bool
  func union(_ other: Self) -> Self
  func intersection(_ other: Self) -> Self?
  mutating func formIntersection(_ other: Self)
  mutating func formUnion(_ other: Self)
  @available(*, deprecated, renamed: "contains(anyOf:)")
  func containsAny(of points: [Spatial.Point3D]) -> Swift.Bool
  func contains(anyOf points: [Spatial.Point3D]) -> Swift.Bool
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpace3DFloat : Spatial.CoordinateSpace3D where Self.AncestorCoordinateSpace : Spatial.CoordinateSpace3DFloat {
  func ancestorFromSpaceTransformFloat() throws -> Spatial.ProjectiveTransform3DFloat
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol ProjectiveTransformable3DFloat : Spatial.ProjectiveTransformable3D {
  func applying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Self
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3D {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> Spatial.ProjectiveTransform3D) -> some Spatial.CoordinateSpace3D {
      return __SPMappedSpace(base: self, map: baseFromMapTransform)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3DFloat {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> Spatial.ProjectiveTransform3DFloat) -> some Spatial.CoordinateSpace3DFloat {
      return __SPMappedSpaceFloat(base: self, map: baseFromMapTransform)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3D {
  public func transform<Space>(from target: Space) throws -> Spatial.ProjectiveTransform3D where Space : Spatial.CoordinateSpace3D {
      return try __spTransform(self, from: target)
  }
  public func convert<T, Space>(value: T, to targetCoordinateSpace: Space) throws -> T where T : Spatial.ProjectiveTransformable3D, Space : Spatial.CoordinateSpace3D {
      return value.applying(try __spTransform(targetCoordinateSpace, from: self))
  }
  public func convert<T, Space>(value: T, from sourceCoordinateSpace: Space) throws -> T where T : Spatial.ProjectiveTransformable3D, Space : Spatial.CoordinateSpace3D {
      return value.applying(try __spTransform(self, from: sourceCoordinateSpace))
  }
  public func convert<T>(value: T, to targetCoordinateSpace: Self) throws -> T where T : Spatial.ProjectiveTransformable3D {
      return value.applying(try __spTransform(targetCoordinateSpace, from: self))
  }
  public func convert<T>(value: T, from targetCoordinateSpace: Self) throws -> T where T : Spatial.ProjectiveTransformable3D {
      return value.applying(try __spTransform(self, from: targetCoordinateSpace))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3D {
  public func transform(from target: Self) throws -> Spatial.ProjectiveTransform3D {
      return try __spTransform(self, from: target)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3DFloat {
  public func ancestorFromSpaceTransform() throws -> Spatial.ProjectiveTransform3D {
      return ProjectiveTransform3D(try ancestorFromSpaceTransformFloat())
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3DFloat {
  public func transform<Space>(from target: Space) throws -> Spatial.ProjectiveTransform3DFloat where Space : Spatial.CoordinateSpace3DFloat {
      return try __spTransformFloat(self, from: target)
  }
  public func convert<T, Space>(value: T, to targetCoordinateSpace: Space) throws -> T where T : Spatial.ProjectiveTransformable3DFloat, Space : Spatial.CoordinateSpace3DFloat {
      return value.applying(try __spTransformFloat(targetCoordinateSpace, from: self))
  }
  public func convert<T, Space>(value: T, from sourceCoordinateSpace: Space) throws -> T where T : Spatial.ProjectiveTransformable3DFloat, Space : Spatial.CoordinateSpace3DFloat {
      return value.applying(try __spTransformFloat(self, from: sourceCoordinateSpace))
  }
}

// Coordinate-space chains: mapped spaces and root-from-space transforms.

/// Thrown when two coordinate spaces share no root, or the target space's root transform is singular.
internal enum __SPSpaceError: Error {
    case unrelatedSpaces
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal struct __SPMappedSpace<Base: CoordinateSpace3D>: CoordinateSpace3D {
    let base: Base
    let map: (Base) -> ProjectiveTransform3D
    var ancestorSpace: Base? { base }
    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D { map(base) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal struct __SPMappedSpaceFloat<Base: CoordinateSpace3DFloat>: CoordinateSpace3DFloat {
    let base: Base
    let map: (Base) -> ProjectiveTransform3DFloat
    var ancestorSpace: Base? { base }
    func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat { map(base) }
}

/// Root-from-space transform along the ancestor chain, and the root's type.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal func __spRootFrom<S: CoordinateSpace3D>(_ s: S) throws -> (ProjectiveTransform3D, ObjectIdentifier) {
    guard let parent = s.ancestorSpace else { return (ProjectiveTransform3D(), ObjectIdentifier(S.self)) }
    let up = try __spRootFrom(parent)
    return (up.0 * (try s.ancestorFromSpaceTransform()), up.1)
}

/// The transform mapping coordinates in b to coordinates in a.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal func __spTransform<A: CoordinateSpace3D, B: CoordinateSpace3D>(_ a: A, from b: B) throws -> ProjectiveTransform3D {
    let ra = try __spRootFrom(a), rb = try __spRootFrom(b)
    guard ra.1 == rb.1, let inverse = ra.0.inverse else { throw __SPSpaceError.unrelatedSpaces }
    return inverse * rb.0
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal func __spRootFromFloat<S: CoordinateSpace3DFloat>(_ s: S) throws -> (ProjectiveTransform3DFloat, ObjectIdentifier) {
    guard let parent = s.ancestorSpace else { return (ProjectiveTransform3DFloat(), ObjectIdentifier(S.self)) }
    let up = try __spRootFromFloat(parent)
    return (up.0 * (try s.ancestorFromSpaceTransformFloat()), up.1)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
internal func __spTransformFloat<A: CoordinateSpace3DFloat, B: CoordinateSpace3DFloat>(_ a: A, from b: B) throws -> ProjectiveTransform3DFloat {
    let ra = try __spRootFromFloat(a), rb = try __spRootFromFloat(b)
    guard ra.1 == rb.1, let inverse = ra.0.inverse else { throw __SPSpaceError.unrelatedSpaces }
    return inverse * rb.0
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@inlinable public func * <T>(lhs: Spatial.Rotation3D, rhs: T) -> T where T : Spatial.Rotatable3D {
    return rhs.rotated(by: lhs)
}
