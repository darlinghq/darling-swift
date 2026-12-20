import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self.init(x: source.x, y: source.y, z: source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3D {
  public init(_ source: simd.simd_packed_double4) {
      self.init(x: source.x, y: source.y, z: source.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : @unchecked Swift.Sendable {
  public static var x: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(x: 1, y: 0, z: 0)
  }
  public static var y: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(x: 0, y: 1, z: 0)
  }
  public static var z: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(x: 0, y: 0, z: 1)
  }
  public static var xy: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(_spNormalizeF(simd_float3(1, 1, 0)))
  }
  public static var yz: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(_spNormalizeF(simd_float3(0, 1, 1)))
  }
  public static var xz: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(_spNormalizeF(simd_float3(1, 0, 1)))
  }
  public static var xyz: Spatial.RotationAxis3DFloat {
      return RotationAxis3DFloat(_spNormalizeF(simd_float3(1, 1, 1)))
  }
  @inlinable public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
      self.init()
      self.vector = simd_float3(x, y, z)
  }
  @inlinable public var x: Swift.Float {
    get {
        return __x
    }
    set {
        __x = newValue
    }
  }
  @inlinable public var y: Swift.Float {
    get {
        return __y
    }
    set {
        __y = newValue
    }
  }
  @inlinable public var z: Swift.Float {
    get {
        return __z
    }
    set {
        __z = newValue
    }
  }
  @inlinable public init(_ xyz: simd.simd_float3) {
      self.init(x: xyz.x, y: xyz.y, z: xyz.z)
  }
  @inlinable public init(_ xyz: Spatial.Vector3DFloat) {
      self.init(x: xyz.x, y: xyz.y, z: xyz.z)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat {
  @inlinable public init(_ xyz: simd.simd_double3) {
      self.init()
      self.vector = simd_float3(xyz)
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Float(x), y: Float(y), z: Float(z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D {
  @inlinable public init(_ xyz: simd.simd_float3) {
      self.init(x: Double(xyz.x), y: Double(xyz.y), z: Double(xyz.z))
  }
  @inlinable public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
      self.init(x: Double(x), y: Double(y), z: Double(z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3D {
  public init(_ axis: Spatial.RotationAxis3DFloat) {
      self.init(x: Double(axis.x), y: Double(axis.y), z: Double(axis.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat {
  public init(_ axis: Spatial.RotationAxis3D) {
      self.init(x: Float(axis.x), y: Float(axis.y), z: Float(axis.z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D {
  public static var x: Spatial.RotationAxis3D {
      return RotationAxis3D(x: 1, y: 0, z: 0)
  }
  public static var y: Spatial.RotationAxis3D {
      return RotationAxis3D(x: 0, y: 1, z: 0)
  }
  public static var z: Spatial.RotationAxis3D {
      return RotationAxis3D(x: 0, y: 0, z: 1)
  }
  public static var xy: Spatial.RotationAxis3D {
      return RotationAxis3D(_spNormalize(simd_double3(1, 1, 0)))
  }
  public static var yz: Spatial.RotationAxis3D {
      return RotationAxis3D(_spNormalize(simd_double3(0, 1, 1)))
  }
  public static var xz: Spatial.RotationAxis3D {
      return RotationAxis3D(_spNormalize(simd_double3(1, 0, 1)))
  }
  public static var xyz: Spatial.RotationAxis3D {
      return RotationAxis3D(_spNormalize(simd_double3(1, 1, 1)))
  }
  @inlinable public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
      self.init()
      self.vector = simd_double3(x, y, z)
  }
  @inlinable public var x: Swift.Double {
    get {
        return __x
    }
    set {
        __x = newValue
    }
  }
  @inlinable public var y: Swift.Double {
    get {
        return __y
    }
    set {
        __y = newValue
    }
  }
  @inlinable public var z: Swift.Double {
    get {
        return __z
    }
    set {
        __z = newValue
    }
  }
  @inlinable public init(_ xyz: simd.simd_double3) {
      self.init(x: xyz.x, y: xyz.y, z: xyz.z)
  }
  @inlinable public init(_ xyz: Spatial.Vector3D) {
      self.init(x: xyz.x, y: xyz.y, z: xyz.z)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D {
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
extension Spatial.RotationAxis3D : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.RotationAxis3DFloat, rhs: Spatial.RotationAxis3DFloat) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(x)
      hasher.combine(y)
      hasher.combine(z)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(x, forKey: "x")
      try c.encode(y, forKey: "y")
      try c.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(x: try c.decode(Float.self, forKey: "x"), y: try c.decode(Float.self, forKey: "y"), z: try c.decode(Float.self, forKey: "z"))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(x: \(x), y: \(y), z: \(z))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.RotationAxis3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["x": x, "y": y, "z": z], displayStyle: .struct)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.RotationAxis3D, rhs: Spatial.RotationAxis3D) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(x)
      hasher.combine(y)
      hasher.combine(z)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(x, forKey: "x")
      try c.encode(y, forKey: "y")
      try c.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(x: try c.decode(Double.self, forKey: "x"), y: try c.decode(Double.self, forKey: "y"), z: try c.decode(Double.self, forKey: "z"))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.RotationAxis3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(x: \(x), y: \(y), z: \(z))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.RotationAxis3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["x": x, "y": y, "z": z], displayStyle: .struct)
  }
}
