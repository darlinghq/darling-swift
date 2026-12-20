import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D {
  public var inverse: ScaledPose3D {
    get {
        return __SPScaledPose3DGetInverse(self)
    }
  }
  public func concatenating(_ transform: ScaledPose3D) -> ScaledPose3D {
        return __SPScaledPose3DConcatenation(self, transform)
    }
  public func concatenating(_ transform: Pose3D) -> ScaledPose3D {
        return __SPScaledPose3DConcatenation(self, transform)
    }
  public static var identity: ScaledPose3D {
    get {
        return __SPScaledPose3DIdentity
    }
  }
  public func flipped(along axis: Axis3D) -> ScaledPose3D {
        return __SPScaledPose3DFlip(self, axis)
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
        return __SPScaledPose3DTranslate(self, offset)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> ScaledPose3D {
        return __SPScaledPose3DRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> ScaledPose3D {
        return __SPScaledPose3DRotateByQuaternion(self, quaternion)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : @unchecked Swift.Sendable {
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ScaledPose3D : Swift.Equatable {
  public static func == (lhs: ScaledPose3D, rhs: ScaledPose3D) -> Swift.Bool {
        return __SPScaledPose3DEqualToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: ScaledPose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPScaledPose3DAlmostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return __SPScaledPose3DIsIdentity(self)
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
try container.encode(scale, forKey: "scale")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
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
return "ScaledPose3D(position: \(position), rotation: \(rotation), scale: \(scale))"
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
        return __SPScaledPose3DConcatenation(self, transform)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D {
  public init(position: Point3D = .zero, rotation: Rotation3D) {
        
        self = __SPPose3DMake(position, rotation)
    }
  public init(position: simd.simd_double3 = .zero, rotation: simd.simd_quatd) {
        
        self = __SPPose3DMakeWithVector(position, rotation)
    }
  public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
        
        let quaternion = simd_quatd(vector: simd_double(rotation.vector))
        
        self = __SPPose3DMakeWithVector(simd_double(position),
                                        quaternion)
    }
  public init(position: Point3D = .zero, target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = __SPPose3DMakeLookAt(position, target, up)
    }
  public init(forward: Vector3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
        
        self = __SPPose3DMakeLookAt(forward, up)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: AffineTransform3D) {
        
        let p = __SPPose3DMakeWithAffineTransform(transform)
        
        if __SPPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(transform: ProjectiveTransform3D) {
        
        let t = __SPPose3DMakeWithProjectiveTransform(transform)
        
        if __SPPose3DIsValid(t) {
            self = t
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_double4x4) {
        
        let p = __SPPose3DMakeWith4x4Matrix(matrix)
        
        if __SPPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public init?(_ matrix: simd.simd_float4x4) {
        
        let m = simd_double4x4(simd_double(matrix.columns.0),
                               simd_double(matrix.columns.1),
                               simd_double(matrix.columns.2),
                               simd_double(matrix.columns.3))
        
        let p = __SPPose3DMakeWith4x4Matrix(m)
        
        if __SPPose3DIsValid(p) {
            self = p
        } else {
            return nil
        }
    }
  #endif
  public var matrix: simd.simd_double4x4 {
    get {
        return __SPPose3DGet4x4Matrix(self)
    }
  }
  public var inverse: Pose3D {
    get {
        return __SPPose3DGetInverse(self)
    }
  }
  public func concatenating(_ transform: Pose3D) -> Pose3D {
        return __SPPose3DConcatenation(self, transform)
    }
  public static var identity: Pose3D {
    get {
        return __SPPose3DIdentity
    }
  }
  public func flipped(along axis: Axis3D) -> Pose3D {
        return __SPPose3DFlip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Translatable3D {
  public func translated(by offset: Vector3D) -> Pose3D {
        return __SPPose3DTranslate(self, offset)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Pose3D {
        return __SPPose3DRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatd) -> Pose3D {
        return __SPPose3DRotateByQuaternion(self, quaternion)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Swift.Equatable {
  public static func == (lhs: Pose3D, rhs: Pose3D) -> Swift.Bool {
        return __SPPose3DEqualToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: Pose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPPose3DAlmostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return __SPPose3DIsIdentity(self)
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.position = try container.decode(Point3D.self, forKey: "position")
self.rotation = try container.decode(Rotation3D.self, forKey: "rotation")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Pose3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Pose3D(position: \(position), rotation: \(rotation))"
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
