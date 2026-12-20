import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D {
  public var inverse: ScaledPose3D {
    get {
        return spScaledPose3D_getInverse(self)
    }
  }
  public func concatenating(_ transform: ScaledPose3D) -> ScaledPose3D {
        return spScaledPose3D_concatenation(self, transform)
    }
  public func concatenating(_ transform: Pose3D) -> ScaledPose3D {
        return spScaledPose3D_concatenation(self, transform)
    }
  public static var identity: ScaledPose3D {
    get {
        return spScaledPose3D_identity
    }
  }
  public func flipped(along axis: Axis3D) -> ScaledPose3D {
        return spScaledPose3D_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Translatable3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> ScaledPose3D {
        return self.translated(by: Vector3D(size))
    }
  public func translated(by offset: Vector3D) -> ScaledPose3D {
        return spScaledPose3D_translate(self, offset)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> ScaledPose3D {
        return spScaledPose3D_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> ScaledPose3D {
        return spScaledPose3D_rotateByQuaternion(self, quaternion)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : @unchecked Swift.Sendable {
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.Equatable {
  public static func == (lhs: ScaledPose3D, rhs: ScaledPose3D) -> Swift.Bool {
        return spScaledPose3D_equalToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: ScaledPose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spScaledPose3D_almostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return spScaledPose3D_isIdentity(self)
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(position)
hasher.combine(rotation)
hasher.combine(scale)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
try container.encode(scale, forKey: "scale")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.position = try container.decode(Point3D.self, forKey: "position")
self.rotation = try container.decode(Rotation3D.self, forKey: "rotation")
self.scale = try container.decode(Double.self, forKey: "scale")
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(position: \(position), rotation: \(rotation), scale: \(scale))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "position", value: position as Any), (label: "rotation", value: rotation as Any), (label: "scale", value: scale as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Pose3D {
  public func concatenating(_ transform: ScaledPose3D) -> ScaledPose3D {
        return spScaledPose3D_concatenation(self, transform)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D {
  public init(position: Point3D = .zero, rotation: Rotation3D) {
        
        self = spPose3D_make(position, rotation)
    }
  public init(position: simd.simd_double3 = .zero, rotation: simd.simd_quatd) {
        
        self = spPose3D_makeWithVector(position, rotation)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
        
        let quaternion = simd_quatd(vector: simd_double(rotation.vector))
        
        self = spPose3D_makeWithVector(simd_double(position),
                                        quaternion)
    }
  public init(position: Point3D = .zero, target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = spPose3D_makeLookAt(position, target, up)
    }
  public init(forward: Vector3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = spPose3D_makeLookAt(forward, up)
    }
  public init?(transform: AffineTransform3D) {
        
        let p = spPose3D_makeWithAffineTransform(transform)
        
        if spPose3D_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public init?(transform: ProjectiveTransform3D) {
        
        let t = spPose3D_makeWithProjectiveTransform(transform)
        
        if spPose3D_isValid(t) {
            self = t
        } else {
            return nil
        }
    }
  public init?(_ matrix: simd.simd_double4x4) {
        
        let p = spPose3D_makeWith4x4Matrix(matrix)
        
        if spPose3D_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public init?(_ matrix: simd.simd_float4x4) {
        
        let m = simd_double4x4(simd_double(matrix.columns.0),
                               simd_double(matrix.columns.1),
                               simd_double(matrix.columns.2),
                               simd_double(matrix.columns.3))
        
        let p = spPose3D_makeWith4x4Matrix(m)
        
        if spPose3D_isValid(p) {
            self = p
        } else {
            return nil
        }
    }
  public var matrix: simd.simd_double4x4 {
    get {
        return spPose3D_get4x4Matrix(self)
    }
  }
  public var inverse: Pose3D {
    get {
        return spPose3D_getInverse(self)
    }
  }
  public func concatenating(_ transform: Pose3D) -> Pose3D {
        return spPose3D_concatenation(self, transform)
    }
  public static var identity: Pose3D {
    get {
        return spPose3D_identity
    }
  }
  public func flipped(along axis: Axis3D) -> Pose3D {
        return spPose3D_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Translatable3D {
  public func translated(by offset: Vector3D) -> Pose3D {
        return spPose3D_translate(self, offset)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Pose3D {
        return spPose3D_rotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> Pose3D {
        return spPose3D_rotateByQuaternion(self, quaternion)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Swift.Equatable {
  public static func == (lhs: Pose3D, rhs: Pose3D) -> Swift.Bool {
        return spPose3D_equalToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Pose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spPose3D_almostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return spPose3D_isIdentity(self)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(position)
hasher.combine(rotation)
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
extension Pose3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.position = try container.decode(Point3D.self, forKey: "position")
self.rotation = try container.decode(Rotation3D.self, forKey: "rotation")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(position: \(position), rotation: \(rotation))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Pose3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "position", value: position as Any), (label: "rotation", value: rotation as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension SphericalCoordinates3D : @unchecked Swift.Sendable {
  public init(x: Swift.Double, y: Swift.Double, z: Swift.Double) {
let v = simd_double3(x, y, z)
let r = simd_length(v)
self.init(radius: r, inclination: Angle2D(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2D(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ vector: simd.simd_double3) {
let v = vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2D(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2D(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ point: Point3D) {
let v = point.vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2D(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2D(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ vector: Vector3D) {
let v = vector.vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2D(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2D(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
}
