import Darwin
import simd

@_exported import Spatial

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : @unchecked Swift.Sendable {
  public static var right: Vector3DFloat { spVector3DFloat_make(1, 0, 0) }
  public static var up: Vector3DFloat { spVector3DFloat_make(0, 1, 0) }
  public static var forward: Vector3DFloat { spVector3DFloat_make(0, 0, 1) }
  public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
        self = spVector3DFloat_make(x, y, z)
    }
  public init(_ xyz: simd.simd_float3) {
        self = spVector3DFloat_makeWithVector(xyz)
    }
  public init(_ size: Size3DFloat) {
        self = spVector3DFloat_makeWithSize(size)
    }
  public init(_ point: Point3DFloat) {
        self = spVector3DFloat_makeWithPoint(point)
    }
  public init(_ axis: RotationAxis3DFloat) {
        self = spVector3DFloat_makeWithRotationAxis(axis)
    }
  public func dot(_ other: Vector3DFloat) -> Swift.Float {
        return spVector3DFloat_dotProduct(self, other)
    }
  public func cross(_ other: Vector3DFloat) -> Vector3DFloat {
        return spVector3DFloat_crossProduct(self, other)
    }
  public var normalized: Vector3DFloat {
    get {
        return spVector3DFloat_normalize(self)
    }
  }
  public mutating func normalize() {
        self = spVector3DFloat_normalize(self)
    }
  public func projected(_ other: Vector3DFloat) -> Vector3DFloat {
        return spVector3DFloat_project(self, other)
    }
  public func reflected(_ normal: Vector3DFloat) -> Vector3DFloat {
        return spVector3DFloat_reflect(self, normal)
    }
  public var length: Swift.Float {
    get {
        return spVector3DFloat_length(self)
    }
  }
  public var lengthSquared: Swift.Float {
    get {
        return spVector3DFloat_lengthSquared(self)
    }
  }
  public func applying(_ transform: AffineTransform3DFloat) -> Vector3DFloat {
        return spVector3DFloat_applyAffineTransform(self, transform)
    }
  public func applying(_ transform: ProjectiveTransform3DFloat) -> Vector3DFloat {
        return spVector3DFloat_applyProjectiveTransform(self, transform)
    }
  public func unapplying(_ transform: AffineTransform3DFloat) -> Vector3DFloat {
        return spVector3DFloat_unapplyAffineTransform(self, transform)
    }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Vector3DFloat {
        return spVector3DFloat_unapplyProjectiveTransform(self, transform)
    }
  public func applying(_ pose: Pose3DFloat) -> Vector3DFloat {
return spVector3DFloat_makeWithVector(spPose3DFloat_applyToDirection(pose, vector))
  }
  public func unapplying(_ pose: Pose3DFloat) -> Vector3DFloat {
return spVector3DFloat_makeWithVector(spPose3DFloat_unapplyToDirection(pose, vector))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Vector3DFloat {
return spVector3DFloat_makeWithVector(spScaledPose3DFloat_applyToDirection(scaledPose, vector))
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Vector3DFloat {
return spVector3DFloat_makeWithVector(spScaledPose3DFloat_unapplyToDirection(scaledPose, vector))
  }
  public func rotated(by rotation: Rotation3DFloat) -> Vector3DFloat {
        return spVector3DFloat_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> Vector3DFloat {
        return spVector3DFloat_rotateByQuaternion(self, quaternion)
    }
  public func rotation(to other: Vector3DFloat) -> Rotation3DFloat {
        return spVector3DFloat_rotationToVector(self, other)
    }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Vector3DFloat {
        
        return spVector3DFloat_scaleBy(self, x, y, z)
    }
  public func scaled(by size: Size3DFloat) -> Vector3DFloat {
        
        return spVector3DFloat_scaleBySize(self, size)
    }
  public func uniformlyScaled(by scale: Swift.Float) -> Vector3DFloat {
        return spVector3DFloat_scaleUniform(self, scale)
    }
  public func sheared(_ shear: AxisWithFactors) -> Vector3DFloat {
        
        return _shear(shearFunc: spVector3DFloat_shear, shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (Vector3DFloat, Axis3D, Swift.Float, Swift.Float) -> Vector3DFloat, shear: AxisWithFactors) -> Vector3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, spAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, spAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, spAxisZ, Float(a), Float(b))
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
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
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
return "(x: \(x), y: \(y), z: \(z))"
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
return spVector3DFloat_makeWithVector(from.vector + (to.vector - from.vector) * t.vector)
  }
  public static func smoothstep(edge0: Vector3DFloat, edge1: Vector3DFloat, x: Vector3DFloat) -> Vector3DFloat {
let t = simd_clamp((x.vector - edge0.vector) / (edge1.vector - edge0.vector), simd_float3(repeating: 0), simd_float3(repeating: 1))
return spVector3DFloat_makeWithVector(t * t * (3 - 2 * t))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.x")
public let x: Axis3D = spAxisX
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.y")
public let y: Axis3D = spAxisY
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.z")
public let z: Axis3D = spAxisZ
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
  @available(*, deprecated, renamed: "Rotation3D.init(angle:axis:)")
  public init(axis: RotationAxis3D, angle: Angle2D) {
self = spRotation3D_makeWithQuaternion(simd_quaternion(angle.radians, simd_normalize(axis.vector)))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatf) {
self = spRotation3D_makeWithQuaternion(simd_quatd(vector: simd_double(quaternion.vector)))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatd) {
self = spRotation3D_makeWithQuaternion(quaternion)
  }
  @available(*, deprecated, renamed: "Rotation3D.init(position:target:up:)")
  public init(eye: Point3D, target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
self = spRotation3D_makeWithQuaternion(spRotation3D_look(target.vector - eye.vector, up.vector))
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
        return spSize3D_containsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  @available(*, deprecated, renamed: "contains(anyOf:)")
  public func containsAny(of points: [Point3D]) -> Swift.Bool {
        return spRect3D_containsAnyPoint(self,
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
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_double4x4) {
        
        self.init(matrix)
    }
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_float4x4) {
        
        self.init(matrix)
    }
}
