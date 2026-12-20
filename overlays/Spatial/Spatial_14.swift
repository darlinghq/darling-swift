import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(origin: \(origin), direction: \(direction))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Ray3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "origin", value: origin as Any), (label: "direction", value: direction as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpaceValue3D<Value> {
  associatedtype Value : ProjectiveTransformable3D
  func resolve<Space>(in otherSpace: Space) throws -> Self.Value where Space : CoordinateSpace3D
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D {
  public func transform<Space>(from target: Space) throws -> ProjectiveTransform3D where Space : CoordinateSpace3D {
return try __SPCoordinateSpaceTransform(from: target, to: self)
  }
  public func convert<T, Space>(value: T, to targetCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3D, Space : CoordinateSpace3D {
return value.applying(try targetCoordinateSpace.transform(from: self))
  }
  public func convert<T, Space>(value: T, from sourceCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3D, Space : CoordinateSpace3D {
return value.applying(try transform(from: sourceCoordinateSpace))
  }
  public func convert<T>(value: T, to targetCoordinateSpace: Self) throws -> T where T : ProjectiveTransformable3D {
return value.applying(try targetCoordinateSpace.transform(from: self))
  }
  public func convert<T>(value: T, from targetCoordinateSpace: Self) throws -> T where T : ProjectiveTransformable3D {
return value.applying(try transform(from: targetCoordinateSpace))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : @unchecked Swift.Sendable {
  public static var right: Vector3D { __SPVector3DMake(1, 0, 0) }
  public static var up: Vector3D { __SPVector3DMake(0, 1, 0) }
  public static var forward: Vector3D { __SPVector3DMake(0, 0, 1) }
  public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
        self = __SPVector3DMake(x, y, z)
    }
  public init(_ xyz: simd.simd_double3) {
        self = __SPVector3DMakeWithVector(xyz)
    }
  public init(_ size: Size3D) {
        self = __SPVector3DMakeWithSize(size)
    }
  public init(_ point: Point3D) {
        self = __SPVector3DMakeWithPoint(point)
    }
  public init(_ axis: RotationAxis3D) {
        self = __SPVector3DMakeWithRotationAxis(axis)
    }
  public func dot(_ other: Vector3D) -> Swift.Double {
        return __SPVector3DDotProduct(self, other)
    }
  public func cross(_ other: Vector3D) -> Vector3D {
        return __SPVector3DCrossProduct(self, other)
    }
  public var normalized: Vector3D {
    get {
        return __SPVector3DNormalize(self)
    }
  }
  public mutating func normalize() {
        self = __SPVector3DNormalize(self)
    }
  public func projected(_ other: Vector3D) -> Vector3D {
        return __SPVector3DProject(self, other)
    }
  public func reflected(_ normal: Vector3D) -> Vector3D {
        return __SPVector3DReflect(self, normal)
    }
  public var length: Swift.Double {
    get {
        return __SPVector3DLength(self)
    }
  }
  public var lengthSquared: Swift.Double {
    get {
        return __SPVector3DLengthSquared(self)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Primitive3D {
  public func applying(_ transform: AffineTransform3D) -> Vector3D {
        return __SPVector3DApplyAffineTransform(self, transform)
    }
  public func applying(_ transform: ProjectiveTransform3D) -> Vector3D {
        return __SPVector3DApplyProjectiveTransform(self, transform)
    }
  public func unapplying(_ transform: AffineTransform3D) -> Vector3D {
        return __SPVector3DUnapplyAffineTransform(self, transform)
    }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Vector3D {
        return __SPVector3DUnapplyProjectiveTransform(self, transform)
    }
  public func applying(_ pose: Pose3D) -> Vector3D {
return __SPVector3DMakeWithVector(__SPPose3DApplyToDirection(pose, vector))
  }
  public func unapplying(_ pose: Pose3D) -> Vector3D {
return __SPVector3DMakeWithVector(__SPPose3DUnapplyToDirection(pose, vector))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Vector3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Vector3D {
return __SPVector3DMakeWithVector(__SPScaledPose3DApplyToDirection(scaledPose, vector))
  }
  public func unapplying(_ scaledPose: ScaledPose3D) -> Vector3D {
return __SPVector3DMakeWithVector(__SPScaledPose3DUnapplyToDirection(scaledPose, vector))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Vector3D {
        return __SPVector3DRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> Vector3D {
        return __SPVector3DRotateByQuaternion(self, quaternion)
    }
  public func rotation(to other: Vector3D) -> Rotation3D {
        return __SPVector3DRotationToVector(self, other)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Scalable3D {
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Vector3D {
        
        return __SPVector3DScaleBy(self, x, y, z)
    }
  public func scaled(by size: Size3D) -> Vector3D {
        
        return __SPVector3DScaleBySize(self, size)
    }
  public func uniformlyScaled(by scale: Swift.Double) -> Vector3D {
        return __SPVector3DScaleUniform(self, scale)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Shearable3D {
  public func sheared(_ shear: AxisWithFactors) -> Vector3D {
        
        return _shear(shearFunc: __SPVector3DShear, shear: shear)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Vector3D : Swift.AdditiveArithmetic {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Swift.Equatable {
  public static func == (lhs: Vector3D, rhs: Vector3D) -> Swift.Bool {
        
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Swift.Hashable {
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
extension Vector3D : Swift.Codable {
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
extension Vector3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Vector3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D {
  public static func lerp(from: Vector3D, to: Vector3D, t: Vector3D) -> Vector3D {
return __SPVector3DMakeWithVector(from.vector + (to.vector - from.vector) * t.vector)
  }
  public static func smoothstep(edge0: Vector3D, edge1: Vector3D, x: Vector3D) -> Vector3D {
let t = simd_clamp((x.vector - edge0.vector) / (edge1.vector - edge0.vector), simd_double3(repeating: 0), simd_double3(repeating: 1))
return __SPVector3DMakeWithVector(t * t * (3 - 2 * t))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public static func + (lhs: Point3DFloat, rhs: Size3DFloat) -> Point3DFloat {
       
        return Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Point3DFloat, rhs: Size3DFloat) {
       
        lhs = Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func + (lhs: Size3DFloat, rhs: Point3DFloat) -> Point3DFloat {
       
        return Point3DFloat(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Point3DFloat, rhs: Size3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Point3DFloat, rhs: Size3DFloat) {
        
        lhs = Point3DFloat(lhs.vector - rhs.vector)
    }
  public static func - (lhs: Size3DFloat, rhs: Point3DFloat) -> Point3DFloat {
        
        return Point3DFloat(lhs.vector - rhs.vector)
    }
  prefix public static func - (point: Point3DFloat) -> Point3DFloat {
        
        return Point3DFloat(-point.vector)
    }
  public static func * (lhs: Swift.Float, rhs: Point3DFloat) -> Point3DFloat {
        return Point3DFloat(lhs * rhs.vector)
    }
  public static func *= (lhs: inout Point3DFloat, rhs: Swift.Float) {
        lhs = Point3DFloat(rhs * lhs.vector)
    }
  public static func * (lhs: Point3DFloat, rhs: Swift.Float) -> Point3DFloat {
        return Point3DFloat(lhs.vector * rhs)
    }
  public static func / (lhs: Point3DFloat, rhs: Swift.Float) -> Point3DFloat {
        return Point3DFloat(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Point3DFloat, rhs: Swift.Float) {
        lhs = Point3DFloat(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3DFloat, rhs: Point3DFloat) -> Point3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: Point3DFloat) -> Point3DFloat {

        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: Point3DFloat) -> Point3DFloat {

        return rhs.applying(lhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.AdditiveArithmetic {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  prefix public static func - (size: Size3DFloat) -> Size3DFloat {
        return Size3DFloat(-size.vector)
    }
  public static func + (lhs: Size3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        return Size3DFloat(lhs.vector + rhs.vector)
    }
  public static func += (lhs: inout Size3DFloat, rhs: Size3DFloat) {
        lhs = Size3DFloat(lhs.vector + rhs.vector)
    }
  public static func - (lhs: Size3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        return Size3DFloat(lhs.vector - rhs.vector)
    }
  public static func -= (lhs: inout Size3DFloat, rhs: Size3DFloat) {
        lhs = Size3DFloat(lhs.vector - rhs.vector)
    }
  public static func * (lhs: Swift.Float, rhs: Size3DFloat) -> Size3DFloat {
        return Size3DFloat(lhs * rhs.vector)
    }
  public static func * (lhs: Size3DFloat, rhs: Swift.Float) -> Size3DFloat {
        return Size3DFloat(lhs.vector * rhs)
    }
  public static func *= (lhs: inout Size3DFloat, rhs: Swift.Float) {
        lhs = Size3DFloat(lhs.vector * rhs)
    }
  public static func / (lhs: Size3DFloat, rhs: Swift.Float) -> Size3DFloat {
        return Size3DFloat(lhs.vector / rhs)
    }
  public static func /= (lhs: inout Size3DFloat, rhs: Swift.Float) {
        lhs = Size3DFloat(lhs.vector / rhs)
    }
  public static func * (lhs: AffineTransform3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: Size3DFloat) -> Size3DFloat {
        
        return rhs.applying(lhs)
    }
}
