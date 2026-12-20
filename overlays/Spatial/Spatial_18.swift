import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
  public init(position: Point3D = Point3D(x: 0, y: 0, z: 0), target: Point3D, up: Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
self = __SPRotation3DMakeWithQuaternion(__SPRotation3DLook(target.vector - position.vector, up.vector))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public init(forward: Vector3D) {
self = __SPRotation3DMakeWithQuaternion(__SPRotation3DLook(forward.vector, simd_double3(0, 1, 0)))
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
return __SPRotation3DMakeWithQuaternion(simd_mul(rotation.quaternion, quaternion))
  }
  public func rotated(by quaternion: simd.simd_quatd) -> Rotation3D {
return __SPRotation3DMakeWithQuaternion(simd_mul(quaternion, self.quaternion))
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
return __SPRotation3DMakeWithQuaternion(simd_slerp(from.quaternion, target, t))
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D.SlerpPath : @unchecked Swift.Sendable {
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public static func spline(leftEndpoint r0: Rotation3D, from r1: Rotation3D, to r2: Rotation3D, rightEndpoint r3: Rotation3D, t: Swift.Double) -> Rotation3D {
return __SPRotation3DMakeWithQuaternion(__SPRotation3DSpline(r0.quaternion, r1.quaternion, r2.quaternion, r3.quaternion, t))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D : Swift.Equatable {
  public static func == (lhs: Rotation3D, rhs: Rotation3D) -> Swift.Bool {
        __SPRotation3DEqualToRotation(lhs, rhs)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public func isApproximatelyEqual(to other: Rotation3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPRotation3DAlmostEqualToRotation(self, other, tolerance)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(quaternion.vector)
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
extension Rotation3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(quaternion.vector, forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.quaternion = simd_quatd(vector: try container.decode(simd_double4.self, forKey: "vector"))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(quaternion: simd_quatd(real: \(quaternion.vector.w), imag: SIMD3<Double>(\(quaternion.vector.x), \(quaternion.vector.y), \(quaternion.vector.z))))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "quaternion", value: quaternion as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension EulerAngles {
  public typealias Order = __SPEulerAngleOrder
  public init(angles: simd.simd_float3, order: EulerAngles.Order) {
self.init()
self.angles = simd_double(angles)
self.order = order
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension EulerAngles {
  public init(x: Angle2D, y: Angle2D, z: Angle2D, order: EulerAngles.Order) {
self.init(angles: simd_double3(x.radians, y.radians, z.radians), order: order)
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rotation3D {
  public func swingTwist(twistAxis: RotationAxis3D) -> (swing: Rotation3D, twist: Rotation3D) {
let axis = simd_normalize(twistAxis.vector)
let v = quaternion.imag
let projected = axis * simd_dot(v, axis)
var twist = simd_quatd(vector: simd_double4(projected, quaternion.real))
if simd_length_squared(twist.vector) == 0 { twist = simd_quatd(vector: simd_double4(0, 0, 0, 1)) } else { twist = simd_normalize(twist) }
let swing = simd_mul(quaternion, simd_inverse(twist))
return (__SPRotation3DMakeWithQuaternion(swing), __SPRotation3DMakeWithQuaternion(twist))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension __SPEulerAngleOrder {
  @available(*, deprecated, renamed: "EulerAngles.Order.xyz")
  public static var pitchYawRoll: __SPEulerAngleOrder { __SPEulerAngleOrder(rawValue: 1) }
  @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
  public static var xyz: __SPEulerAngleOrder { __SPEulerAngleOrder(rawValue: 1) }
  @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
  public static var zxy: __SPEulerAngleOrder { __SPEulerAngleOrder(rawValue: 2) }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension __SPEulerAngleOrder : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
switch self.rawValue {
case 0: return "xyz"
case 1: return "zxy"
default: return "unknown(\(self.rawValue))"
}
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public var translation: Vector3DFloat {
    get {
            return __SPAffineTransform3DFloatGetTranslation(self)
        }
    set {
            __SPAffineTransform3DFloatSetTranslation(&self, newValue)
        }
  }
  public func isApproximatelyEqual(to other: AffineTransform3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPAffineTransform3DFloatAlmostEqualToTransform(self, other, tolerance)
    }
  public init() {
         self.init(scale: Size3DFloat(width: 1, height: 1, depth: 1))
     }
  public init(scale: Size3DFloat = Size3DFloat(width: 1.0, height: 1, depth: 1), rotation: Rotation3DFloat = .identity, translation: Vector3DFloat = .zero) {
        
        
        self = __SPAffineTransform3DFloatMake(scale,
                                         rotation,
                                         translation)
    }
  public init(shear: AxisWithFactorsFloat) {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                self = __SPAffineTransform3DFloatMakeShear(.x, yShearFactor, zShearFactor)
            case .yAxis(let xShearFactor, let zShearFactor):
                self = __SPAffineTransform3DFloatMakeShear(.y, xShearFactor, zShearFactor)
            case .zAxis(let xShearFactor, let yShearFactor):
                self = __SPAffineTransform3DFloatMakeShear(.z, xShearFactor, yShearFactor)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public init(pose: Pose3DFloat) {
        
        self = __SPAffineTransform3DFloatMakeWithPose(pose)
    }
  public init(scaledPose: ScaledPose3DFloat) {
        
        self = __SPAffineTransform3DFloatMakeWithScaledPose(scaledPose)
    }
  public func sheared(_ shear: AxisWithFactorsFloat) -> AffineTransform3DFloat {
        return _shear(shearFunc: __SPAffineTransform3DFloatShear, shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (AffineTransform3DFloat, Axis3D, Swift.Float, Swift.Float) -> AffineTransform3DFloat, shear: AxisWithFactors) -> AffineTransform3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Float(a), Float(b))
}
  }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> AffineTransform3DFloat {
        return __SPAffineTransform3DFloatScaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(overDimensions.rawValue))
        
        return __SPAffineTransform3DFloatIsUniformOverDimensions(self,
                                                            axes)
    }
  public func flipped(along axis: Axis3D) -> AffineTransform3DFloat {
        return __SPAffineTransform3DFloatFlip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  #if compiler(>=5.3) && $NonescapableTypes
  public var rotation: Rotation3DFloat? {
    get {
        
        let r = __SPAffineTransform3DFloatGetRotation(self)
        
        if __SPRotation3DFloatIsValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public var inverse: AffineTransform3DFloat? {
    get {
        
        let t = __SPAffineTransform3DFloatInverted(self)
        
        if __SPAffineTransform3DFloatIsValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public func changeBasis(from: AffineTransform3DFloat = .identity, to: AffineTransform3DFloat) -> AffineTransform3DFloat? {
let toInverse = __SPAffineTransform3DFloatInverted(to), fromInverse = __SPAffineTransform3DFloatInverted(from)
guard __SPAffineTransform3DFloatIsValid(toInverse), __SPAffineTransform3DFloatIsValid(fromInverse) else { return nil }
let c1 = __SPAffineTransform3DFloatConcatenation(toInverse, from), c2 = __SPAffineTransform3DFloatConcatenation(fromInverse, to)
return __SPAffineTransform3DFloatConcatenation(__SPAffineTransform3DFloatConcatenation(c1, self), c2)
  }
  #endif
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.Equatable {
  public static func == (lhs: AffineTransform3DFloat, rhs: AffineTransform3DFloat) -> Swift.Bool {
        return lhs.matrix == rhs.matrix
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(matrix.columns.0)
hasher.combine(matrix.columns.1)
hasher.combine(matrix.columns.2)
hasher.combine(matrix.columns.3)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
