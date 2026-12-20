import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public var inverse: ScaledPose3DFloat {
    get {
        return __SPScaledPose3DFloatGetInverse(self)
    }
  }
  public func concatenating(_ transform: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(self, transform)
    }
  public func concatenating(_ transform: Pose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(self, transform)
    }
  public static var identity: ScaledPose3DFloat {
    get {
        return __SPScaledPose3DFloatIdentity
    }
  }
  public func flipped(along axis: Axis3D) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatFlip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func rotated(by rotation: Rotation3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatRotate(self, rotation)
    }
  public func rotated(by quaternion: simd.simd_quatf) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatRotateByQuaternion(self, quaternion)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.Equatable {
  public static func == (lhs: ScaledPose3DFloat, rhs: ScaledPose3DFloat) -> Swift.Bool {
        return __SPScaledPose3DFloatEqualToPose(lhs, rhs)
    }
  public func isApproximatelyEqual(to other: ScaledPose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPScaledPose3DFloatAlmostEqualToPose(self, other, tolerance)
    }
  public var isIdentity: Swift.Bool {
    get {
        return __SPScaledPose3DFloatIsIdentity(self)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.Hashable {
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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(position, forKey: "position")
try container.encode(rotation, forKey: "rotation")
try container.encode(scale, forKey: "scale")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.position = try container.decode(Point3DFloat.self, forKey: "position")
self.rotation = try container.decode(Rotation3DFloat.self, forKey: "rotation")
self.scale = try container.decode(Float.self, forKey: "scale")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "ScaledPose3DFloat(position: \(position), rotation: \(rotation), scale: \(scale))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "position", value: position as Any), (label: "rotation", value: rotation as Any), (label: "scale", value: scale as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat {
  public func concatenating(_ transform: ScaledPose3DFloat) -> ScaledPose3DFloat {
        return __SPScaledPose3DFloatConcatenation(self, transform)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpace3D {
  associatedtype AncestorCoordinateSpace : CoordinateSpace3D
  #if compiler(>=5.3) && $NonescapableTypes
  var ancestorSpace: Self.AncestorCoordinateSpace? { get }
  #endif
  func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D
  func transform(from targetCoordinateSpace: Self) throws -> ProjectiveTransform3D
  var coordinateSpaceID: String? { get }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D {
  public func transform(from target: Self) throws -> ProjectiveTransform3D {
return try __SPCoordinateSpaceTransform(from: target, to: self)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public static var one: Size3DFloat { __SPSize3DFloatMake(1, 1, 1) }
  public init(width: Swift.Float = 0, height: Swift.Float = 0, depth: Swift.Float = 0) {
        self = __SPSize3DFloatMake(width, height, depth)
    }
  public init(_ xyz: simd.simd_float3) {
        self = __SPSize3DFloatMakeWithVector(xyz)
    }
  public init(_ point: Point3DFloat) {
        self = __SPSize3DFloatMakeWithPoint(point)
    }
  public init(_ xyz: Vector3DFloat) {
        self = __SPSize3DFloatMakeWithVector(xyz)
    }
  public func unapplying(_ transform: AffineTransform3DFloat) -> Size3DFloat {
        
        let unapplied = __SPSize3DFloatUnapplyAffineTransform(self, transform)
        
        if __SPSize3DFloatIsValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Size3DFloat {
        
        let unapplied = __SPSize3DFloatUnapplyProjectiveTransform(self, transform)
        
        if __SPSize3DFloatIsValid(unapplied) {
            return unapplied
        } else {
            return self
        }
    }
  public func applying(_ pose: Pose3DFloat) -> Size3DFloat {
return __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPPose3DFloatApplyToDirection(pose, $0) }.size
  }
  public func unapplying(_ pose: Pose3DFloat) -> Size3DFloat {
return __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPPose3DFloatUnapplyToDirection(pose, $0) }.size
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Size3DFloat {
return __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPScaledPose3DFloatApplyToDirection(scaledPose, $0) }.size
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Size3DFloat {
return __SPRect3DFloatBounds(__SPRect3DFloatMakeAtOriginWithVector(.zero, vector)) { __SPScaledPose3DFloatUnapplyToDirection(scaledPose, $0) }.size
  }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Size3DFloat {
        
        return __SPSize3DFloatScaleBy(self, x, y, z)
    }
  public func sheared(_ shear: AxisWithFactors) -> Size3DFloat {
        
        return _shear(shearFunc: __SPSize3DFloatShear, shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (Size3DFloat, Axis3D, Swift.Float, Swift.Float) -> Size3DFloat, shear: AxisWithFactors) -> Size3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Float(a), Float(b))
}
  }
  public var size: Size3DFloat {
    get {
return self
    }
  }
  public func contains(anyOf points: [Point3DFloat]) -> Swift.Bool {
        return __SPSize3DFloatContainsAnyPoint(self,
                                               points,
                                               Int32(points.count))
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public func intersection(_ other: Size3DFloat) -> Size3DFloat? {
        let intersection = __SPSize3DFloatIntersection(self, other)
        
        if intersection != Size3DFloat.zero {
            return intersection
        } else {
            return nil
        }
    }
  #endif
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.Equatable {
  public static func == (lhs: Size3DFloat, rhs: Size3DFloat) -> Swift.Bool {
        return lhs.width == rhs.width && lhs.height == rhs.height && lhs.depth == rhs.depth
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.Hashable {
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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(width, forKey: "width")
try container.encode(height, forKey: "height")
try container.encode(depth, forKey: "depth")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.width = try container.decode(Float.self, forKey: "width")
self.height = try container.decode(Float.self, forKey: "height")
self.depth = try container.decode(Float.self, forKey: "depth")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Size3DFloat(width: \(width), height: \(height), depth: \(depth))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "width", value: width as Any), (label: "height", value: height as Any), (label: "depth", value: depth as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public protocol Primitive3D : Swift.Decodable, Swift.Encodable, Swift.Equatable {
  static var zero: Self { get }
  static var infinity: Self { get }
  var isZero: Swift.Bool { get }
  var isFinite: Swift.Bool { get }
  var isNaN: Swift.Bool { get }
  func applying(_ transform: AffineTransform3D) -> Self
  func applying(_ transform: ProjectiveTransform3D) -> Self
  func applying(_ pose: Pose3D) -> Self
  mutating func apply(_ transform: AffineTransform3D)
  mutating func apply(_ transform: ProjectiveTransform3D)
  mutating func apply(_ pose: Pose3D)
  func unapplying(_ transform: AffineTransform3D) -> Self
  mutating func unapply(_ transform: AffineTransform3D)
  func unapplying(_ transform: ProjectiveTransform3D) -> Self
  func unapplying(_ pose: Pose3D) -> Self
  mutating func unapply(_ transform: ProjectiveTransform3D)
  mutating func unapply(_ pose: Pose3D)
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Primitive3D {
  public mutating func apply(_ transform: AffineTransform3D) {
self = applying(transform)
  }
  public mutating func apply(_ transform: ProjectiveTransform3D) {
self = applying(transform)
  }
  public mutating func apply(_ pose: Pose3D) {
self = applying(pose)
  }
  public mutating func unapply(_ transform: AffineTransform3D) {
self = unapplying(transform)
  }
  public mutating func unapply(_ transform: ProjectiveTransform3D) {
self = unapplying(transform)
  }
  public mutating func unapply(_ pose: Pose3D) {
self = unapplying(pose)
  }
}
