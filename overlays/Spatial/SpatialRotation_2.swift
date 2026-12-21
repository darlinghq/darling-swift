import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Rotation3D, rhs: Spatial.Rotation3D) -> Swift.Bool {
      return lhs.quaternion.vector == rhs.quaternion.vector || lhs.quaternion.vector == -rhs.quaternion.vector
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      let v = _spQCanon(quaternion.vector)
      hasher.combine(v.x)
      hasher.combine(v.y)
      hasher.combine(v.z)
      hasher.combine(v.w)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      let v = quaternion.vector
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode([v.x, v.y, v.z, v.w], forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      let a = try c.decode([Double].self, forKey: "vector")
      guard a.count == 4 else {
          throw DecodingError.dataCorruptedError(forKey: "vector", in: c, debugDescription: "Expected 4 quaternion components")
      }
      self = _spRot(simd_double4(a[0], a[1], a[2], a[3]))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(quaternion: \(quaternion))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rotation3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["quaternion": quaternion], displayStyle: .struct)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.__SPEulerAngleOrder : Swift.CustomStringConvertible {
  public var description: Swift.String {
      switch rawValue {
      case 1:
          return "Pitch Yaw Roll\n1. Pitch (the x component) is the rotation about the node's x-axis.\n2. Yaw (the y component) is the rotation about the node's y-axis.\n3. Roll (the z component) is the rotation about the node's z-axis."
      case 2:
          return "Roll Pitch Yaw\n1. Roll (the z component) is the rotation about the node's z-axis.\n2. Pitch (the x component) is the rotation about the node's x-axis.\n3. Yaw (the y component) is the rotation about the node's y-axis."
      default:
          return "EulerAngles.Order(rawValue: \(rawValue))"
      }
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Rotation3DFloat, rhs: Spatial.Rotation3DFloat) -> Swift.Bool {
      return lhs.quaternion.vector == rhs.quaternion.vector || lhs.quaternion.vector == -rhs.quaternion.vector
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.Rotation3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      let a = quaternion.vector, b = other.quaternion.vector
      return _spNear4F(a, b, tolerance) || _spNear4F(a, -b, tolerance)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      let v = _spQCanonF(quaternion.vector)
      hasher.combine(v.x)
      hasher.combine(v.y)
      hasher.combine(v.z)
      hasher.combine(v.w)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      let v = quaternion.vector
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode([v.x, v.y, v.z, v.w], forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      let a = try c.decode([Float].self, forKey: "vector")
      guard a.count == 4 else {
          throw DecodingError.dataCorruptedError(forKey: "vector", in: c, debugDescription: "Expected 4 quaternion components")
      }
      self = _spRotF(simd_float4(a[0], a[1], a[2], a[3]))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(quaternion: \(quaternion))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["quaternion": quaternion], displayStyle: .struct)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rotation3D.SlerpPath : Swift.Equatable {}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rotation3D.SlerpPath : Swift.Hashable {}
