import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D {
  @inlinable public static func + (lhs: Spatial.Point3D, rhs: Spatial.Vector3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector + rhs.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector + rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Point3D, rhs: Spatial.Vector3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector - rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Vector3D, rhs: Spatial.Point3D) -> Spatial.Point3D {
      return _spPoint(lhs.vector - rhs.vector)
  }
  @inlinable prefix public static func - (vector: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(-vector.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3D, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(lhs.vector + rhs.vector)
  }
  @inlinable public static func += (lhs: inout Spatial.Vector3D, rhs: Spatial.Vector3D) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Vector3D, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(lhs.vector - rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Vector3D, rhs: Spatial.Vector3D) {
      lhs = lhs - rhs
  }
  @inlinable public static func * (lhs: Swift.Double, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return _spVector(rhs.vector * lhs)
  }
  @inlinable public static func * (lhs: Spatial.Vector3D, rhs: Swift.Double) -> Spatial.Vector3D {
      return _spVector(lhs.vector * rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Vector3D, rhs: Swift.Double) {
      lhs = lhs * rhs
  }
  @inlinable public static func / (lhs: Spatial.Vector3D, rhs: Swift.Double) -> Spatial.Vector3D {
      return _spVector(lhs.vector / rhs)
  }
  @inlinable public static func /= (lhs: inout Spatial.Vector3D, rhs: Swift.Double) {
      lhs = lhs / rhs
  }
  @inlinable public static func * (lhs: Spatial.AffineTransform3D, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3D, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Vector3D) -> Spatial.Vector3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func + (lhs: Spatial.Size3D, rhs: Spatial.Vector3D) -> Spatial.Size3D {
      return _spSize(lhs.vector + rhs.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(lhs.vector + rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Size3D, rhs: Spatial.Vector3D) -> Spatial.Size3D {
      return _spSize(lhs.vector - rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Vector3D, rhs: Spatial.Size3D) -> Spatial.Size3D {
      return _spSize(lhs.vector - rhs.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat {
  @inlinable public static func + (lhs: Spatial.Point3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(lhs.vector + rhs.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3DFloat, rhs: Spatial.Point3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(lhs.vector + rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Point3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(lhs.vector - rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Vector3DFloat, rhs: Spatial.Point3DFloat) -> Spatial.Point3DFloat {
      return _spPointF(lhs.vector - rhs.vector)
  }
  @inlinable prefix public static func - (vector: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(-vector.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(lhs.vector + rhs.vector)
  }
  @inlinable public static func += (lhs: inout Spatial.Vector3DFloat, rhs: Spatial.Vector3DFloat) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Vector3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(lhs.vector - rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Vector3DFloat, rhs: Spatial.Vector3DFloat) {
      lhs = lhs - rhs
  }
  @inlinable public static func * (lhs: Swift.Float, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return _spVectorF(rhs.vector * lhs)
  }
  @inlinable public static func * (lhs: Spatial.Vector3DFloat, rhs: Swift.Float) -> Spatial.Vector3DFloat {
      return _spVectorF(lhs.vector * rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Vector3DFloat, rhs: Swift.Float) {
      lhs = lhs * rhs
  }
  @inlinable public static func / (lhs: Spatial.Vector3DFloat, rhs: Swift.Float) -> Spatial.Vector3DFloat {
      return _spVectorF(lhs.vector / rhs)
  }
  @inlinable public static func /= (lhs: inout Spatial.Vector3DFloat, rhs: Swift.Float) {
      lhs = lhs / rhs
  }
  @inlinable public static func * (lhs: Spatial.AffineTransform3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Vector3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func + (lhs: Spatial.Size3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector + rhs.vector)
  }
  @inlinable public static func + (lhs: Spatial.Vector3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector + rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Size3DFloat, rhs: Spatial.Vector3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector - rhs.vector)
  }
  @inlinable public static func - (lhs: Spatial.Vector3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector - rhs.vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Vector3DFloat, rhs: Spatial.Vector3DFloat) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat : Swift.Hashable {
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
extension Spatial.Vector3DFloat : Swift.Codable {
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
extension Spatial.Vector3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(x: \(x), y: \(y), z: \(z))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["x": x, "y": y, "z": z], displayStyle: .struct)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Vector3D : Swift.AdditiveArithmetic {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Vector3D, rhs: Spatial.Vector3D) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Vector3D : Swift.Hashable {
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
extension Spatial.Vector3D : Swift.Codable {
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
extension Spatial.Vector3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(x: \(x), y: \(y), z: \(z))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Vector3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["x": x, "y": y, "z": z], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Vector3DFloat : Swift.AdditiveArithmetic {
}
