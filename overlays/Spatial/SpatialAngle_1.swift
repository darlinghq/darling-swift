import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D {
    @_alwaysEmitIntoClient public static var zero: Angle2D { Angle2D(radians: 0) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat {
    @_alwaysEmitIntoClient public static var zero: Angle2DFloat { Angle2DFloat(radians: 0) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat {
  @inlinable public init<T>(radians: T) where T : Swift.BinaryFloatingPoint {
      self.init(radians: Float(radians))
  }
  @inlinable public init<T>(degrees: T) where T : Swift.BinaryFloatingPoint {
      self.init(radians: Float(degrees) * .pi / 180)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat {
  public init(degrees: Swift.Float) {
      self.init(radians: degrees * .pi / 180)
  }
  public var degrees: Swift.Float {
      return radians * 180 / .pi
  }
  @inlinable public static func radians(_ radians: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: radians)
  }
  @inlinable public static func degrees(_ degrees: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: degrees * .pi / 180)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D {
  @inlinable public init<T>(radians: T) where T : Swift.BinaryFloatingPoint {
      self.init(radians: Double(radians))
  }
  @inlinable public init<T>(degrees: T) where T : Swift.BinaryFloatingPoint {
      self.init(radians: Double(degrees) * .pi / 180)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2D {
  public init(_ angle: Spatial.Angle2DFloat) {
      self.init(radians: Double(angle.radians))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat {
  public init(_ angle: Spatial.Angle2D) {
      self.init(radians: Float(angle.radians))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat {
  @inlinable public var normalized: Spatial.Angle2DFloat {
      return Angle2DFloat(radians: _spWrapAngleF(radians))
  }
  @inlinable public static func acos(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.acos(x))
  }
  @inlinable public static func asin(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.asin(x))
  }
  @inlinable public static func atan(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.atan(x))
  }
  @inlinable public static func acosh(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.acosh(x))
  }
  @inlinable public static func asinh(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.asinh(x))
  }
  @inlinable public static func atanh(_ x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.atanh(x))
  }
  @inlinable public static func atan2(y: Swift.Float, x: Swift.Float) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: Darwin.atan2(y, x))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func cos(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.cos(angle.radians)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func sin(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.sin(angle.radians)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func tan(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.tan(angle.radians)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func cosh(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.cosh(angle.radians)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func sinh(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.sinh(angle.radians)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@inlinable public func tanh(_ angle: Spatial.Angle2DFloat) -> Swift.Float {
    return Darwin.tanh(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Angle2D {
  @inlinable public static func radians(_ radians: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: radians)
  }
  @inlinable public static func degrees(_ degrees: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: degrees * .pi / 180)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D : @unchecked Swift.Sendable {
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Angle2D {
  @inlinable public var normalized: Spatial.Angle2D {
      return Angle2D(radians: _spWrapAngle(radians))
  }
  @inlinable public static func acos(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.acos(x))
  }
  @inlinable public static func asin(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.asin(x))
  }
  @inlinable public static func atan(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.atan(x))
  }
  @inlinable public static func acosh(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.acosh(x))
  }
  @inlinable public static func asinh(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.asinh(x))
  }
  @inlinable public static func atanh(_ x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.atanh(x))
  }
  @inlinable public static func atan2(y: Swift.Double, x: Swift.Double) -> Spatial.Angle2D {
      return Angle2D(radians: Darwin.atan2(y, x))
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func cos(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.cos(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func sin(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.sin(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func tan(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.tan(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func cosh(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.cosh(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func sinh(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.sinh(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
@inlinable public func tanh(_ angle: Spatial.Angle2D) -> Swift.Double {
    return Darwin.tanh(angle.radians)
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Angle2D : Swift.AdditiveArithmetic {
  @inlinable prefix public static func - (angle: Spatial.Angle2D) -> Spatial.Angle2D {
      return Angle2D(radians: -angle.radians)
  }
  @inlinable prefix public static func + (angle: Spatial.Angle2D) -> Spatial.Angle2D {
      return angle
  }
  @inlinable public static func + (lhs: Spatial.Angle2D, rhs: Spatial.Angle2D) -> Spatial.Angle2D {
      return Angle2D(radians: lhs.radians + rhs.radians)
  }
  @inlinable public static func += (lhs: inout Spatial.Angle2D, rhs: Spatial.Angle2D) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Angle2D, rhs: Spatial.Angle2D) -> Spatial.Angle2D {
      return Angle2D(radians: lhs.radians - rhs.radians)
  }
  @inlinable public static func -= (lhs: inout Spatial.Angle2D, rhs: Spatial.Angle2D) {
      lhs = lhs - rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) -> Swift.Bool {
      return lhs.radians == rhs.radians
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(radians)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.singleValueContainer()
      try c.encode(radians)
  }
  public init(from decoder: any Swift.Decoder) throws {
      self.init(radians: try decoder.singleValueContainer().decode(Float.self))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(radians: \(radians))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["radians": radians], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.Comparable {
  public static func < (lhs: Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) -> Swift.Bool {
      return lhs.radians < rhs.radians
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Angle2D, rhs: Spatial.Angle2D) -> Swift.Bool {
      return lhs.radians == rhs.radians
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(radians)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.singleValueContainer()
      try c.encode(radians)
  }
  public init(from decoder: any Swift.Decoder) throws {
      self.init(radians: try decoder.singleValueContainer().decode(Double.self))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Angle2D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(radians: \(radians))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Angle2D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["radians": radians], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2D : Swift.Comparable {
  public static func < (lhs: Spatial.Angle2D, rhs: Spatial.Angle2D) -> Swift.Bool {
      return lhs.radians < rhs.radians
  }
}
