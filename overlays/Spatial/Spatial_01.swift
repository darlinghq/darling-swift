import Darwin
import simd

@_exported import Spatial

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : @unchecked Swift.Sendable {
  public static var right: Vector3DFloat { __SPVector3DFloatMake(1, 0, 0) }
  public static var up: Vector3DFloat { __SPVector3DFloatMake(0, 1, 0) }
  public static var forward: Vector3DFloat { __SPVector3DFloatMake(0, 0, -1) }
  public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
        self = __SPVector3DFloatMake(x, y, z)
    }
  public init(_ xyz: simd.simd_float3) {
        self = __SPVector3DFloatMakeWithVector(xyz)
    }
  public init(_ size: Size3DFloat) {
        self = __SPVector3DFloatMakeWithSize(size)
    }
  public init(_ point: Point3DFloat) {
        self = __SPVector3DFloatMakeWithPoint(point)
    }
  public init(_ axis: RotationAxis3DFloat) {
        self = __SPVector3DFloatMakeWithRotationAxis(axis)
    }
  public func dot(_ other: Vector3DFloat) -> Swift.Float {
        return __SPVector3DFloatDotProduct(self, other)
    }
  public func cross(_ other: Vector3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatCrossProduct(self, other)
    }
  public var normalized: Vector3DFloat {
    get {
        return __SPVector3DFloatNormalize(self)
    }
  }
  public mutating func normalize() {
        self = __SPVector3DFloatNormalize(self)
    }
  public func projected(_ other: Vector3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatProject(self, other)
    }
  public func reflected(_ normal: Vector3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatReflect(self, normal)
    }
  public var length: Swift.Float {
    get {
        return __SPVector3DFloatLength(self)
    }
  }
  public var lengthSquared: Swift.Float {
    get {
        return __SPVector3DFloatLengthSquared(self)
    }
  }
  public func applying(_ transform: AffineTransform3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatApplyAffineTransform(self, transform)
    }
  public func applying(_ transform: ProjectiveTransform3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatApplyProjectiveTransform(self, transform)
    }
  public func unapplying(_ transform: AffineTransform3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatUnapplyAffineTransform(self, transform)
    }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatUnapplyProjectiveTransform(self, transform)
    }
  public func applying(_ pose: Pose3DFloat) -> Vector3DFloat {
return __SPVector3DFloatMakeWithVector(__SPPose3DFloatApplyToDirection(pose, vector))
  }
  public func unapplying(_ pose: Pose3DFloat) -> Vector3DFloat {
return __SPVector3DFloatMakeWithVector(__SPPose3DFloatUnapplyToDirection(pose, vector))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Vector3DFloat {
return __SPVector3DFloatMakeWithVector(__SPScaledPose3DFloatApplyToDirection(scaledPose, vector))
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Vector3DFloat {
return __SPVector3DFloatMakeWithVector(__SPScaledPose3DFloatUnapplyToDirection(scaledPose, vector))
  }
  public func rotated(by rotation: Rotation3DFloat) -> Vector3DFloat {
        return __SPVector3DFloatRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> Vector3DFloat {
        return __SPVector3DFloatRotateByQuaternion(self, quaternion)
    }
  public func rotation(to other: Vector3DFloat) -> Rotation3DFloat {
        return __SPVector3DFloatRotationToVector(self, other)
    }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Vector3DFloat {
        
        return __SPVector3DFloatScaleBy(self, x, y, z)
    }
  public func scaled(by size: Size3DFloat) -> Vector3DFloat {
        
        return __SPVector3DFloatScaleBySize(self, size)
    }
  public func uniformlyScaled(by scale: Swift.Float) -> Vector3DFloat {
        return __SPVector3DFloatScaleUniform(self, scale)
    }
  public func sheared(_ shear: AxisWithFactors) -> Vector3DFloat {
        
        return _shear(shearFunc: __SPVector3DFloatShear, shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (Vector3DFloat, Axis3D, Swift.Float, Swift.Float) -> Vector3DFloat, shear: AxisWithFactors) -> Vector3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Float(a), Float(b))
}
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.Equatable {
  public static func == (lhs: Vector3DFloat, rhs: Vector3DFloat) -> Swift.Bool {
        
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.Hashable {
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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.x = try container.decode(Float.self, forKey: "x")
self.y = try container.decode(Float.self, forKey: "y")
self.z = try container.decode(Float.self, forKey: "z")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Vector3DFloat(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public static func lerp(from: Vector3DFloat, to: Vector3DFloat, t: Vector3DFloat) -> Vector3DFloat {
return __SPVector3DFloatMakeWithVector(from.vector + (to.vector - from.vector) * t.vector)
  }
  public static func smoothstep(edge0: Vector3DFloat, edge1: Vector3DFloat, x: Vector3DFloat) -> Vector3DFloat {
let t = simd_clamp((x.vector - edge0.vector) / (edge1.vector - edge0.vector), simd_float3(repeating: 0), simd_float3(repeating: 1))
return __SPVector3DFloatMakeWithVector(t * t * (3 - 2 * t))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.x")
public let x: Axis3D = __SPAxisX
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.y")
public let y: Axis3D = __SPAxisY
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.z")
public let z: Axis3D = __SPAxisZ
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
  @available(*, deprecated, renamed: "Rotation3D.init(angle:axis:)")
  public init(axis: RotationAxis3D, angle: Angle2D) {
self = __SPRotation3DMakeWithQuaternion(simd_quaternion(angle.radians, simd_normalize(axis.vector)))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatf) {
self = __SPRotation3DMakeWithQuaternion(simd_quatd(vector: simd_double(quaternion.vector)))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatd) {
self = __SPRotation3DMakeWithQuaternion(quaternion)
  }
  @available(*, deprecated, renamed: "Rotation3D.init(position:target:up:)")
  public init(eye: Point3D, target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
self = __SPRotation3DMakeWithQuaternion(__SPRotation3DLook(target.vector - eye.vector, up.vector))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  @available(*, deprecated, renamed: "vector")
  public var simd: simd.simd_double3 {
    get {
            return self.vector
        }
    set {
            self.vector = newValue
        }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  @available(*, deprecated, renamed: "vector")
  public var simd: simd.simd_double3 {
    get {
            return self.vector
        }
    set {
            self.vector = newValue
        }
  }
  @available(*, deprecated, message: "This property is deprecated")
  public var origin: Point3D {
    get {
        return self
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D {
  @available(*, deprecated, renamed: "vector")
  public var simd: simd.simd_double3 {
    get {
            return self.vector
        }
    set {
            self.vector = newValue
        }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  @available(*, deprecated, renamed: "contains(anyOf:)")
  public func containsAny(of points: [Point3D]) -> Swift.Bool {
        return __SPSize3DContainsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  @available(*, deprecated, renamed: "contains(anyOf:)")
  public func containsAny(of points: [Point3D]) -> Swift.Bool {
        return __SPRect3DContainsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  @available(*, deprecated, message: "This function is deprecated")
  public func distance(to other: Rect3D) -> Swift.Double {
        return self.origin.distance(to: other.origin)
    }
  @available(*, deprecated, message: "This function is deprecated")
  public func rotation(to other: Rect3D) -> Rotation3D {
        return self.origin.rotation(to: other.origin)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> Point3D {
        return self.translated(by: Vector3D(size))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> Rect3D {
        return self.translated(by: Vector3D(size))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> Ray3D {
        return self.translated(by: Vector3D(size))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> Pose3D {
        return self.translated(by: Vector3D(size))
    }
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_double4x4) {
        
        self.init(matrix)
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_float4x4) {
        
        self.init(matrix)
    }
  #endif
}
