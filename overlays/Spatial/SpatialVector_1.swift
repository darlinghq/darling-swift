import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat : @unchecked Swift.Sendable {
  public static var right: Spatial.Vector3DFloat {
      return Vector3DFloat(x: 1, y: 0, z: 0)
  }
  public static var up: Spatial.Vector3DFloat {
      return Vector3DFloat(x: 0, y: 1, z: 0)
  }
  public static var forward: Spatial.Vector3DFloat {
      return Vector3DFloat(x: 0, y: 0, z: 1)
  }
  @inlinable public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
      self = .zero
      self.vector = simd_float3(x, y, z)
  }
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ size: Spatial.Size3DFloat) {
      self = .zero
      self.vector = size.vector
  }
  @inlinable public init(_ point: Spatial.Point3DFloat) {
      self = .zero
      self.vector = point.vector
  }
  @inlinable public init(_ axis: Spatial.RotationAxis3DFloat) {
      self = .zero
      self.vector = axis.vector
  }
  @inlinable public func dot(_ other: Spatial.Vector3DFloat) -> Swift.Float {
      return _spDotF(vector, other.vector)
  }
  @inlinable public func cross(_ other: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spCrossF(vector, other.vector))
  }
  @inlinable public var normalized: Spatial.Vector3DFloat {
      return _spVectorF(_spNormalizeF(vector))
  }
  @inlinable public mutating func normalize() {
      self = normalized
  }
  @inlinable public func projected(_ other: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(other.vector * (_spDotF(vector, other.vector) / _spDotF(other.vector, other.vector)))
  }
  @inlinable public func reflected(_ normal: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(vector - normal.vector * (2 * _spDotF(vector, normal.vector)))
  }
  @inlinable public var length: Swift.Float {
      return _spLengthF(vector)
  }
  @inlinable public var lengthSquared: Swift.Float {
      return _spDotF(vector, vector)
  }
  @inlinable public func applying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spLinF(transform.matrix, vector))
  }
  @inlinable public func applying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spProjVectorF(transform.matrix, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Vector3DFloat {
      let m = transform.matrix
      return _spVectorF(_spInvApply3F(m.columns.0, m.columns.1, m.columns.2, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Vector3DFloat {
      let u = _spUpperF(transform.matrix)
      return _spVectorF(_spInvApply3F(u.0, u.1, u.2, vector))
  }
  public func applying(_ pose: Spatial.Pose3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(pose.rotation.quaternion.vector, vector))
  }
  public func unapplying(_ pose: Spatial.Pose3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(_spQInvF(pose.rotation.quaternion.vector), vector))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale)
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(_spQInvF(scaledPose.rotation.quaternion.vector), vector / scaledPose.scale))
  }
  @inlinable public func rotated(by rotation: Spatial.Rotation3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(rotation.quaternion.vector, vector))
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatf) -> Spatial.Vector3DFloat {
      return _spVectorF(_spQActF(quaternion.vector, vector))
  }
  @inlinable public func rotation(to other: Spatial.Vector3DFloat) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQBetweenF(vector, other.vector))
  }
  @inlinable public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Spatial.Vector3DFloat {
      return _spVectorF(vector * simd_float3(x, y, z))
  }
  @inlinable public func scaled(by size: Spatial.Size3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(vector * size.vector)
  }
  @inlinable public func uniformlyScaled(by scale: Swift.Float) -> Spatial.Vector3DFloat {
      return _spVectorF(vector * scale)
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Vector3DFloat {
      let p = __spShear(shear)
      return _spVectorF(_spShearF(vector, p.0, Float(p.1), Float(p.2)))
  }
  @usableFromInline
  internal func _shear(shearFunc: (Spatial.Vector3DFloat, Spatial.Axis3D, Swift.Float, Swift.Float) -> Spatial.Vector3DFloat, shear: Spatial.AxisWithFactors) -> Spatial.Vector3DFloat {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), Float(p.1), Float(p.2))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Vector3D {
  public init(_ coords: Spatial.SphericalCoordinates3D) {
      self = .zero
      self.vector = _spFromSpherical(coords.radius, coords.inclination.radians, coords.azimuth.radians)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  public init(_ coords: Spatial.SphericalCoordinates3DFloat) {
      self = .zero
      self.vector = _spFromSphericalF(coords.radius, coords.inclination.radians, coords.azimuth.radians)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self = .zero
      self.vector = simd_float3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3D {
  public init(_ source: simd.simd_packed_double4) {
      self = .zero
      self.vector = simd_double3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  @inlinable public init(_ xyz: simd.simd_double3) {
      self.init()
      self.vector = simd_float3(xyz)
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Float(x), y: Float(y), z: Float(z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = simd_double3(xyz)
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Double(x), y: Double(y), z: Double(z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D : @unchecked Swift.Sendable {
  public static var right: Spatial.Vector3D {
      return Vector3D(x: 1, y: 0, z: 0)
  }
  public static var up: Spatial.Vector3D {
      return Vector3D(x: 0, y: 1, z: 0)
  }
  public static var forward: Spatial.Vector3D {
      return Vector3D(x: 0, y: 0, z: 1)
  }
  @inlinable public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
      self = .zero
      self.vector = simd_double3(x, y, z)
  }
  @inlinable public init(_ xyz: simd.simd_double3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ size: Spatial.Size3D) {
      self = .zero
      self.vector = size.vector
  }
  @inlinable public init(_ point: Spatial.Point3D) {
      self = .zero
      self.vector = point.vector
  }
  @inlinable public init(_ axis: Spatial.RotationAxis3D) {
      self = .zero
      self.vector = axis.vector
  }
  @inlinable public func dot(_ other: Spatial.Vector3D) -> Swift.Double {
      return _spDot(vector, other.vector)
  }
  @inlinable public func cross(_ other: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(_spCross(vector, other.vector))
  }
  @inlinable public var normalized: Spatial.Vector3D {
      return _spVector(_spNormalize(vector))
  }
  @inlinable public mutating func normalize() {
      self = normalized
  }
  @inlinable public func projected(_ other: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(other.vector * (_spDot(vector, other.vector) / _spDot(other.vector, other.vector)))
  }
  @inlinable public func reflected(_ normal: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(vector - normal.vector * (2 * _spDot(vector, normal.vector)))
  }
  @inlinable public var length: Swift.Double {
      return _spLength(vector)
  }
  @inlinable public var lengthSquared: Swift.Double {
      return _spDot(vector, vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3D {
  public init(_ vector: Spatial.Vector3DFloat) {
      self = .zero
      self.vector = simd_double3(vector.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  public init(_ vector: Spatial.Vector3D) {
      self = .zero
      self.vector = simd_float3(vector.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  public static func lerp(from: Spatial.Vector3DFloat, to: Spatial.Vector3DFloat, t: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(from.vector + t.vector * (to.vector - from.vector))
  }
  public static func smoothstep(edge0: Spatial.Vector3DFloat, edge1: Spatial.Vector3DFloat, x: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      let r = (x.vector - edge0.vector) / (edge1.vector - edge0.vector)
      let s = pointwiseMin(pointwiseMax(r, simd_float3(repeating: 0)), simd_float3(repeating: 1))
      return _spVectorF(s * s * (3 - 2 * s))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public func applying(_ transform: Spatial.AffineTransform3D) -> Spatial.Vector3D {
      return _spVector(_spLin(transform.matrix, vector))
  }
  @inlinable public func applying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Vector3D {
      return _spVector(_spProjVector(transform.matrix, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3D) -> Spatial.Vector3D {
      let m = transform.matrix
      return _spVector(_spInvApply3(m.columns.0, m.columns.1, m.columns.2, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Vector3D {
      let u = _spUpper(transform.matrix)
      return _spVector(_spInvApply3(u.0, u.1, u.2, vector))
  }
  public func applying(_ pose: Spatial.Pose3D) -> Spatial.Vector3D {
      return _spVector(_spQAct(pose.rotation.quaternion.vector, vector))
  }
  public func unapplying(_ pose: Spatial.Pose3D) -> Spatial.Vector3D {
      return _spVector(_spQAct(_spQInv(pose.rotation.quaternion.vector), vector))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Vector3D {
  public func applying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Vector3D {
      return _spVector(_spQAct(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale)
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Vector3D {
      return _spVector(_spQAct(_spQInv(scaledPose.rotation.quaternion.vector), vector / scaledPose.scale))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public func rotated(by rotation: Spatial.Rotation3D) -> Spatial.Vector3D {
      return _spVector(_spQAct(rotation.quaternion.vector, vector))
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatd) -> Spatial.Vector3D {
      return _spVector(_spQAct(quaternion.vector, vector))
  }
  @inlinable public func rotation(to other: Spatial.Vector3D) -> Spatial.Rotation3D {
      return _spRot(_spQBetween(vector, other.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Spatial.Vector3D {
      return _spVector(vector * simd_double3(x, y, z))
  }
  @inlinable public func scaled(by size: Spatial.Size3D) -> Spatial.Vector3D {
      return _spVector(vector * size.vector)
  }
  @inlinable public func uniformlyScaled(by scale: Swift.Double) -> Spatial.Vector3D {
      return _spVector(vector * scale)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Vector3D {
      let p = __spShear(shear)
      return _spVector(_spShear(vector, p.0, Double(p.1), Double(p.2)))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3D {
  public static func lerp(from: Spatial.Vector3D, to: Spatial.Vector3D, t: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(from.vector + t.vector * (to.vector - from.vector))
  }
  public static func smoothstep(edge0: Spatial.Vector3D, edge1: Spatial.Vector3D, x: Spatial.Vector3D) -> Spatial.Vector3D {
      let r = (x.vector - edge0.vector) / (edge1.vector - edge0.vector)
      let s = pointwiseMin(pointwiseMax(r, simd_double3(repeating: 0)), simd_double3(repeating: 1))
      return _spVector(s * s * (3 - 2 * s))
  }
}
