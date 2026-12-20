import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  public func isApproximatelyEqual(to other: AffineTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPAffineTransform3DAlmostEqualToTransform(self, other, tolerance)
    }
  public init() {
         self.init(scale: Size3D(width: 1, height: 1, depth: 1))
     }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Size3D) {
        
        
        self = __SPAffineTransform3DMake(scale,
                                         rotation,
                                         Vector3D(translation))
    }
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Vector3D = .zero) {
        
        
        self = __SPAffineTransform3DMake(scale,
                                         rotation,
                                         translation)
    }
  public init(shear: AxisWithFactors) {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                self = __SPAffineTransform3DMakeShear(.x, yShearFactor, zShearFactor)
            case .yAxis(let xShearFactor, let zShearFactor):
                self = __SPAffineTransform3DMakeShear(.y, xShearFactor, zShearFactor)
            case .zAxis(let xShearFactor, let yShearFactor):
                self = __SPAffineTransform3DMakeShear(.z, xShearFactor, yShearFactor)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public init(pose: Pose3D) {
        
        self = __SPAffineTransform3DMakeWithPose(pose)
    }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  public init(scaledPose: ScaledPose3D) {
        
        self = __SPAffineTransform3DMakeWithScaledPose(scaledPose)
    }
  public func sheared(_ shear: AxisWithFactors) -> AffineTransform3D {
        return _shear(shearFunc: __SPAffineTransform3DShear, shear: shear)
    }
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> AffineTransform3D {
        return __SPAffineTransform3DScaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(overDimensions.rawValue))
        
        return __SPAffineTransform3DIsUniformOverDimensions(self,
                                                            axes)
    }
  public func flipped(along axis: Axis3D) -> AffineTransform3D {
        return __SPAffineTransform3DFlip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  #if compiler(>=5.3) && $NonescapableTypes
  public var rotation: Rotation3D? {
    get {
        
        let r = __SPAffineTransform3DGetRotation(self)
        
        if __SPRotation3DIsValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public var inverse: AffineTransform3D? {
    get {
        
        let t = __SPAffineTransform3DInverted(self)
        
        if __SPAffineTransform3DIsValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
  #endif
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Equatable {
  public static func == (lhs: AffineTransform3D, rhs: AffineTransform3D) -> Swift.Bool {
        return lhs.matrix == rhs.matrix
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Hashable {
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
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(matrix.columns.0, forKey: "column0")
try container.encode(matrix.columns.1, forKey: "column1")
try container.encode(matrix.columns.2, forKey: "column2")
try container.encode(matrix.columns.3, forKey: "column3")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
let c0 = try container.decode(simd_double3.self, forKey: "column0")
let c1 = try container.decode(simd_double3.self, forKey: "column1")
let c2 = try container.decode(simd_double3.self, forKey: "column2")
let c3 = try container.decode(simd_double3.self, forKey: "column3")
self.matrix = simd_double4x3(c0, c1, c2, c3)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AffineTransform3D {
  #if compiler(>=5.3) && $NonescapableTypes
  public func changeBasis(from: AffineTransform3D = .identity, to: AffineTransform3D) -> AffineTransform3D? {
let toInverse = __SPAffineTransform3DInverted(to), fromInverse = __SPAffineTransform3DInverted(from)
guard __SPAffineTransform3DIsValid(toInverse), __SPAffineTransform3DIsValid(fromInverse) else { return nil }
let c1 = __SPAffineTransform3DConcatenation(toInverse, from), c2 = __SPAffineTransform3DConcatenation(fromInverse, to)
return __SPAffineTransform3DConcatenation(__SPAffineTransform3DConcatenation(c1, self), c2)
  }
  #endif
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(matrix: simd_double4x3([[\(matrix.columns.0.x), \(matrix.columns.0.y), \(matrix.columns.0.z)], [\(matrix.columns.1.x), \(matrix.columns.1.y), \(matrix.columns.1.z)], [\(matrix.columns.2.x), \(matrix.columns.2.y), \(matrix.columns.2.z)], [\(matrix.columns.3.x), \(matrix.columns.3.y), \(matrix.columns.3.z)]]))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AffineTransform3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "matrix", value: matrix as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension AffineTransform3D {
  @_alwaysEmitIntoClient public var columns: (Vector3D, Vector3D, Vector3D, Vector3D) {
    get {
        return (
            Vector3D(matrix.columns.0),
            Vector3D(matrix.columns.1),
            Vector3D(matrix.columns.2),
            Vector3D(matrix.columns.3)
        )
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat {
  public init(origin: Point3DFloat = .zero, direction: Vector3DFloat) {
self.init()
self.origin = origin
let d = direction.vector, n = simd_length(d)
self.direction = __SPVector3DFloatMakeWithVector(n > 0 ? d / n : d)
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
self.init(origin: __SPPoint3DFloatMakeWithVector(origin), direction: __SPVector3DFloatMakeWithVector(direction))
  }
  public func intersects(_ rect: Rect3DFloat) -> Swift.Bool {
let lo = rect.origin.vector, hi = rect.origin.vector + rect.size.vector
var tmin = -Float.infinity, tmax = Float.infinity
for i in 0..<3 {
if direction.vector[i] == 0 {
if origin.vector[i] < lo[i] || origin.vector[i] > hi[i] { return false }
} else {
let t1 = (lo[i] - origin.vector[i]) / direction.vector[i], t2 = (hi[i] - origin.vector[i]) / direction.vector[i]
tmin = max(tmin, min(t1, t2)); tmax = min(tmax, max(t1, t2))
}
}
return tmax >= max(tmin, 0)
  }
  public func applying(_ pose: Pose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(__SPPose3DFloatApplyToPoint(pose, origin.vector)), direction: __SPVector3DFloatMakeWithVector(__SPPose3DFloatApplyToDirection(pose, direction.vector)))
  }
  public mutating func apply(_ pose: Pose3DFloat) {
self = applying(pose)
  }
  public func unapplying(_ scaledPose: ScaledPose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(__SPScaledPose3DFloatUnapplyToPoint(scaledPose, origin.vector)), direction: __SPVector3DFloatMakeWithVector(__SPScaledPose3DFloatUnapplyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ scaledPose: ScaledPose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(__SPScaledPose3DFloatApplyToPoint(scaledPose, origin.vector)), direction: __SPVector3DFloatMakeWithVector(__SPScaledPose3DFloatApplyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ transform: AffineTransform3DFloat) -> Ray3DFloat {
let p0 = { __SPAffineTransform3DFloatApplyToPoint(transform, $0) }(origin.vector)
let p1 = { __SPAffineTransform3DFloatApplyToPoint(transform, $0) }(origin.vector + direction.vector)
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(p0), direction: __SPVector3DFloatMakeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: AffineTransform3DFloat) -> Ray3DFloat {
let inv = __SPAffineTransform3DFloatInverted(transform)
return applying(inv)
  }
  public func applying(_ transform: ProjectiveTransform3DFloat) -> Ray3DFloat {
let p0 = { __SPProjectiveTransform3DFloatApplyToPoint(transform, $0, 1) }(origin.vector)
let p1 = { __SPProjectiveTransform3DFloatApplyToPoint(transform, $0, 1) }(origin.vector + direction.vector)
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(p0), direction: __SPVector3DFloatMakeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: ProjectiveTransform3DFloat) -> Ray3DFloat {
let inv = __SPProjectiveTransform3DFloatInverted(transform)
return applying(inv)
  }
  public func unapplying(_ pose: Pose3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(__SPPose3DFloatUnapplyToPoint(pose, origin.vector)), direction: __SPVector3DFloatMakeWithVector(__SPPose3DFloatUnapplyToDirection(pose, direction.vector)))
  }
  public func rotated(by rotation: Rotation3DFloat, around pivot: Point3DFloat) -> Ray3DFloat {
return rotated(by: rotation.quaternion, around: pivot)
  }
  public func rotated(by quaternion: simd.simd_quatf, around pivot: Point3DFloat) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(simd_act(quaternion, origin.vector - pivot.vector) + pivot.vector), direction: __SPVector3DFloatMakeWithVector(simd_act(quaternion, direction.vector)))
  }
  public var isNaN: Swift.Bool {
    get {
return origin.isNaN || direction.isNaN
    }
  }
  public var isFinite: Swift.Bool {
    get {
return origin.isFinite && direction.isFinite
    }
  }
  public var isZero: Swift.Bool {
    get {
return origin.isZero && direction.isZero
    }
  }
  public func rotated(by rotation: Rotation3DFloat) -> Ray3DFloat {
return rotated(by: rotation.quaternion)
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Ray3DFloat {
return Ray3DFloat(origin: __SPPoint3DFloatMakeWithVector(simd_act(quaternion, origin.vector)), direction: __SPVector3DFloatMakeWithVector(simd_act(quaternion, direction.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.Equatable {
  public static func == (lhs: Ray3DFloat, rhs: Ray3DFloat) -> Swift.Bool {
        return lhs.origin == rhs.origin && lhs.direction == rhs.direction
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(origin)
hasher.combine(direction)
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
extension Ray3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
let o = try container.decode(Point3DFloat.self, forKey: "origin")
let d = try container.decode(Vector3DFloat.self, forKey: "direction")
self.init(origin: o, direction: d)
  }
}
