import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func cosh(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatCosh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func sinh(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatSinh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func tanh(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatTanh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.Comparable {
  public static func < (lhs: Angle2DFloat, rhs: Angle2DFloat) -> Swift.Bool {
return lhs.radians < rhs.radians
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Angle2D {
  public static func radians(_ radians: Swift.Double) -> Angle2D {
        return Angle2D(radians: radians)
    }
  public static func degrees(_ degrees: Swift.Double) -> Angle2D {
        return Angle2D(degrees: degrees)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.Equatable {
  public static func == (lhs: Angle2D, rhs: Angle2D) -> Swift.Bool {
        return lhs.radians == rhs.radians
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(radians)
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
extension Angle2D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(radians, forKey: "radians")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.radians = try container.decode(Double.self, forKey: "radians")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Angle2D(radians: \(radians))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Angle2D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "radians", value: radians as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Angle2D {
  public var normalized: Angle2D {
    get {
        return __SPAngleNormalize(self)
    }
  }
  public static func acos(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAcos(x)
    }
  public static func asin(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAsin(x)
    }
  public static func atan(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAtan(x)
    }
  public static func acosh(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAcosh(x)
    }
  public static func asinh(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAsinh(x)
    }
  public static func atanh(_ x: Swift.Double) -> Angle2D {
        return __SPAngleAtanh(x)
    }
  public static func atan2(y: Swift.Double, x: Swift.Double) -> Angle2D {
        return __SPAngleAtan2(y, x)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func cos(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleCos(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func sin(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleSin(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func tan(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleTan(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func cosh(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleCosh(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func sinh(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleSinh(angle)
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
public func tanh(_ angle: Angle2D) -> Swift.Double {
    return __SPAngleTanh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2D : Swift.Comparable {
  public static func < (lhs: Angle2D, rhs: Angle2D) -> Swift.Bool {
return lhs.radians < rhs.radians
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> ProjectiveTransform3D) -> some CoordinateSpace3D {
return __SPTransformedCoordinateSpace(base: self, baseFromMapTransform: baseFromMapTransform)
  }
  
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3DFloat {
  public func transformSpace(_ baseFromMapTransform: @escaping (Self) -> ProjectiveTransform3DFloat) -> some CoordinateSpace3DFloat {
return __SPTransformedCoordinateSpaceFloat(base: self, baseFromMapTransform: baseFromMapTransform)
  }
  
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol SpatialTypeProtocol<Scalar> : Swift.Decodable, Swift.Encodable, Swift.Equatable {
  associatedtype Scalar : Swift.Numeric where Self.Scalar == Self.AffineTransform.Scalar, Self.AffineTransform.Scalar == Self.Point.Scalar, Self.Point.Scalar == Self.Pose.Scalar, Self.Pose.Scalar == Self.ProjectiveTransform.Scalar, Self.ProjectiveTransform.Scalar == Self.Rect.Scalar, Self.Rect.Scalar == Self.Rotation.Scalar, Self.Rotation.Scalar == Self.Size.Scalar, Self.Size.Scalar == Self.Vector.Scalar
  associatedtype AffineTransform : Transform3DProtocol
  associatedtype ProjectiveTransform : Transform3DProtocol
  associatedtype Pose : Rotatable3DProtocol, Translatable3DProtocol
  associatedtype Rect : Primitive3DProtocol
  associatedtype Vector : Primitive3DProtocol
  associatedtype Point : Primitive3DProtocol
  associatedtype Size : Primitive3DProtocol
  associatedtype Rotation : Rotatable3DProtocol
  associatedtype Quaternion
  associatedtype AxisEnumeration
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : SpatialTypeProtocol {
  public typealias Scalar = Swift.Float
  public typealias AffineTransform = AffineTransform3DFloat
  public typealias ProjectiveTransform = ProjectiveTransform3DFloat
  public typealias Pose = Pose3DFloat
  public typealias Rect = Rect3DFloat
  public typealias Vector = Vector3DFloat
  public typealias Point = Point3DFloat
  public typealias Size = Size3DFloat
  public typealias Rotation = Rotation3DFloat
  public typealias Quaternion = simd.simd_quatf
  public typealias AxisEnumeration = AxisWithFactorsFloat
}
