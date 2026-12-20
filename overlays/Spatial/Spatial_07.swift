import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public func unapplying(_ transform: AffineTransform3DFloat) -> Rect3DFloat {
        
        let unapplied = __SPRect3DFloatUnapplyAffineTransform(self, transform)
        
        if unapplied.isNull {
            return self
        } else {
            return unapplied
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Rect3DFloat {
        
        let unapplied = __SPRect3DFloatUnapplyProjectiveTransform(self, transform)
        
        if unapplied.isNull {
            return self
        } else {
            return unapplied
        }
    }
  public func applying(_ pose: Pose3DFloat) -> Rect3DFloat {
return __SPRect3DFloatBounds(self) { __SPPose3DFloatApplyToPoint(pose, $0) }
  }
  public func unapplying(_ pose: Pose3DFloat) -> Rect3DFloat {
return __SPRect3DFloatBounds(self) { __SPPose3DFloatUnapplyToPoint(pose, $0) }
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Rect3DFloat {
return __SPRect3DFloatBounds(self) { __SPScaledPose3DFloatApplyToPoint(scaledPose, $0) }
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Rect3DFloat {
return __SPRect3DFloatBounds(self) { __SPScaledPose3DFloatUnapplyToPoint(scaledPose, $0) }
  }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Rect3DFloat {
        
        return __SPRect3DFloatScaleBy(self, x, y, z)
    }
  public func sheared(_ shear: AxisWithFactors) -> Rect3DFloat {
        
        return _shear(shearFunc: __SPRect3DFloatShear,
                      shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (Rect3DFloat, Axis3D, Swift.Float, Swift.Float) -> Rect3DFloat, shear: AxisWithFactors) -> Rect3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Float(a), Float(b))
}
  }
  public func contains(anyOf points: [Point3DFloat]) -> Swift.Bool {
        return __SPRect3DFloatContainsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  public mutating func formInset(by dXYZ: Size3DFloat) {
        
        self = self.inset(by: dXYZ)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public func intersection(_ other: Rect3DFloat) -> Rect3DFloat? {
        let intersection = __SPRect3DFloatIntersection(self, other)
        
        if intersection.origin.isFinite {
            return intersection
        } else {
            return nil
        }
    }
  #endif
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Swift.Equatable {
  public static func == (lhs: Rect3DFloat, rhs: Rect3DFloat) -> Swift.Bool {
        return lhs.origin == rhs.origin && lhs.size == rhs.size
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(origin)
hasher.combine(size)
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
extension Rect3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(size, forKey: "size")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.origin = try container.decode(Point3DFloat.self, forKey: "origin")
self.size = try container.decode(Size3DFloat.self, forKey: "size")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public init(origin: simd.simd_float3 = .zero, size: simd.simd_float3) {
self = __SPRect3DFloatMakeAtOriginWithVector(origin, size)
  }
  public init(origin: Vector3DFloat = .zero, size: Vector3DFloat) {
self = __SPRect3DFloatMakeAtOriginWithVector(origin.vector, size.vector)
  }
  public init(center: simd.simd_float3 = .zero, size: simd.simd_float3) {
self = __SPRect3DFloatMakeAtCenterWithVector(center, size)
  }
  public init(center: Vector3DFloat = .zero, size: Vector3DFloat) {
self = __SPRect3DFloatMakeAtCenterWithVector(center.vector, size.vector)
  }
  public init(points: [Point3DFloat]) {
guard let first = points.first else { self = __SPRect3DFloatMakeAtOriginWithVector(.zero, .zero); return }
var lo = first.vector, hi = first.vector
for p in points { lo = simd_min(lo, p.vector); hi = simd_max(hi, p.vector) }
self = __SPRect3DFloatMakeAtOriginWithVector(lo, hi - lo)
  }
  public var cornerPoints: [Point3DFloat] {
    get {
let o = origin.vector, s = size.vector
return (0..<8).map { i in __SPPoint3DFloatMakeWithVector(o + simd_float3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)) }
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Rect3DFloat(origin: \(origin), size: \(size))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "origin", value: origin as Any), (label: "size", value: size as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat : @unchecked Swift.Sendable {
  public static var x: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(1, 0, 0) }
  public static var y: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(0, 1, 0) }
  public static var z: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(0, 0, 1) }
  public static var xy: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(1, 1, 0) }
  public static var yz: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(0, 1, 1) }
  public static var xz: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(1, 0, 1) }
  public static var xyz: RotationAxis3DFloat { __SPRotationAxis3DFloatMake(1, 1, 1) }
  public init(x: Swift.Float = 0, y: Swift.Float = 0, z: Swift.Float = 0) {
        self = __SPRotationAxis3DFloatMake(x, y, z)
    }
  public var x: Swift.Float {
    get {
            return self.__x
        }
    set {
            self.__x = newValue
        }
  }
  public var y: Swift.Float {
    get {
            return self.__y
        }
    set {
            self.__y = newValue
        }
  }
  public var z: Swift.Float {
    get {
            return self.__z
        }
    set {
            self.__z = newValue
        }
  }
  public init(_ xyz: simd.simd_float3) {
        self = __SPRotationAxis3DFloatMakeWithVector(xyz)
    }
  public init(_ xyz: Vector3DFloat) {
        self = __SPRotationAxis3DFloatMakeWithVector(xyz)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat : Swift.Equatable {
  public static func == (lhs: RotationAxis3DFloat, rhs: RotationAxis3DFloat) -> Swift.Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat : Swift.Hashable {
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
extension RotationAxis3DFloat : Swift.Codable {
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
extension RotationAxis3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "RotationAxis3DFloat(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat {
  public init<T>(radians: T) where T : Swift.BinaryFloatingPoint {
        self.init(radians: Float(radians))
    }
  public init<T>(degrees: T) where T : Swift.BinaryFloatingPoint {
        self.init(degrees: Float(degrees))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat {
  public init(_ xyz: simd.simd_double3) {
        self.init(simd_float3(Float(xyz.x),
                              Float(xyz.y),
                              Float(xyz.z)))
    }
  public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
        self.init(x: Float(x),
                  y: Float(y),
                  z: Float(z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  public init(_ rotationAxis: RotationAxis3DFloat) {
        self.init(x: Double(rotationAxis.x),
                  y: Double(rotationAxis.y),
                  z: Double(rotationAxis.z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
  public init(_ quaternion: simd.simd_quatd) {
        
        let q = simd_quatf(vector: simd_float(quaternion.vector))
        
        self.init(q)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_quatd {
  public init(_ rotation: Rotation3DFloat) {
        
        self.init(vector: simd_double(rotation.quaternion.vector))
        
    }
}
