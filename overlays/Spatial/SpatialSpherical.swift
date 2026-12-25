import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : @unchecked Swift.Sendable {
  public init(x: Swift.Double, y: Swift.Double, z: Swift.Double) {
      let s = _spToSpherical(simd_double3(x, y, z))
      self.init(radius: s.x, inclination: Angle2D(radians: s.y), azimuth: Angle2D(radians: s.z))
  }
  public init(_ vector: simd.simd_double3) {
      self.init(x: vector.x, y: vector.y, z: vector.z)
  }
  public init(_ point: Spatial.Point3D) {
      self.init(x: point.x, y: point.y, z: point.z)
  }
  public init(_ vector: Spatial.Vector3D) {
      self.init(x: vector.x, y: vector.y, z: vector.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : @unchecked Swift.Sendable {
  public init(x: Swift.Float, y: Swift.Float, z: Swift.Float) {
      let s = _spToSphericalF(simd_float3(x, y, z))
      self.init(radius: s.x, inclination: Angle2DFloat(radians: s.y), azimuth: Angle2DFloat(radians: s.z))
  }
  public init(_ vector: simd.simd_float3) {
      self.init(x: vector.x, y: vector.y, z: vector.z)
  }
  public init(_ point: Spatial.Point3DFloat) {
      self.init(x: point.x, y: point.y, z: point.z)
  }
  public init(_ vector: Spatial.Vector3DFloat) {
      self.init(x: vector.x, y: vector.y, z: vector.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self.init(radius: source.x, inclination: Angle2DFloat(radians: source.y), azimuth: Angle2DFloat(radians: source.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3D {
  public init(_ source: simd.simd_packed_double4) {
      self.init(radius: source.x, inclination: Angle2D(radians: source.y), azimuth: Angle2D(radians: source.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3D {
  public init(_ coords: Spatial.SphericalCoordinates3DFloat) {
      self.init(radius: Double(coords.radius), inclination: Angle2D(radians: Double(coords.inclination.radians)), azimuth: Angle2D(radians: Double(coords.azimuth.radians)))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat {
  public init(_ coords: Spatial.SphericalCoordinates3D) {
      self.init(radius: Float(coords.radius), inclination: Angle2DFloat(radians: Float(coords.inclination.radians)), azimuth: Angle2DFloat(radians: Float(coords.azimuth.radians)))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.SphericalCoordinates3D, rhs: Spatial.SphericalCoordinates3D) -> Swift.Bool {
      return lhs.radius == rhs.radius && lhs.inclination == rhs.inclination && lhs.azimuth == rhs.azimuth
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(radius)
      hasher.combine(inclination)
      hasher.combine(azimuth)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(radius, forKey: "radius")
      try c.encode(inclination, forKey: "inclination")
      try c.encode(azimuth, forKey: "azimuth")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(radius: try c.decode(Double.self, forKey: "radius"), inclination: try c.decode(Angle2D.self, forKey: "inclination"), azimuth: try c.decode(Angle2D.self, forKey: "azimuth"))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(radius: \(radius), inclination: \(inclination), azimuth: \(azimuth))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.SphericalCoordinates3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["radius": radius, "inclination": inclination, "azimuth": azimuth], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.SphericalCoordinates3DFloat, rhs: Spatial.SphericalCoordinates3DFloat) -> Swift.Bool {
      return lhs.radius == rhs.radius && lhs.inclination == rhs.inclination && lhs.azimuth == rhs.azimuth
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(radius)
      hasher.combine(inclination)
      hasher.combine(azimuth)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(radius, forKey: "radius")
      try c.encode(inclination, forKey: "inclination")
      try c.encode(azimuth, forKey: "azimuth")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(radius: try c.decode(Float.self, forKey: "radius"), inclination: try c.decode(Angle2DFloat.self, forKey: "inclination"), azimuth: try c.decode(Angle2DFloat.self, forKey: "azimuth"))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(radius: \(radius), inclination: \(inclination), azimuth: \(azimuth))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.SphericalCoordinates3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["radius": radius, "inclination": inclination, "azimuth": azimuth], displayStyle: .struct)
  }
}
