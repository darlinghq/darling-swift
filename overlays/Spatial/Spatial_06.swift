import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Point3D {
  public init(_ coords: SphericalCoordinates3D) {
let c = cos(coords.inclination.radians)
let v = simd_double3(coords.radius * c * sin(coords.azimuth.radians), coords.radius * sin(coords.inclination.radians), coords.radius * c * cos(coords.azimuth.radians))
self = spPoint3D_makeWithVector(v)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Vector3D {
  public init(_ coords: SphericalCoordinates3D) {
let c = cos(coords.inclination.radians)
let v = simd_double3(coords.radius * c * sin(coords.azimuth.radians), coords.radius * sin(coords.inclination.radians), coords.radius * c * cos(coords.azimuth.radians))
self = spVector3D_makeWithVector(v)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension SphericalCoordinates3D : Swift.Equatable {
  public static func == (lhs: SphericalCoordinates3D, rhs: SphericalCoordinates3D) -> Swift.Bool {
        
        return lhs.radius == rhs.radius && lhs.inclination == rhs.inclination && lhs.azimuth == rhs.azimuth
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension SphericalCoordinates3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(radius)
hasher.combine(inclination)
hasher.combine(azimuth)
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
extension SphericalCoordinates3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(radius, forKey: "radius")
try container.encode(inclination, forKey: "inclination")
try container.encode(azimuth, forKey: "azimuth")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.radius = try container.decode(Double.self, forKey: "radius")
self.inclination = try container.decode(Angle2D.self, forKey: "inclination")
self.azimuth = try container.decode(Angle2D.self, forKey: "azimuth")
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension SphericalCoordinates3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(radius: \(radius), inclination: \(inclination), azimuth: \(azimuth))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension SphericalCoordinates3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "radius", value: radius as Any), (label: "inclination", value: inclination as Any), (label: "azimuth", value: azimuth as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat : @unchecked Swift.Sendable {
  public init(x: Swift.Float, y: Swift.Float, z: Swift.Float) {
let v = simd_float3(x, y, z)
let r = simd_length(v)
self.init(radius: r, inclination: Angle2DFloat(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2DFloat(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ vector: simd.simd_float3) {
let v = vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2DFloat(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2DFloat(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ point: Point3DFloat) {
let v = point.vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2DFloat(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2DFloat(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
  public init(_ vector: Vector3DFloat) {
let v = vector.vector
let r = simd_length(v)
self.init(radius: r, inclination: Angle2DFloat(radians: atan2(v.y, hypot(v.x, v.z))), azimuth: Angle2DFloat(radians: (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(_ coords: SphericalCoordinates3DFloat) {
let c = cos(coords.inclination.radians)
let v = simd_float3(coords.radius * c * sin(coords.azimuth.radians), coords.radius * sin(coords.inclination.radians), coords.radius * c * cos(coords.azimuth.radians))
self = spPoint3DFloat_makeWithVector(v)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public init(_ coords: SphericalCoordinates3DFloat) {
let c = cos(coords.inclination.radians)
let v = simd_float3(coords.radius * c * sin(coords.azimuth.radians), coords.radius * sin(coords.inclination.radians), coords.radius * c * cos(coords.azimuth.radians))
self = spVector3DFloat_makeWithVector(v)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat : Swift.Equatable {
  public static func == (lhs: SphericalCoordinates3DFloat, rhs: SphericalCoordinates3DFloat) -> Swift.Bool {
        
        return lhs.radius == rhs.radius && lhs.inclination == rhs.inclination && lhs.azimuth == rhs.azimuth
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(radius)
hasher.combine(inclination)
hasher.combine(azimuth)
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
extension SphericalCoordinates3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(radius, forKey: "radius")
try container.encode(inclination, forKey: "inclination")
try container.encode(azimuth, forKey: "azimuth")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.radius = try container.decode(Float.self, forKey: "radius")
self.inclination = try container.decode(Angle2DFloat.self, forKey: "inclination")
self.azimuth = try container.decode(Angle2DFloat.self, forKey: "azimuth")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(radius: \(radius), inclination: \(inclination), azimuth: \(azimuth))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "radius", value: radius as Any), (label: "inclination", value: inclination as Any), (label: "azimuth", value: azimuth as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = spPoint3DFloat_make(Float(source[0]), Float(source[1]), Float(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = spVector3DFloat_make(Float(source[0]), Float(source[1]), Float(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = spSize3DFloat_make(Float(source[0]), Float(source[1]), Float(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = SphericalCoordinates3DFloat(radius: Float(source[0]), inclination: Angle2DFloat(radians: Float(source[1])), azimuth: Angle2DFloat(radians: Float(source[2])))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = spRotation3DFloat_makeWithQuaternion(simd_quatf(vector: simd_float4(Float(source[0]), Float(source[1]), Float(source[2]), Float(source[3]))))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat {
  public init(_ source: simd.simd_packed_float4) {
self = spRotationAxis3DFloat_make(Float(source[0]), Float(source[1]), Float(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD4 where Scalar == Swift.Float {
  public init(_ point: Point3DFloat) {
self.init(point.x, point.y, point.z, 0)
  }
  public init(_ vector: Vector3DFloat) {
self.init(vector.x, vector.y, vector.z, 0)
  }
  public init(_ size: Size3DFloat) {
self.init(size.width, size.height, size.depth, 0)
  }
  public init(_ point: SphericalCoordinates3DFloat) {
self.init(point.radius, point.inclination.radians, point.azimuth.radians, 0)
  }
  public init(_ point: Rotation3DFloat) {
self = point.quaternion.vector
  }
  public init(_ point: RotationAxis3DFloat) {
self.init(point.x, point.y, point.z, 0)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D {
  public init(_ source: simd.simd_packed_double4) {
self = spPoint3D_make(Double(source[0]), Double(source[1]), Double(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D {
  public init(_ source: simd.simd_packed_double4) {
self = spVector3D_make(Double(source[0]), Double(source[1]), Double(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D {
  public init(_ source: simd.simd_packed_double4) {
self = spSize3D_make(Double(source[0]), Double(source[1]), Double(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3D {
  public init(_ source: simd.simd_packed_double4) {
self = SphericalCoordinates3D(radius: Double(source[0]), inclination: Angle2D(radians: Double(source[1])), azimuth: Angle2D(radians: Double(source[2])))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3D {
  public init(_ source: simd.simd_packed_double4) {
self = spRotation3D_makeWithQuaternion(simd_quatd(vector: simd_double4(Double(source[0]), Double(source[1]), Double(source[2]), Double(source[3]))))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3D {
  public init(_ source: simd.simd_packed_double4) {
self = spRotationAxis3D_make(Double(source[0]), Double(source[1]), Double(source[2]))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD4 where Scalar == Swift.Double {
  public init(_ point: Point3D) {
self.init(point.x, point.y, point.z, 0)
  }
  public init(_ vector: Vector3D) {
self.init(vector.x, vector.y, vector.z, 0)
  }
  public init(_ size: Size3D) {
self.init(size.width, size.height, size.depth, 0)
  }
  public init(_ point: SphericalCoordinates3D) {
self.init(point.radius, point.inclination.radians, point.azimuth.radians, 0)
  }
  public init(_ point: Rotation3D) {
self = point.quaternion.vector
  }
  public init(_ point: RotationAxis3D) {
self.init(point.x, point.y, point.z, 0)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public func unapplying(_ transform: AffineTransform3DFloat) -> Rect3DFloat {
        
        let unapplied = spRect3DFloat_unapplyAffineTransform(self, transform)
        
        if unapplied.isNull {
            return self
        } else {
            return unapplied
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Rect3DFloat {
        
        let unapplied = spRect3DFloat_unapplyProjectiveTransform(self, transform)
        
        if unapplied.isNull {
            return self
        } else {
            return unapplied
        }
    }
  public func applying(_ pose: Pose3DFloat) -> Rect3DFloat {
return spRect3DFloat_bounds(self) { spPose3DFloat_applyToPoint(pose, $0) }
  }
  public func unapplying(_ pose: Pose3DFloat) -> Rect3DFloat {
return spRect3DFloat_bounds(self) { spPose3DFloat_unapplyToPoint(pose, $0) }
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Rect3DFloat {
return spRect3DFloat_bounds(self) { spScaledPose3DFloat_applyToPoint(scaledPose, $0) }
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Rect3DFloat {
return spRect3DFloat_bounds(self) { spScaledPose3DFloat_unapplyToPoint(scaledPose, $0) }
  }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Rect3DFloat {
        
        return spRect3DFloat_scaleBy(self, x, y, z)
    }
  public func sheared(_ shear: AxisWithFactors) -> Rect3DFloat {
        
        return _shear(shearFunc: spRect3DFloat_shear,
                      shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (Rect3DFloat, Axis3D, Swift.Float, Swift.Float) -> Rect3DFloat, shear: AxisWithFactors) -> Rect3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, spAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, spAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, spAxisZ, Float(a), Float(b))
}
  }
  public func contains(anyOf points: [Point3DFloat]) -> Swift.Bool {
        return spRect3DFloat_containsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  public mutating func formInset(by dXYZ: Size3DFloat) {
        
        self = self.inset(by: dXYZ)
    }
  public func intersection(_ other: Rect3DFloat) -> Rect3DFloat? {
        let intersection = spRect3DFloat_intersection(self, other)
        
        if intersection.origin.isFinite {
            return intersection
        } else {
            return nil
        }
    }
}
