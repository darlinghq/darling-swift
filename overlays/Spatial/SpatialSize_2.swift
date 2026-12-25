import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  @inlinable prefix public static func - (size: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(-size.vector)
  }
  @inlinable public static func + (lhs: Spatial.Size3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector + rhs.vector)
  }
  @inlinable public static func += (lhs: inout Spatial.Size3DFloat, rhs: Spatial.Size3DFloat) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Size3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector - rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Size3DFloat, rhs: Spatial.Size3DFloat) {
      lhs = lhs - rhs
  }
  @inlinable public static func * (lhs: Swift.Float, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return _spSizeF(rhs.vector * lhs)
  }
  @inlinable public static func * (lhs: Spatial.Size3DFloat, rhs: Swift.Float) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector * rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Size3DFloat, rhs: Swift.Float) {
      lhs = lhs * rhs
  }
  @inlinable public static func / (lhs: Spatial.Size3DFloat, rhs: Swift.Float) -> Spatial.Size3DFloat {
      return _spSizeF(lhs.vector / rhs)
  }
  @inlinable public static func /= (lhs: inout Spatial.Size3DFloat, rhs: Swift.Float) {
      lhs = lhs / rhs
  }
  @inlinable public static func * (lhs: Spatial.AffineTransform3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.Size3DFloat) -> Spatial.Size3DFloat {
      return rhs.applying(lhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat {
  @inlinable public static func += (lhs: inout Spatial.Size3DFloat, rhs: Spatial.Vector3DFloat) {
      lhs = _spSizeF(lhs.vector + rhs.vector)
  }
  @inlinable public static func -= (lhs: inout Spatial.Size3DFloat, rhs: Spatial.Vector3DFloat) {
      lhs = _spSizeF(lhs.vector - rhs.vector)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Size3D : Swift.AdditiveArithmetic {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.AdditiveArithmetic {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Size3DFloat, rhs: Spatial.Size3DFloat) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(width)
      hasher.combine(height)
      hasher.combine(depth)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(width, forKey: "width")
      try c.encode(height, forKey: "height")
      try c.encode(depth, forKey: "depth")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(width: try c.decode(Float.self, forKey: "width"), height: try c.decode(Float.self, forKey: "height"), depth: try c.decode(Float.self, forKey: "depth"))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(width: \(width), height: \(height), depth: \(depth))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Size3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["width": width, "height": height, "depth": depth], displayStyle: .struct)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Size3D, rhs: Spatial.Size3D) -> Swift.Bool {
      return lhs.vector == rhs.vector
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(width)
      hasher.combine(height)
      hasher.combine(depth)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(width, forKey: "width")
      try c.encode(height, forKey: "height")
      try c.encode(depth, forKey: "depth")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(width: try c.decode(Double.self, forKey: "width"), height: try c.decode(Double.self, forKey: "height"), depth: try c.decode(Double.self, forKey: "depth"))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Size3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(width: \(width), height: \(height), depth: \(depth))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Size3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["width": width, "height": height, "depth": depth], displayStyle: .struct)
  }
}
