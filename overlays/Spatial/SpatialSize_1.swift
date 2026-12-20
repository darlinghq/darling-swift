import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3D) -> Size3D { _spSize(_spQAct(rotation.quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatd) -> Size3D { _spSize(_spQAct(quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3D) -> Size3D { _spSize(vector * size.vector) }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Double) -> Size3D { _spSize(vector * scale) }
    @_alwaysEmitIntoClient public func union(_ other: Size3D) -> Size3D { _spSize(pointwiseMax(vector, other.vector)) }
    @_alwaysEmitIntoClient public func contains(_ other: Size3D) -> Bool {
        let lo = _spBoxLo(simd_double3(0, 0, 0), vector), hi = _spBoxHi(simd_double3(0, 0, 0), vector)
        return _spInBox(_spBoxLo(simd_double3(0, 0, 0), other.vector), lo, hi) && _spInBox(_spBoxHi(simd_double3(0, 0, 0), other.vector), lo, hi)
    }
    @_alwaysEmitIntoClient public func contains(point: Point3D) -> Bool {
        _spInBox(point.vector, _spBoxLo(simd_double3(0, 0, 0), vector), _spBoxHi(simd_double3(0, 0, 0), vector))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3D) -> Size3D { _spSize(_spLin(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3D) -> Size3D { _spSize(_spProjVector(transform.matrix, vector)) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3DFloat) -> Size3DFloat { _spSizeF(_spQActF(rotation.quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatf) -> Size3DFloat { _spSizeF(_spQActF(quaternion.vector, vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3DFloat) -> Size3DFloat { _spSizeF(vector * size.vector) }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Float) -> Size3DFloat { _spSizeF(vector * scale) }
    @_alwaysEmitIntoClient public func union(_ other: Size3DFloat) -> Size3DFloat { _spSizeF(pointwiseMax(vector, other.vector)) }
    @_alwaysEmitIntoClient public func contains(_ other: Size3DFloat) -> Bool {
        let lo = _spBoxLoF(simd_float3(0, 0, 0), vector), hi = _spBoxHiF(simd_float3(0, 0, 0), vector)
        return _spInBoxF(_spBoxLoF(simd_float3(0, 0, 0), other.vector), lo, hi) && _spInBoxF(_spBoxHiF(simd_float3(0, 0, 0), other.vector), lo, hi)
    }
    @_alwaysEmitIntoClient public func contains(point: Point3DFloat) -> Bool {
        _spInBoxF(point.vector, _spBoxLoF(simd_float3(0, 0, 0), vector), _spBoxHiF(simd_float3(0, 0, 0), vector))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3DFloat) -> Size3DFloat { _spSizeF(_spLinF(transform.matrix, vector)) }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3DFloat) -> Size3DFloat { _spSizeF(_spProjVectorF(transform.matrix, vector)) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self = .zero
      self.vector = simd_float3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3D {
  public init(_ source: simd.simd_packed_double4) {
      self = .zero
      self.vector = simd_double3(source.x, source.y, source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  @inlinable public init(_ xyz: simd.simd_double3) {
      self.init()
      self.vector = simd_float3(xyz)
  }
  @inlinable public init<T>(width: T, height: T, depth: T) where T : Swift.BinaryFloatingPoint {
      self.init(width: Float(width), height: Float(height), depth: Float(depth))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = simd_double3(xyz)
  }
  @inlinable public init<T>(width: T, height: T, depth: T) where T : Swift.BinaryFloatingPoint {
      self.init(width: Double(width), height: Double(height), depth: Double(depth))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  public static var one: Spatial.Size3DFloat {
      return Size3DFloat(width: 1, height: 1, depth: 1)
  }
  @inlinable public init(width: Swift.Float = 0, height: Swift.Float = 0, depth: Swift.Float = 0) {
      self = .zero
      self.vector = simd_float3(width, height, depth)
  }
  @inlinable public init(_ xyz: simd.simd_float3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ point: Spatial.Point3DFloat) {
      self = .zero
      self.vector = point.vector
  }
  @inlinable public init(_ xyz: Spatial.Vector3DFloat) {
      self = .zero
      self.vector = xyz.vector
  }
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Size3DFloat {
      let m = transform.matrix
      return _spSizeF(_spInvApply3F(m.columns.0, m.columns.1, m.columns.2, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Size3DFloat {
      let u = _spUpperF(transform.matrix)
      return _spSizeF(_spInvApply3F(u.0, u.1, u.2, vector))
  }
  public func applying(_ pose: Spatial.Pose3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(_spQActF(pose.rotation.quaternion.vector, vector))
  }
  public func unapplying(_ pose: Spatial.Pose3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(_spQActF(_spQInvF(pose.rotation.quaternion.vector), vector))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(_spQActF(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale)
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(_spQActF(_spQInvF(scaledPose.rotation.quaternion.vector), vector / scaledPose.scale))
  }
  @inlinable public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Spatial.Size3DFloat {
      return _spSizeF(vector * simd_float3(x, y, z))
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Size3DFloat {
      let p = __spShear(shear)
      return _spSizeF(_spShearF(vector, p.0, Float(p.1), Float(p.2)))
  }
  @usableFromInline
  internal func _shear(shearFunc: (Spatial.Size3DFloat, Spatial.Axis3D, Swift.Float, Swift.Float) -> Spatial.Size3DFloat, shear: Spatial.AxisWithFactors) -> Spatial.Size3DFloat {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), Float(p.1), Float(p.2))
  }
  public var size: Spatial.Size3DFloat {
      return self
  }
  @inlinable public func contains(anyOf points: [Spatial.Point3DFloat]) -> Swift.Bool {
      let lo = _spBoxLoF(simd_float3(0, 0, 0), vector), hi = _spBoxHiF(simd_float3(0, 0, 0), vector)
      return points.contains { _spInBoxF($0.vector, lo, hi) }
  }
  @inlinable public func intersection(_ other: Spatial.Size3DFloat) -> Spatial.Size3DFloat? {
      let m = pointwiseMin(vector, other.vector)
      return m.x >= 0 && m.y >= 0 && m.z >= 0 ? _spSizeF(m) : nil
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  public static var one: Spatial.Size3D {
      return Size3D(width: 1, height: 1, depth: 1)
  }
  @inlinable public init(width: Swift.Double = 0, height: Swift.Double = 0, depth: Swift.Double = 0) {
      self = .zero
      self.vector = simd_double3(width, height, depth)
  }
  @inlinable public init(_ xyz: simd.simd_double3) {
      self = .zero
      self.vector = xyz
  }
  @inlinable public init(_ point: Spatial.Point3D) {
      self = .zero
      self.vector = point.vector
  }
  @inlinable public init(_ xyz: Spatial.Vector3D) {
      self = .zero
      self.vector = xyz.vector
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3D {
  public init(_ size: Spatial.Size3DFloat) {
      self = .zero
      self.vector = simd_double3(size.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  public init(_ size: Spatial.Size3D) {
      self = .zero
      self.vector = simd_float3(size.vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @available(*, deprecated, renamed: "vector")
  @inlinable public var simd: simd.simd_double3 {
    get {
        return vector
    }
    set {
        vector = newValue
    }
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @available(*, deprecated, renamed: "contains(anyOf:)")
  @inlinable public func containsAny(of points: [Spatial.Point3D]) -> Swift.Bool {
      return contains(anyOf: points)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3D) -> Spatial.Size3D {
      let m = transform.matrix
      return _spSize(_spInvApply3(m.columns.0, m.columns.1, m.columns.2, vector))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Size3D {
      let u = _spUpper(transform.matrix)
      return _spSize(_spInvApply3(u.0, u.1, u.2, vector))
  }
  public func applying(_ pose: Spatial.Pose3D) -> Spatial.Size3D {
      return _spSize(_spQAct(pose.rotation.quaternion.vector, vector))
  }
  public func unapplying(_ pose: Spatial.Pose3D) -> Spatial.Size3D {
      return _spSize(_spQAct(_spQInv(pose.rotation.quaternion.vector), vector))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Size3D {
  public func applying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Size3D {
      return _spSize(_spQAct(scaledPose.rotation.quaternion.vector, vector) * scaledPose.scale)
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Size3D {
      return _spSize(_spQAct(_spQInv(scaledPose.rotation.quaternion.vector), vector / scaledPose.scale))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Spatial.Size3D {
      return _spSize(vector * simd_double3(x, y, z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Size3D {
      let p = __spShear(shear)
      return _spSize(_spShear(vector, p.0, Double(p.1), Double(p.2)))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  public var size: Spatial.Size3D {
      return self
  }
  @inlinable public func contains(anyOf points: [Spatial.Point3D]) -> Swift.Bool {
      let lo = _spBoxLo(simd_double3(0, 0, 0), vector), hi = _spBoxHi(simd_double3(0, 0, 0), vector)
      return points.contains { _spInBox($0.vector, lo, hi) }
  }
  @inlinable public func intersection(_ other: Spatial.Size3D) -> Spatial.Size3D? {
      let m = pointwiseMin(vector, other.vector)
      return m.x >= 0 && m.y >= 0 && m.z >= 0 ? _spSize(m) : nil
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable prefix public static func - (size: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(-size.vector)
  }
  @inlinable public static func + (lhs: Spatial.Size3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(lhs.vector + rhs.vector)
  }
  @inlinable public static func += (lhs: inout Spatial.Size3D, rhs: Spatial.Size3D) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Size3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(lhs.vector - rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Size3D, rhs: Spatial.Size3D) {
      lhs = lhs - rhs
  }
  @inlinable public static func * (lhs: Swift.Double, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(rhs.vector * lhs)
  }
  @inlinable public static func * (lhs: Spatial.Size3D, rhs: Swift.Double) -> Spatial.Size3D {
      return _spSize(lhs.vector * rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Size3D, rhs: Swift.Double) {
      lhs = lhs * rhs
  }
  @inlinable public static func / (lhs: Spatial.Size3D, rhs: Swift.Double) -> Spatial.Size3D {
      return _spSize(lhs.vector / rhs)
  }
  @inlinable public static func /= (lhs: inout Spatial.Size3D, rhs: Swift.Double) {
      lhs = lhs / rhs
  }
  @inlinable public static func * (lhs: Spatial.AffineTransform3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return rhs.applying(lhs)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D {
  @inlinable public static func += (lhs: inout Spatial.Size3D, rhs: Spatial.Vector3D) {
      lhs = _spSize(lhs.vector + rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Size3D, rhs: Spatial.Vector3D) {
      lhs = _spSize(lhs.vector - rhs.vector)
  }
}
