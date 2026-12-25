import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
    @_alwaysEmitIntoClient public func clamped(to rect: Rect3D) -> Point3D {
        _spPoint(pointwiseMin(pointwiseMax(vector, _spBoxLo(rect.origin.vector, rect.size.vector)), _spBoxHi(rect.origin.vector, rect.size.vector)))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3D) -> Point3D { _spPoint(_spQAct(rotation.quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatd) -> Point3D { _spPoint(_spQAct(quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3D) -> Point3D { _spPoint(self.vector + vector.vector) }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3D) -> Point3D { _spPoint(_spAffinePoint(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3D) -> Point3D { _spPoint(_spProjPoint(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func unapplying(_ transform: AffineTransform3D) -> Point3D {
        guard let inverse = _spAffineInverse(transform.matrix) else {
            let lane = (simd_double3(repeating: .infinity) * vector).sum() + .infinity
            return _spPoint(simd_double3(repeating: lane))
        }
        return _spPoint(_spAffinePoint(inverse, vector))
    }
    @_alwaysEmitIntoClient public func unapplying(_ transform: ProjectiveTransform3D) -> Point3D {
        guard let inverse = _spInverse44(transform.matrix) else { return .infinity }
        return _spPoint(_spProjPoint(inverse, vector))
    }
    @_alwaysEmitIntoClient public func rotation(to other: Point3D) -> Rotation3D { _spRot(_spQBetween(vector, other.vector)) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
    @_alwaysEmitIntoClient public func clamped(to rect: Rect3DFloat) -> Point3DFloat {
        _spPointF(pointwiseMin(pointwiseMax(vector, _spBoxLoF(rect.origin.vector, rect.size.vector)), _spBoxHiF(rect.origin.vector, rect.size.vector)))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3DFloat) -> Point3DFloat { _spPointF(_spQActF(rotation.quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatf) -> Point3DFloat { _spPointF(_spQActF(quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3DFloat) -> Point3DFloat { _spPointF(self.vector + vector.vector) }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3DFloat) -> Point3DFloat { _spPointF(_spAffinePointF(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat { _spPointF(_spProjPointF(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func unapplying(_ transform: AffineTransform3DFloat) -> Point3DFloat {
        guard let inverse = _spAffineInverseF(transform.matrix) else {
            let lane = (simd_float3(repeating: .infinity) * vector).sum() + .infinity
            return _spPointF(simd_float3(repeating: lane))
        }
        return _spPointF(_spAffinePointF(inverse, vector))
    }
    @_alwaysEmitIntoClient public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Point3DFloat {
        guard let inverse = _spInverse44F(transform.matrix) else { return .infinity }
        return _spPointF(_spProjPointF(inverse, vector))
    }
    @_alwaysEmitIntoClient public func rotation(to other: Point3DFloat) -> Rotation3DFloat { _spRotF(_spQBetweenF(vector, other.vector)) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
    @_alwaysEmitIntoClient public func distance(to other: Point3D) -> Double { _spLength(other.vector - vector) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
      self = .zero
      self.vector = simd_double3(x, y, z)
  }
  @inlinable public init(_ xyz: simd.simd_double3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ xyz: Spatial.Vector3D) {
      self = .zero
      self.vector = xyz.vector
  }
  @inlinable public init(_ size: Spatial.Size3D) {
      self = .zero
      self.vector = size.vector
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Point3D {
  public init(_ coords: Spatial.SphericalCoordinates3D) {
      self = .zero
      self.vector = _spFromSpherical(coords.radius, coords.inclination.radians, coords.azimuth.radians)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat {
  public init(_ coords: Spatial.SphericalCoordinates3DFloat) {
      self = .zero
      self.vector = _spFromSphericalF(coords.radius, coords.inclination.radians, coords.azimuth.radians)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self = .zero
      self.vector = simd_float3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3D {
  public init(_ source: simd.simd_packed_double4) {
      self = .zero
      self.vector = simd_double3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat {
  @inlinable public init(_ xyz: simd.simd_double3) {
      self.init()
      self.vector = simd_float3(xyz)
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Float(x), y: Float(y), z: Float(z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = simd_double3(xyz)
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Double(x), y: Double(y), z: Double(z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3D {
  public init(_ point: Spatial.Point3DFloat) {
      self = .zero
      self.vector = simd_double3(point.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat {
  public init(_ point: Spatial.Point3D) {
      self = .zero
      self.vector = simd_float3(point.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat {
  @inlinable public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
      self = .zero
      self.vector = simd_float3(x, y, z)
  }
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ xyz: Spatial.Vector3DFloat) {
      self = .zero
      self.vector = xyz.vector
  }
  @inlinable public init(_ size: Spatial.Size3DFloat) {
      self = .zero
      self.vector = size.vector
  }
  public func applying(_ pose: Spatial.Pose3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(_spQActF(pose.rotation.quaternion.vector, vector) + pose.position.vector)
  }
  public func unapplying(_ pose: Spatial.Pose3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(_spQActF(_spQInvF(pose.rotation.quaternion.vector), vector - pose.position.vector))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(_spQActF(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale + scaledPose.position.vector)
  }
  public func unapplying(_ pose: Spatial.ScaledPose3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(_spQActF(_spQInvF(pose.rotation.quaternion.vector), (vector - pose.position.vector) / pose.scale))
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.Point3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear3F(vector, other.vector, tolerance)
  }
  public func distance(to other: Spatial.Point3DFloat) -> Swift.Float {
      return _spLengthF(other.vector - vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @available(*, deprecated, renamed: "vector")
  @inlinable public var simd: simd.simd_double3 {
    get {
        return vector
    }
    set {
        vector = newValue
    }
  }
  @available(*, deprecated, message: "This property is deprecated")
  @inlinable public var origin: Spatial.Point3D {
      return self
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.Point3D {
      return _spPoint(vector + size.vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public mutating func clamp(to rect: Spatial.Rect3D) {
      self = clamped(to: rect)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  public func applying(_ pose: Spatial.Pose3D) -> Spatial.Point3D {
      return _spPoint(_spQAct(pose.rotation.quaternion.vector, vector) + pose.position.vector)
  }
  public func unapplying(_ pose: Spatial.Pose3D) -> Spatial.Point3D {
      return _spPoint(_spQAct(_spQInv(pose.rotation.quaternion.vector), vector - pose.position.vector))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Point3D {
  public func applying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Point3D {
      return _spPoint(_spQAct(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale + scaledPose.position.vector)
  }
  public func unapplying(_ pose: Spatial.ScaledPose3D) -> Spatial.Point3D {
      return _spPoint(_spQAct(_spQInv(pose.rotation.quaternion.vector), (vector - pose.position.vector) / pose.scale))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Point3D {
  @inlinable public func isApproximatelyEqual(to other: Spatial.Point3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear3(vector, other.vector, tolerance)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Point3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public static func + (lhs: Spatial.Point3D, rhs: Spatial.Size3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector + rhs.vector)
  }
  @inlinable public static func += (lhs: inout Spatial.Point3D, rhs: Spatial.Size3D) {
      lhs = lhs + rhs
  }
  @inlinable public static func + (lhs: Spatial.Size3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector + rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Point3D, rhs: Spatial.Size3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector - rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Point3D, rhs: Spatial.Size3D) {
      lhs = lhs - rhs
  }
  @inlinable public static func - (lhs: Spatial.Size3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector - rhs.vector)
  }
  @inlinable prefix public static func - (point: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(-point.vector)
  }
  @inlinable public static func * (lhs: Swift.Double, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(rhs.vector * lhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Point3D, rhs: Swift.Double) {
      lhs = lhs * rhs
  }
  @inlinable public static func * (lhs: Spatial.Point3D, rhs: Swift.Double) -> Spatial.Point3D {
      return _spPoint(lhs.vector * rhs)
  }
  @inlinable public static func / (lhs: Spatial.Point3D, rhs: Swift.Double) -> Spatial.Point3D {
      return _spPoint(lhs.vector / rhs)
  }
  @inlinable public static func /= (lhs: inout Spatial.Point3D, rhs: Swift.Double) {
      lhs = lhs / rhs
  }
  @inlinable public static func * (lhs: Spatial.AffineTransform3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return rhs.applying(lhs)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public static func - (lhs: Spatial.Point3D, rhs: Spatial.Point3D) -> Spatial.Vector3D {
      return _spVector(lhs.vector - rhs.vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Point3D {
  @inlinable public static func += (lhs: inout Spatial.Point3D, rhs: Spatial.Vector3D) {
      lhs = _spPoint(lhs.vector + rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Point3D, rhs: Spatial.Vector3D) {
      lhs = _spPoint(lhs.vector - rhs.vector)
  }
}
