import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public func contains(anyOf points: [Spatial.Point3D]) -> Swift.Bool {
      let lo = _spBoxLo(origin.vector, size.vector), hi = _spBoxHi(origin.vector, size.vector)
      return points.contains { _spInBox($0.vector, lo, hi) }
  }
  @inlinable public mutating func formInset(by dXYZ: Spatial.Size3D) {
      self = inset(by: dXYZ)
  }
  @inlinable public func intersection(_ other: Spatial.Rect3D) -> Spatial.Rect3D? {
      let lo = pointwiseMax(_spBoxLo(origin.vector, size.vector), _spBoxLo(other.origin.vector, other.size.vector))
      let hi = pointwiseMin(_spBoxHi(origin.vector, size.vector), _spBoxHi(other.origin.vector, other.size.vector))
      guard hi.x >= lo.x, hi.y >= lo.y, hi.z >= lo.z else { return nil }
      return _spRect(lo, hi - lo)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public static func * (lhs: Spatial.AffineTransform3D, rhs: Spatial.Rect3D) -> Spatial.Rect3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3D, rhs: Spatial.Rect3D) -> Spatial.Rect3D {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Rect3D) -> Spatial.Rect3D {
      return rhs.applying(lhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat {
  @inlinable public static func * (lhs: Spatial.AffineTransform3DFloat, rhs: Spatial.Rect3DFloat) -> Spatial.Rect3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3DFloat, rhs: Spatial.Rect3DFloat) -> Spatial.Rect3DFloat {
      return rhs.applying(lhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.Rect3DFloat) -> Spatial.Rect3DFloat {
      return rhs.applying(lhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Rect3DFloat, rhs: Spatial.Rect3DFloat) -> Swift.Bool {
      return lhs.origin == rhs.origin && lhs.size == rhs.size
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(origin)
      hasher.combine(size)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(origin, forKey: "origin")
      try c.encode(size, forKey: "size")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self = _spRectF(try c.decode(Point3DFloat.self, forKey: "origin").vector, try c.decode(Size3DFloat.self, forKey: "size").vector)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(origin: \(origin), size: \(size))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["origin": origin, "size": size], displayStyle: .struct)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Rect3D, rhs: Spatial.Rect3D) -> Swift.Bool {
      return lhs.origin == rhs.origin && lhs.size == rhs.size
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(origin)
      hasher.combine(size)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(origin, forKey: "origin")
      try c.encode(size, forKey: "size")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self = _spRect(try c.decode(Point3D.self, forKey: "origin").vector, try c.decode(Size3D.self, forKey: "size").vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(origin: \(origin), size: \(size))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rect3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["origin": origin, "size": size], displayStyle: .struct)
  }
}
