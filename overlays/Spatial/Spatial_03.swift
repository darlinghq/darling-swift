import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Swift.Equatable {
  public static func == (lhs: ProjectiveTransform3DFloat, rhs: ProjectiveTransform3DFloat) -> Swift.Bool {
        return lhs.matrix == rhs.matrix
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(matrix.columns.0)
hasher.combine(matrix.columns.1)
hasher.combine(matrix.columns.2)
hasher.combine(matrix.columns.3)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(matrix.columns.0, forKey: "column0")
try container.encode(matrix.columns.1, forKey: "column1")
try container.encode(matrix.columns.2, forKey: "column2")
try container.encode(matrix.columns.3, forKey: "column3")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
let c0 = try container.decode(simd_float4.self, forKey: "column0")
let c1 = try container.decode(simd_float4.self, forKey: "column1")
let c2 = try container.decode(simd_float4.self, forKey: "column2")
let c3 = try container.decode(simd_float4.self, forKey: "column3")
self.matrix = simd_float4x4(c0, c1, c2, c3)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(matrix: simd_float4x4([[\(matrix.columns.0.x), \(matrix.columns.0.y), \(matrix.columns.0.z), \(matrix.columns.0.w)], [\(matrix.columns.1.x), \(matrix.columns.1.y), \(matrix.columns.1.z), \(matrix.columns.1.w)], [\(matrix.columns.2.x), \(matrix.columns.2.y), \(matrix.columns.2.z), \(matrix.columns.2.w)], [\(matrix.columns.3.x), \(matrix.columns.3.y), \(matrix.columns.3.z), \(matrix.columns.3.w)]]))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "matrix", value: matrix as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public var scaleComponent: Size3DFloat {
    get {
        
        return __SPProjectiveTransform3DFloatGetScale(self)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public enum AxisWithFactorsFloat {
  case xAxis(yShearFactor: Swift.Float, zShearFactor: Swift.Float)
  case yAxis(xShearFactor: Swift.Float, zShearFactor: Swift.Float)
  case zAxis(xShearFactor: Swift.Float, yShearFactor: Swift.Float)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol ProjectiveTransformable3D {
  func applying(_ transform: ProjectiveTransform3D) -> Self
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : ProjectiveTransformable3D {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D : ProjectiveTransformable3D {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : ProjectiveTransformable3D {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D : ProjectiveTransformable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
        self = __SPPoint3DMake(x, y, z)
    }
  public init(_ xyz: simd.simd_double3) {
        self = __SPPoint3DMakeWithVector(xyz)
    }
  public init(_ xyz: Vector3D) {
        self = __SPPoint3DMakeWithVector(xyz)
    }
  public init(_ size: Size3D) {
        self = __SPPoint3DMakeWithSize(size)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  public mutating func clamp(to rect: Rect3D) {
        self = self.clamped(to: rect)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Primitive3D {
  public func applying(_ pose: Pose3D) -> Point3D {
return __SPPoint3DMakeWithVector(__SPPose3DApplyToPoint(pose, vector))
  }
  public func unapplying(_ pose: Pose3D) -> Point3D {
return __SPPoint3DMakeWithVector(__SPPose3DUnapplyToPoint(pose, vector))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Point3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Point3D {
return __SPPoint3DMakeWithVector(__SPScaledPose3DApplyToPoint(scaledPose, vector))
  }
  public func unapplying(_ pose: ScaledPose3D) -> Point3D {
return __SPPoint3DMakeWithVector(__SPScaledPose3DUnapplyToPoint(pose, vector))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Rotatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Translatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Swift.Equatable {
  public static func == (lhs: Point3D, rhs: Point3D) -> Swift.Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Point3D {
  public func isApproximatelyEqual(to other: Point3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPPoint3DAlmostEqualToPoint(self, other, tolerance)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(x)
hasher.combine(y)
hasher.combine(z)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.x = try container.decode(Double.self, forKey: "x")
self.y = try container.decode(Double.self, forKey: "y")
self.z = try container.decode(Double.self, forKey: "z")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Point3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  public static func + (lhs: Point3D, rhs: Size3D) -> Point3D {
       
        return Point3D(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Point3D, rhs: Size3D) {
       
        lhs = Point3D(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Size3D, rhs: Point3D) -> Point3D {
       
        return Point3D(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Point3D, rhs: Size3D) -> Point3D {
        
        return Point3D(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Point3D, rhs: Size3D) {
        
        lhs = Point3D(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Size3D, rhs: Point3D) -> Point3D {
        
        return Point3D(lhs.vector - rhs.vector)
    }
  prefix public static func - (point: Point3D) -> Point3D {
        
        return Point3D(-point.vector)
    }
  public static func * (lhs: Swift.Double, rhs: Point3D) -> Point3D {
        return Point3D(lhs * rhs.vector)
    }
  public static func *= (lhs: inout Point3D, rhs: Swift.Double) {
        lhs = Point3D(rhs * lhs.vector)
    }
  public static func * (lhs: Point3D, rhs: Swift.Double) -> Point3D {
        return Point3D(lhs.vector * rhs)
    }
  public static func / (lhs: Point3D, rhs: Swift.Double) -> Point3D {
        return Point3D(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Point3D, rhs: Swift.Double) {
        lhs = Point3D(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3D, rhs: Point3D) -> Point3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3D, rhs: Point3D) -> Point3D {

        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3D, rhs: Point3D) -> Point3D {

        return rhs.applying(lhs)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Size3D : Swift.AdditiveArithmetic {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  prefix public static func - (size: Size3D) -> Size3D {
        return Size3D(-size.vector)
    }
  public static func + (lhs: Size3D, rhs: Size3D) -> Size3D {
        return Size3D(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Size3D, rhs: Size3D) {
        lhs = Size3D(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Size3D, rhs: Size3D) -> Size3D {
        return Size3D(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Size3D, rhs: Size3D) {
        lhs = Size3D(lhs.vector - rhs.vector)
    }
  public static func * (lhs: Swift.Double, rhs: Size3D) -> Size3D {
        return Size3D(lhs * rhs.vector)
    }
  public static func * (lhs: Size3D, rhs: Swift.Double) -> Size3D {
        return Size3D(lhs.vector * rhs)
    }
  public static func *= (lhs: inout Size3D, rhs: Swift.Double) {
        lhs = Size3D(lhs.vector * rhs)
    }
  public static func / (lhs: Size3D, rhs: Swift.Double) -> Size3D {
        return Size3D(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Size3D, rhs: Swift.Double) {
        lhs = Size3D(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3D, rhs: Size3D) -> Size3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3D, rhs: Size3D) -> Size3D {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3D, rhs: Size3D) -> Size3D {
        
        return rhs.applying(lhs)
    }
}
