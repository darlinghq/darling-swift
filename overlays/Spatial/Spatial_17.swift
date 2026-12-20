import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Translatable3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  func translated(by size: Size3D) -> Self
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  mutating func translate(by size: Size3D)
  func translated(by vector: Vector3D) -> Self
  mutating func translate(by vector: Vector3D)
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Translatable3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public mutating func translate(by size: Size3D) {
        self = self.translated(by: size)
    }
  public func translated(by vector: Vector3D) -> Self {
        return self.translated(by: vector)
    }
  public mutating func translate(by vector: Vector3D) {
        self = self.translated(by: vector)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Scalable3D {
  func scaledBy(x: Swift.Double, y: Swift.Double, z: Swift.Double) -> Self
  mutating func scaleBy(x: Swift.Double, y: Swift.Double, z: Swift.Double)
  func scaled(by size: Size3D) -> Self
  mutating func scale(by size: Size3D)
  func uniformlyScaled(by scale: Swift.Double) -> Self
  mutating func uniformlyScale(by scale: Swift.Double)
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Scalable3D {
  public mutating func scaleBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) {
self = scaledBy(x: x, y: y, z: z)
  }
  public mutating func scale(by scale: Size3D) {
self = scaled(by: scale)
  }
  public mutating func uniformlyScale(by scale: Swift.Double) {
self = uniformlyScaled(by: scale)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Rotatable3D {
  func rotated(by rotation: Rotation3D) -> Self
  mutating func rotate(by rotation: Rotation3D)
  func rotated(by quaternion: simd.simd_quatd) -> Self
  mutating func rotate(by quaternion: simd.simd_quatd)
}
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
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Double(a), Double(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Double(a), Double(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Double(a), Double(b))
}
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Volumetric {
  var size: Size3D { get }
  func contains(_ other: Self) -> Swift.Bool
  func contains(point: Point3D) -> Swift.Bool
  func union(_ other: Self) -> Self
  #if compiler(>=5.3) && $NonescapableTypes
  func intersection(_ other: Self) -> Self?
  #endif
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
  public static var one: Size3D { __SPSize3DMake(1, 1, 1) }
  public init(width: Swift.Double = 0, height: Swift.Double = 0, depth: Swift.Double = 0) {
        self = __SPSize3DMake(width, height, depth)
    }
  public init(_ xyz: simd.simd_double3) {
        self = __SPSize3DMakeWithVector(xyz)
    }
  public init(_ point: Point3D) {
        self = __SPSize3DMakeWithPoint(point)
    }
  public init(_ xyz: Vector3D) {
        self = __SPSize3DMakeWithVector(xyz)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Primitive3D {
  public func unapplying(_ transform: AffineTransform3D) -> Size3D {
        
        let unapplied = __SPSize3DUnapplyAffineTransform(self, transform)
        
        if __SPSize3DIsValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Size3D {
        
        let unapplied = __SPSize3DUnapplyProjectiveTransform(self, transform)
        
        if __SPSize3DIsValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func applying(_ pose: Pose3D) -> Size3D {
return __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPPose3DApplyToDirection(pose, $0) }.size
  }
  public func unapplying(_ pose: Pose3D) -> Size3D {
return __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPPose3DUnapplyToDirection(pose, $0) }.size
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Size3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Size3D {
return __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPScaledPose3DApplyToDirection(scaledPose, $0) }.size
  }
  public func unapplying(_ scaledPose: ScaledPose3D) -> Size3D {
return __SPRect3DBounds(__SPRect3DMakeAtOriginWithVector(.zero, vector)) { __SPScaledPose3DUnapplyToDirection(scaledPose, $0) }.size
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Scalable3D {
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Size3D {
        
        return __SPSize3DScaleBy(self, x, y, z)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Rotatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D : Shearable3D {
  public func sheared(_ shear: AxisWithFactors) -> Size3D {
        
        return _shear(shearFunc: __SPSize3DShear, shear: shear)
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
        return __SPSize3DContainsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public func intersection(_ other: Size3D) -> Size3D? {
        let intersection = __SPSize3DIntersection(self, other)
        
        if intersection != Size3D.zero {
            return intersection
        } else {
            return nil
        }
    }
  #endif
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(width, forKey: "width")
try container.encode(height, forKey: "height")
try container.encode(depth, forKey: "depth")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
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
return "Size3D(width: \(width), height: \(height), depth: \(depth))"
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
self = __SPRotation3DMakeWithQuaternion(quaternion)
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
return __SPRotationAxis3DMakeWithVector(a)
    }
    set {
self = Rotation3D(axis: newValue, angle: angle)
    }
  }
}
