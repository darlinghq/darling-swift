import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Primitive3DProtocol where Self.Scalar == Swift.Float {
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
extension Spatial.ClampableWithinRectProtocol where Self.Scalar == Swift.Float {
  @inlinable public mutating func clamp(to rect: Self.Rect) {
      self = clamped(to: rect)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Translatable3DProtocol where Self.Scalar == Swift.Float {
  @inlinable public func translated(by vector: Self.Vector) -> Self {
      return translated(by: vector)
  }
  @inlinable public mutating func translate(by vector: Self.Vector) {
      self = translated(by: vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Scalable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func scaleBy(x: Self.Scalar = 1, y: Self.Scalar = 1, z: Self.Scalar = 1) {
      self = scaledBy(x: x, y: y, z: z)
  }
  public mutating func scale(by scale: Self.Size) {
      self = scaled(by: scale)
  }
  public mutating func uniformlyScale(by scale: Self.Scalar) {
      self = uniformlyScaled(by: scale)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotatable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func rotate(by rotation: Self.Rotation) {
      self = rotated(by: rotation)
  }
  public mutating func rotate(by rotation: Self.Quaternion) {
      self = rotated(by: rotation)
  }
  @available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
  @inlinable public static func * (lhs: Self.Rotation, rhs: Self) -> Self {
      return rhs.rotated(by: lhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Shearable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func shear(_ shear: Self.AxisEnumeration) {
      self = sheared(shear)
  }
  @usableFromInline
  internal func _shear(shearFunc: (Self, Spatial.Axis3D, Swift.Float, Swift.Float) -> Self, shear: Spatial.AxisWithFactorsFloat) -> Self {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), p.1, p.2)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.VolumetricProtocol where Self.Scalar == Swift.Float {
  public mutating func formIntersection(_ other: Self) {
      if let i = intersection(other) { self = i }
  }
  public mutating func formUnion(_ other: Self) {
      self = union(other)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Primitive3D {
  public mutating func apply(_ transform: Spatial.AffineTransform3D) {
      self = applying(transform)
  }
  public mutating func apply(_ transform: Spatial.ProjectiveTransform3D) {
      self = applying(transform)
  }
  public mutating func apply(_ pose: Spatial.Pose3D) {
      self = applying(pose)
  }
  public mutating func unapply(_ transform: Spatial.AffineTransform3D) {
      self = unapplying(transform)
  }
  public mutating func unapply(_ transform: Spatial.ProjectiveTransform3D) {
      self = unapplying(transform)
  }
  public mutating func unapply(_ pose: Spatial.Pose3D) {
      self = unapplying(pose)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Translatable3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public mutating func translate(by size: Spatial.Size3D) {
      self = translated(by: _spVector(size.vector))
  }
  @inlinable public func translated(by vector: Spatial.Vector3D) -> Self {
      return translated(by: vector)
  }
  @inlinable public mutating func translate(by vector: Spatial.Vector3D) {
      self = translated(by: vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Scalable3D {
  public mutating func scaleBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) {
      self = scaledBy(x: x, y: y, z: z)
  }
  public mutating func scale(by scale: Spatial.Size3D) {
      self = scaled(by: scale)
  }
  public mutating func uniformlyScale(by scale: Swift.Double) {
      self = uniformlyScaled(by: scale)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotatable3D {
  public mutating func rotate(by rotation: Spatial.Rotation3D) {
      self = rotated(by: rotation)
  }
  public mutating func rotate(by rotation: simd.simd_quatd) {
      self = rotated(by: rotation)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Shearable3D {
  public mutating func shear(_ shear: Spatial.AxisWithFactors) {
      self = sheared(shear)
  }
  @usableFromInline
  internal func _shear(shearFunc: (Self, Spatial.Axis3D, Swift.Double, Swift.Double) -> Self, shear: Spatial.AxisWithFactors) -> Self {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), p.1, p.2)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Volumetric {
  public mutating func formIntersection(_ other: Self) {
      if let i = intersection(other) { self = i }
  }
  public mutating func formUnion(_ other: Self) {
      self = union(other)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.WorldReferenceCoordinateSpace : Spatial.CoordinateSpace3DFloat {
  public func ancestorFromSpaceTransformFloat() throws -> Spatial.ProjectiveTransform3DFloat {
      return ProjectiveTransform3DFloat()
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransformable3DFloat {
  public func applying(_ transform: Spatial.ProjectiveTransform3D) -> Self {
      return applying(ProjectiveTransform3DFloat(transform))
  }
}

// Coordinate-space chains: mapped spaces and root-from-space transforms.

/// Conversion failures, named as Mac probe X132 P18 observed them (the type is not exported by the SDK dylib).
internal enum SpatialCoordinateConversionError: Error {
    case noSharedAncestor
    case nonInvertibleTransform
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public struct WorldReferenceCoordinateSpace : Spatial.CoordinateSpace3D {
  public var ancestorSpace: Swift.Never? {
    return nil
  }
  public func ancestorFromSpaceTransform() throws -> Spatial.ProjectiveTransform3D {
    return ProjectiveTransform3D()
  }
  @_spi(SpatialInternal) public var coordinateSpaceID: Swift.String? {
    return nil
  }
  @available(iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, macOS 26.0, *)
  public typealias AncestorCoordinateSpace = Swift.Never
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.Never : Spatial.CoordinateSpace3D, Spatial.CoordinateSpace3DFloat {
  public typealias AncestorCoordinateSpace = Swift.Never
  public var ancestorSpace: Swift.Never? {
      return nil
  }
  public func ancestorFromSpaceTransform() throws -> Spatial.ProjectiveTransform3D {
      switch self {}
  }
  public func ancestorFromSpaceTransformFloat() throws -> Spatial.ProjectiveTransform3DFloat {
      switch self {}
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.CoordinateSpace3D where Self == Spatial.WorldReferenceCoordinateSpace {
  public static var worldReference: Spatial.WorldReferenceCoordinateSpace {
      return WorldReferenceCoordinateSpace()
  }
}
