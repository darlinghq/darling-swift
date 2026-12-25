import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Angle2DFloat : Swift.AdditiveArithmetic {
  @inlinable prefix public static func - (angle: Spatial.Angle2DFloat) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: -angle.radians)
  }
  @inlinable prefix public static func + (angle: Spatial.Angle2DFloat) -> Spatial.Angle2DFloat {
      return angle
  }
  @inlinable public static func + (lhs: Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: lhs.radians + rhs.radians)
  }
  @inlinable public static func += (lhs: inout Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) {
      lhs = lhs + rhs
  }
  @inlinable public static func - (lhs: Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) -> Spatial.Angle2DFloat {
      return Angle2DFloat(radians: lhs.radians - rhs.radians)
  }
  @inlinable public static func -= (lhs: inout Spatial.Angle2DFloat, rhs: Spatial.Angle2DFloat) {
      lhs = lhs - rhs
  }
}
