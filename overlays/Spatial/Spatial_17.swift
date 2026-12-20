import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotatable3D {
  public mutating func rotate(by rotation: Rotation3D) {
self = rotated(by: rotation)
  }
  public mutating func rotate(by rotation: simd.simd_quatd) {
self = rotated(by: rotation)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public enum AxisWithFactors {
  case xAxis(yShearFactor: Swift.Double, zShearFactor: Swift.Double)
  case yAxis(xShearFactor: Swift.Double, zShearFactor: Swift.Double)
  case zAxis(xShearFactor: Swift.Double, yShearFactor: Swift.Double)
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Shearable3D {
  func sheared(_ shear: AxisWithFactors) -> Self
  mutating func shear(_ shear: AxisWithFactors)
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Shearable3D {
  public mutating func shear(_ shear: AxisWithFactors) {
self = sheared(shear)
  }
  @usableFromInline
  internal func _shear(shearFunc: (Self, Axis3D, Swift.Double, Swift.Double) -> Self, shear: AxisWithFactors) -> Self {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, spAxisX, Double(a), Double(b))
case .yAxis(let a, let b): return shearFunc(self, spAxisY, Double(a), Double(b))
case .zAxis(let a, let b): return shearFunc(self, spAxisZ, Double(a), Double(b))
}
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Volumetric {
  var size: Size3D { get }
  func contains(_ other: Self) -> Swift.Bool
  func contains(point: Point3D) -> Swift.Bool
  func union(_ other: Self) -> Self
  func intersection(_ other: Self) -> Self?
  mutating func formIntersection(_ other: Self)
  mutating func formUnion(_ other: Self)
  @available(*, deprecated, renamed: "contains(anyOf:)")
  func containsAny(of points: [Point3D]) -> Swift.Bool
  func contains(anyOf points: [Point3D]) -> Swift.Bool
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Volumetric {
  public mutating func formIntersection(_ other: Self) {
if let i = intersection(other) { self = i }
  }
  public mutating func formUnion(_ other: Self) {
self = union(other)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public struct Dimension3DSet : Swift.OptionSet {
  public let rawValue: Swift.Int
  public static let x: Dimension3DSet = Dimension3DSet(rawValue: 1)
  public static let y: Dimension3DSet = Dimension3DSet(rawValue: 2)
  public static let z: Dimension3DSet = Dimension3DSet(rawValue: 4)
  public static let all: Dimension3DSet = Dimension3DSet(rawValue: 7)
  public init(rawValue: Swift.Int) {
self.rawValue = rawValue
  }
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias ArrayLiteralElement = Dimension3DSet
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias Element = Dimension3DSet
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias RawValue = Swift.Int
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  public static var one: Size3D { spSize3D_make(1, 1, 1) }
  public init(width: Swift.Double = 0, height: Swift.Double = 0, depth: Swift.Double = 0) {
        self = spSize3D_make(width, height, depth)
    }
  public init(_ xyz: simd.simd_double3) {
        self = spSize3D_makeWithVector(xyz)
    }
  public init(_ point: Point3D) {
        self = spSize3D_makeWithPoint(point)
    }
  public init(_ xyz: Vector3D) {
        self = spSize3D_makeWithVector(xyz)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Primitive3D {
  public func unapplying(_ transform: AffineTransform3D) -> Size3D {
        
        let unapplied = spSize3D_unapplyAffineTransform(self, transform)
        
        if spSize3D_isValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Size3D {
        
        let unapplied = spSize3D_unapplyProjectiveTransform(self, transform)
        
        if spSize3D_isValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func applying(_ pose: Pose3D) -> Size3D {
return spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spPose3D_applyToDirection(pose, $0) }.size
  }
  public func unapplying(_ pose: Pose3D) -> Size3D {
return spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spPose3D_unapplyToDirection(pose, $0) }.size
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Size3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Size3D {
return spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spScaledPose3D_applyToDirection(scaledPose, $0) }.size
  }
  public func unapplying(_ scaledPose: ScaledPose3D) -> Size3D {
return spRect3D_bounds(spRect3D_makeAtOriginWithVector(.zero, vector)) { spScaledPose3D_unapplyToDirection(scaledPose, $0) }.size
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Scalable3D {
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Size3D {
        
        return spSize3D_scaleBy(self, x, y, z)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Rotatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Shearable3D {
  public func sheared(_ shear: AxisWithFactors) -> Size3D {
        
        return _shear(shearFunc: spSize3D_shear, shear: shear)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Volumetric {
  public var size: Size3D {
    get {
return self
    }
  }
  public func contains(anyOf points: [Point3D]) -> Swift.Bool {
        return spSize3D_containsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  public func intersection(_ other: Size3D) -> Size3D? {
        let intersection = spSize3D_intersection(self, other)
        
        if intersection != Size3D.zero {
            return intersection
        } else {
            return nil
        }
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Swift.Equatable {
  public static func == (lhs: Size3D, rhs: Size3D) -> Swift.Bool {
        return lhs.width == rhs.width && lhs.height == rhs.height && lhs.depth == rhs.depth
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(width)
hasher.combine(height)
hasher.combine(depth)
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
extension Size3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(width, forKey: "width")
try container.encode(height, forKey: "height")
try container.encode(depth, forKey: "depth")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.width = try container.decode(Double.self, forKey: "width")
self.height = try container.decode(Double.self, forKey: "height")
self.depth = try container.decode(Double.self, forKey: "depth")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(width: \(width), height: \(height), depth: \(depth))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Size3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "width", value: width as Any), (label: "height", value: height as Any), (label: "depth", value: depth as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D : @unchecked Swift.Sendable {
  public init(_ quaternion: simd.simd_quatd) {
self = spRotation3D_makeWithQuaternion(quaternion)
  }
  public var angle: Angle2D {
    get {
return Angle2D(radians: simd_angle(quaternion))
    }
    set {
self = Rotation3D(axis: axis, angle: newValue)
    }
  }
  public var axis: RotationAxis3D {
    get {
let a = simd_axis(quaternion)
return spRotationAxis3D_makeWithVector(a)
    }
    set {
self = Rotation3D(axis: newValue, angle: angle)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
  public init(position: Point3D = Point3D(x: 0, y: 0, z: 0), target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
self = spRotation3D_makeWithQuaternion(spRotation3D_look(target.vector - position.vector, up.vector))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public init(forward: Vector3D) {
self = spRotation3D_makeWithQuaternion(spRotation3D_look(forward.vector, simd_double3(0, 1, 0)))
  }
}
extension Rotation3D {
  @available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
  @backDeployed(before: macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0)
  public init() {
        self = Rotation3D(simd_quaternion(simd_double4(x: 0, y: 0, z: 0, w: 1)))
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rotation3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Rotation3D {
return spRotation3D_makeWithQuaternion(simd_mul(rotation.quaternion, quaternion))
  }
  public func rotated(by quaternion: simd.simd_quatd) -> Rotation3D {
return spRotation3D_makeWithQuaternion(simd_mul(quaternion, self.quaternion))
  }
  public enum SlerpPath {
    case shortest
    case longest
    case automatic
    public static func == (a: Rotation3D.SlerpPath, b: Rotation3D.SlerpPath) -> Swift.Bool {
switch (a, b) {
case (.shortest, .shortest), (.longest, .longest), (.automatic, .automatic): return true
default: return false
}
    }
    public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(self == .shortest ? 0 : self == .longest ? 1 : 2)
    }
    public var hashValue: Swift.Int {
      get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
      }
    }
  }
  public static func slerp(from: Rotation3D, to: Rotation3D, t: Swift.Double, along path: Rotation3D.SlerpPath = .shortest) -> Rotation3D {
let dot = simd_dot(from.quaternion.vector, to.quaternion.vector)
let useLong: Bool
switch path {
case .shortest: useLong = false
case .longest: useLong = true
case .automatic: useLong = false
}
let goesLong = useLong ? dot > 0 : dot < 0
let target = goesLong ? simd_quatd(vector: -to.quaternion.vector) : to.quaternion
return spRotation3D_makeWithQuaternion(simd_slerp(from.quaternion, target, t))
  }
}
