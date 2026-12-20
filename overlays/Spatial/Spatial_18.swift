import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D.SlerpPath : @unchecked Swift.Sendable {
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public static func spline(leftEndpoint r0: Rotation3D, from r1: Rotation3D, to r2: Rotation3D, rightEndpoint r3: Rotation3D, t: Swift.Double) -> Rotation3D {
return spRotation3D_makeWithQuaternion(spRotation3D_spline(r0.quaternion, r1.quaternion, r2.quaternion, r3.quaternion, t))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D : Swift.Equatable {
  public static func == (lhs: Rotation3D, rhs: Rotation3D) -> Swift.Bool {
        spRotation3D_equalToRotation(lhs, rhs)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rotation3D {
  public func isApproximatelyEqual(to other: Rotation3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spRotation3D_almostEqualToRotation(self, other, tolerance)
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
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(quaternion.vector, forKey: "vector")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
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
return (spRotation3D_makeWithQuaternion(swing), spRotation3D_makeWithQuaternion(twist))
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
let names = self.rawValue == 2 ? ["Roll", "Pitch", "Yaw"] : ["Pitch", "Yaw", "Roll"]
let axes = self.rawValue == 2 ? ["z", "x", "y"] : ["x", "y", "z"]
var text = names.joined(separator: " ")
for i in 0..<3 { text += "\n\(i + 1). \(names[i]) (the \(axes[i]) component) is the rotation about the node's \(axes[i])-axis." }
return text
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
            return spAffineTransform3DFloat_getTranslation(self)
        }
    set {
            spAffineTransform3DFloat_setTranslation(&self, newValue)
        }
  }
  public func isApproximatelyEqual(to other: AffineTransform3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spAffineTransform3DFloat_almostEqualToTransform(self, other, tolerance)
    }
  public init() {
         self.init(scale: Size3DFloat(width: 1.0, height: 1.0, depth: 1.0))
     }
  public init(scale: Size3DFloat = Size3DFloat(width: 1.0, height: 1, depth: 1), rotation: Rotation3DFloat = .identity, translation: Vector3DFloat = .zero) {
        
        
        self = spAffineTransform3DFloat_make(scale,
                                         rotation,
                                         translation)
    }
  public init(shear: AxisWithFactorsFloat) {
        switch shear {
            case .xAxis(let yAmount, let zAmount):
                self = spAffineTransform3DFloat_makeShear(.x, yAmount, zAmount)
            case .yAxis(let xAmount, let zAmount):
                self = spAffineTransform3DFloat_makeShear(.y, xAmount, zAmount)
            case .zAxis(let xAmount, let yAmount):
                self = spAffineTransform3DFloat_makeShear(.z, xAmount, yAmount)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public init(pose: Pose3DFloat) {
        
        self = spAffineTransform3DFloat_makeWithPose(pose)
    }
  public init(scaledPose: ScaledPose3DFloat) {
        
        self = spAffineTransform3DFloat_makeWithScaledPose(scaledPose)
    }
  public func sheared(_ shear: AxisWithFactorsFloat) -> AffineTransform3DFloat {
        return _shear(shearFunc: spAffineTransform3DFloat_shear, shear: shear)
    }
  @usableFromInline
  internal func _shear(shearFunc: (AffineTransform3DFloat, Axis3D, Swift.Float, Swift.Float) -> AffineTransform3DFloat, shear: AxisWithFactors) -> AffineTransform3DFloat {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, spAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, spAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, spAxisZ, Float(a), Float(b))
}
  }
  public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> AffineTransform3DFloat {
        return spAffineTransform3DFloat_scaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(truncatingIfNeeded: overDimensions.rawValue))
        
        return spAffineTransform3DFloat_isUniformOverDimensions(self,
                                                            axes)
    }
  public func flipped(along axis: Axis3D) -> AffineTransform3DFloat {
        return spAffineTransform3DFloat_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public var rotation: Rotation3DFloat? {
    get {
        
        let r = spAffineTransform3DFloat_getRotation(self)
        
        if spRotation3DFloat_isValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  public var inverse: AffineTransform3DFloat? {
    get {
        
        let t = spAffineTransform3DFloat_inverted(self)
        
        if spAffineTransform3DFloat_isValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
  public func changeBasis(from: AffineTransform3DFloat = .identity, to: AffineTransform3DFloat) -> AffineTransform3DFloat? {
let toInverse = spAffineTransform3DFloat_inverted(to), fromInverse = spAffineTransform3DFloat_inverted(from)
guard spAffineTransform3DFloat_isValid(toInverse), spAffineTransform3DFloat_isValid(fromInverse) else { return nil }
let c1 = spAffineTransform3DFloat_concatenation(toInverse, from), c2 = spAffineTransform3DFloat_concatenation(fromInverse, to)
return spAffineTransform3DFloat_concatenation(spAffineTransform3DFloat_concatenation(c1, self), c2)
  }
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
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(matrix.columns.0, forKey: "col0")
try container.encode(matrix.columns.1, forKey: "col1")
try container.encode(matrix.columns.2, forKey: "col2")
try container.encode(matrix.columns.3, forKey: "col3")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
let c0 = try container.decode(simd_float3.self, forKey: "col0")
let c1 = try container.decode(simd_float3.self, forKey: "col1")
let c2 = try container.decode(simd_float3.self, forKey: "col2")
let c3 = try container.decode(simd_float3.self, forKey: "col3")
self.matrix = simd_float4x3(c0, c1, c2, c3)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(matrix: simd_float4x3([[\(matrix.columns.0.x), \(matrix.columns.0.y), \(matrix.columns.0.z)], [\(matrix.columns.1.x), \(matrix.columns.1.y), \(matrix.columns.1.z)], [\(matrix.columns.2.x), \(matrix.columns.2.y), \(matrix.columns.2.z)], [\(matrix.columns.3.x), \(matrix.columns.3.y), \(matrix.columns.3.z)]]))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "matrix", value: matrix as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public var columns: (Vector3DFloat, Vector3DFloat, Vector3DFloat, Vector3DFloat) {
    get {
return (spVector3DFloat_makeWithVector(matrix.columns.0), spVector3DFloat_makeWithVector(matrix.columns.1), spVector3DFloat_makeWithVector(matrix.columns.2), spVector3DFloat_makeWithVector(matrix.columns.3))
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public struct WorldReferenceCoordinateSpace : CoordinateSpace3D {
  public var ancestorSpace: Swift.Never? {
    get {
return nil
    }
  }
  public func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
return spProjectiveTransform3D_makeWithMatrix(simd_double4x4(diagonal: simd_double4(1, 1, 1, 1)))
  }
  @available(iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, macOS 26.0, *)
  public typealias AncestorCoordinateSpace = Swift.Never
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension WorldReferenceCoordinateSpace : CoordinateSpace3DFloat {
  public func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat {
return spProjectiveTransform3DFloat_makeWithMatrix(simd_float4x4(diagonal: simd_float4(1, 1, 1, 1)))
  }
}
