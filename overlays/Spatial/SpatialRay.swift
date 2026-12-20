import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D {
    @_alwaysEmitIntoClient public func translated(by vector: Vector3D) -> Ray3D { _spRay(origin.vector + vector.vector, direction.vector) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat {
    @_alwaysEmitIntoClient public func translated(by vector: Vector3DFloat) -> Ray3DFloat { _spRayF(origin.vector + vector.vector, direction.vector) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D {
  public init(origin: Spatial.Point3D = .zero, direction: Spatial.Vector3D) {
      self = _spRay(origin.vector, _spNormalize(direction.vector))
  }
  public init(origin: simd.simd_double3 = .zero, direction: simd.simd_double3) {
      self = _spRay(origin, _spNormalize(direction))
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
      self = _spRay(simd_double3(origin), _spNormalize(simd_double3(direction)))
  }
  public func intersects(_ rect: Spatial.Rect3D) -> Swift.Bool {
      return _spRayHitsBox(origin.vector, direction.vector, _spBoxLo(rect.origin.vector, rect.size.vector), _spBoxHi(rect.origin.vector, rect.size.vector))
  }
  public func applying(_ pose: Spatial.Pose3D) -> Spatial.Ray3D {
      return _spRay(origin.applying(pose).vector, _spNormalize(direction.applying(pose).vector))
  }
  public mutating func apply(_ pose: Spatial.Pose3D) {
      self = applying(pose)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3D {
  public init(_ ray: Spatial.Ray3DFloat) {
      self = _spRay(simd_double3(ray.origin.vector), simd_double3(ray.direction.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat {
  public init(_ ray: Spatial.Ray3D) {
      self = _spRayF(simd_float3(ray.origin.vector), simd_float3(ray.direction.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat {
  public init(origin: Spatial.Point3DFloat = .zero, direction: Spatial.Vector3DFloat) {
      self = _spRayF(origin.vector, _spNormalizeF(direction.vector))
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
      self = _spRayF(origin, _spNormalizeF(direction))
  }
  public func intersects(_ rect: Spatial.Rect3DFloat) -> Swift.Bool {
      return _spRayHitsBoxF(origin.vector, direction.vector, _spBoxLoF(rect.origin.vector, rect.size.vector), _spBoxHiF(rect.origin.vector, rect.size.vector))
  }
  public func applying(_ pose: Spatial.Pose3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.applying(pose).vector, _spNormalizeF(direction.applying(pose).vector))
  }
  public mutating func apply(_ pose: Spatial.Pose3DFloat) {
      self = applying(pose)
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.unapplying(scaledPose).vector, _spNormalizeF(direction.unapplying(scaledPose).vector))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.applying(scaledPose).vector, _spNormalizeF(direction.applying(scaledPose).vector))
  }
  public func applying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.applying(transform).vector, _spNormalizeF(direction.applying(transform).vector))
  }
  public func unapplying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.unapplying(transform).vector, _spNormalizeF(direction.unapplying(transform).vector))
  }
  public func applying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.applying(transform).vector, _spNormalizeF(direction.applying(transform).vector))
  }
  public func unapplying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.unapplying(transform).vector, _spNormalizeF(direction.unapplying(transform).vector))
  }
  public func unapplying(_ pose: Spatial.Pose3DFloat) -> Spatial.Ray3DFloat {
      return _spRayF(origin.unapplying(pose).vector, _spNormalizeF(direction.unapplying(pose).vector))
  }
  public func rotated(by rotation: Spatial.Rotation3DFloat, around pivot: Spatial.Point3DFloat) -> Spatial.Ray3DFloat {
      let q = rotation.quaternion.vector
      return _spRayF(pivot.vector + _spQActF(q, origin.vector - pivot.vector), _spQActF(q, direction.vector))
  }
  public func rotated(by quaternion: simd.simd_quatf, around pivot: Spatial.Point3DFloat) -> Spatial.Ray3DFloat {
      return rotated(by: _spRotF(quaternion.vector), around: pivot)
  }
  public var isNaN: Swift.Bool {
      return origin.isNaN || direction.isNaN
  }
  public var isFinite: Swift.Bool {
      return origin.isFinite && direction.isFinite
  }
  public var isZero: Swift.Bool {
      return origin.isZero && direction.isZero
  }
  public func rotated(by rotation: Spatial.Rotation3DFloat) -> Spatial.Ray3DFloat {
      let q = rotation.quaternion.vector
      return _spRayF(_spQActF(q, origin.vector), _spQActF(q, direction.vector))
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Spatial.Ray3DFloat {
      return rotated(by: _spRotF(quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.Ray3D {
      return _spRay(origin.vector + size.vector, direction.vector)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Ray3D {
  public func unapplying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Ray3D {
      return _spRay(origin.unapplying(scaledPose).vector, _spNormalize(direction.unapplying(scaledPose).vector))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Ray3D {
      return _spRay(origin.applying(scaledPose).vector, _spNormalize(direction.applying(scaledPose).vector))
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Ray3D {
  public func applying(_ transform: Spatial.AffineTransform3D) -> Spatial.Ray3D {
      return _spRay(origin.applying(transform).vector, _spNormalize(direction.applying(transform).vector))
  }
  public func unapplying(_ transform: Spatial.AffineTransform3D) -> Spatial.Ray3D {
      return _spRay(origin.unapplying(transform).vector, _spNormalize(direction.unapplying(transform).vector))
  }
  public func applying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Ray3D {
      return _spRay(origin.applying(transform).vector, _spNormalize(direction.applying(transform).vector))
  }
  public func unapplying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Ray3D {
      return _spRay(origin.unapplying(transform).vector, _spNormalize(direction.unapplying(transform).vector))
  }
  public func unapplying(_ pose: Spatial.Pose3D) -> Spatial.Ray3D {
      return _spRay(origin.unapplying(pose).vector, _spNormalize(direction.unapplying(pose).vector))
  }
  public func rotated(by rotation: Spatial.Rotation3D, around pivot: Spatial.Point3D) -> Spatial.Ray3D {
      let q = rotation.quaternion.vector
      return _spRay(pivot.vector + _spQAct(q, origin.vector - pivot.vector), _spQAct(q, direction.vector))
  }
  public func rotated(by quaternion: simd.simd_quatd, around pivot: Spatial.Point3D) -> Spatial.Ray3D {
      return rotated(by: _spRot(quaternion.vector), around: pivot)
  }
  public var isNaN: Swift.Bool {
      return origin.isNaN || direction.isNaN
  }
  public var isFinite: Swift.Bool {
      return origin.isFinite && direction.isFinite
  }
  public var isZero: Swift.Bool {
      return origin.isZero && direction.isZero
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D {
  public func rotated(by rotation: Spatial.Rotation3D) -> Spatial.Ray3D {
      let q = rotation.quaternion.vector
      return _spRay(_spQAct(q, origin.vector), _spQAct(q, direction.vector))
  }
  public func rotated(by quaternion: simd.simd_quatd) -> Spatial.Ray3D {
      return rotated(by: _spRot(quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D {
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Ray3D) -> Spatial.Ray3D {
      return rhs.applying(lhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat {
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.Ray3DFloat) -> Spatial.Ray3DFloat {
      return rhs.applying(lhs)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Ray3D, rhs: Spatial.Ray3D) -> Swift.Bool {
      return lhs.origin == rhs.origin && lhs.direction == rhs.direction
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(origin)
      hasher.combine(direction)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(origin, forKey: "origin")
      try c.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self = _spRay(try c.decode(Point3D.self, forKey: "origin").vector, try c.decode(Vector3D.self, forKey: "direction").vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Ray3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(origin: \(origin), direction: \(direction))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Ray3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["origin": origin, "direction": direction], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Ray3DFloat, rhs: Spatial.Ray3DFloat) -> Swift.Bool {
      return lhs.origin == rhs.origin && lhs.direction == rhs.direction
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(origin)
      hasher.combine(direction)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(origin, forKey: "origin")
      try c.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self = _spRayF(try c.decode(Point3DFloat.self, forKey: "origin").vector, try c.decode(Vector3DFloat.self, forKey: "direction").vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(origin: \(origin), direction: \(direction))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Ray3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["origin": origin, "direction": direction], displayStyle: .struct)
  }
}
