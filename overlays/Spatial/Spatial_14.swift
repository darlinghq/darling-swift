import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : @unchecked Swift.Sendable {
  public mutating func normalize() {
        self = spVector3D_normalize(self)
    }
  public func projected(_ other: Vector3D) -> Vector3D {
        return spVector3D_project(self, other)
    }
  public func reflected(_ normal: Vector3D) -> Vector3D {
        return spVector3D_reflect(self, normal)
    }
  public var length: Swift.Double {
    get {
        return spVector3D_length(self)
    }
  }
  public var lengthSquared: Swift.Double {
    get {
        return spVector3D_lengthSquared(self)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Primitive3D {
  public func applying(_ transform: AffineTransform3D) -> Vector3D {
        return spVector3D_applyAffineTransform(self, transform)
    }
  public func applying(_ transform: ProjectiveTransform3D) -> Vector3D {
        return spVector3D_applyProjectiveTransform(self, transform)
    }
  public func unapplying(_ transform: AffineTransform3D) -> Vector3D {
        return spVector3D_unapplyAffineTransform(self, transform)
    }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Vector3D {
        return spVector3D_unapplyProjectiveTransform(self, transform)
    }
  public func applying(_ pose: Pose3D) -> Vector3D {
return spVector3D_makeWithVector(spPose3D_applyToDirection(pose, vector))
  }
  public func unapplying(_ pose: Pose3D) -> Vector3D {
return spVector3D_makeWithVector(spPose3D_unapplyToDirection(pose, vector))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Vector3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Vector3D {
return spVector3D_makeWithVector(spScaledPose3D_applyToDirection(scaledPose, vector))
  }
  public func unapplying(_ scaledPose: ScaledPose3D) -> Vector3D {
return spVector3D_makeWithVector(spScaledPose3D_unapplyToDirection(scaledPose, vector))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Vector3D {
        return spVector3D_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> Vector3D {
        return spVector3D_rotateByQuaternion(self, quaternion)
    }
  public func rotation(to other: Vector3D) -> Rotation3D {
        return spVector3D_rotationToVector(self, other)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Scalable3D {
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Vector3D {
        
        return spVector3D_scaleBy(self, x, y, z)
    }
  public func scaled(by size: Size3D) -> Vector3D {
        
        return spVector3D_scaleBySize(self, size)
    }
  public func uniformlyScaled(by scale: Swift.Double) -> Vector3D {
        return spVector3D_scaleUniform(self, scale)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : Shearable3D {
  public func sheared(_ shear: AxisWithFactors) -> Vector3D {
        
        return _shear(shearFunc: spVector3D_shear, shear: shear)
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
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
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
return spVector3D_makeWithVector(from.vector + (to.vector - from.vector) * t.vector)
  }
  public static func smoothstep(edge0: Vector3D, edge1: Vector3D, x: Vector3D) -> Vector3D {
let t = simd_clamp((x.vector - edge0.vector) / (edge1.vector - edge0.vector), simd_double3(repeating: 0), simd_double3(repeating: 1))
return spVector3D_makeWithVector(t * t * (3 - 2 * t))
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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public static func * (lhs: AffineTransform3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
  public static func * (lhs: Pose3DFloat, rhs: Rect3DFloat) -> Rect3DFloat {
        
        return rhs.applying(lhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public static func * (lhs: AffineTransform3DFloat, rhs: AffineTransform3DFloat) -> AffineTransform3DFloat {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout AffineTransform3DFloat, rhs: AffineTransform3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public static func * (lhs: ProjectiveTransform3DFloat, rhs: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
        
        let result = lhs.concatenating(rhs)
        
        return result
    }
  public static func *= (lhs: inout ProjectiveTransform3DFloat, rhs: ProjectiveTransform3DFloat) {
        
        lhs = lhs.concatenating(rhs)
    }
}
