import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Shearable3DProtocol<Scalar> : SpatialTypeProtocol {
  func sheared(_ shear: Self.AxisEnumeration) -> Self
  mutating func shear(_ shear: Self.AxisEnumeration)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Shearable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func shear(_ shear: Self.AxisEnumeration) {
self = sheared(shear)
  }
  @usableFromInline
  internal func _shear(shearFunc: (Self, Axis3D, Swift.Float, Swift.Float) -> Self, shear: AxisWithFactorsFloat) -> Self {
switch shear {
case .xAxis(let a, let b): return shearFunc(self, spAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, spAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, spAxisZ, Float(a), Float(b))
}
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Shearable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Shearable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : Shearable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : Shearable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Transform3DProtocol : SpatialTypeProtocol {
  init(shear: Self.AxisEnumeration)
  init(scale: Self.Size)
  init(rotation: Self.Rotation)
  init(translation: Self.Vector)
  init(scale: Self.Size, rotation: Self.Rotation, translation: Self.Vector)
  var isIdentity: Swift.Bool { get }
  static var identity: Self { get }
  var isTranslation: Swift.Bool { get }
  var isUniform: Swift.Bool { get }
  func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool
  var isRectilinear: Swift.Bool { get }
  func concatenating(_ transform: Self) -> Self
  var inverse: Self? { get }
  func isApproximatelyEqual(to other: Self, tolerance: Self.Scalar) -> Swift.Bool
  var translation: Self.Vector { get set }
  var rotation: Self.Rotation? { get }
  mutating func flip(along axis: Axis3D)
  func flipped(along axis: Axis3D) -> Self
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Transform3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Transform3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : Transform3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : Transform3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol VolumetricProtocol<Scalar> : SpatialTypeProtocol {
  var size: Self.Size { get }
  func contains(_ other: Self) -> Swift.Bool
  func contains(point: Self.Point) -> Swift.Bool
  func union(_ other: Self) -> Self
  func intersection(_ other: Self) -> Self?
  mutating func formIntersection(_ other: Self)
  mutating func formUnion(_ other: Self)
  func contains(anyOf points: [Self.Point]) -> Swift.Bool
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension VolumetricProtocol where Self.Scalar == Swift.Float {
  public mutating func formIntersection(_ other: Self) {
if let i = intersection(other) { self = i }
  }
  public mutating func formUnion(_ other: Self) {
self = union(other)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : VolumetricProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : VolumetricProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D : VolumetricProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : VolumetricProtocol {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
  public var translation: Vector3D {
    get {
            return spProjectiveTransform3D_getTranslation(self)
        }
    set {
            spProjectiveTransform3D_setTranslation(&self, newValue)
        }
  }
  public init() {
         self.init(scale: Size3D(width: 1.0, height: 1.0, depth: 1.0))
     }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Size3D) {
        
        self = spProjectiveTransform3D_make(scale,
                                             rotation,
                                             Vector3D(translation))
    }
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Vector3D = .zero) {
        
        
        self = spProjectiveTransform3D_make(scale,
                                             rotation,
                                             translation)
    }
  public init(pose: Pose3D) {
        
        self = spProjectiveTransform3D_makeWithPose(pose)
    }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  public init(scaledPose: ScaledPose3D) {
        
        self = spProjectiveTransform3D_makeWithScaledPose(scaledPose)
    }
  public func isApproximatelyEqual(to other: ProjectiveTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spProjectiveTransform3D_almostEqualToTransform(self, other, tolerance)
    }
  public func flipped(along axis: Axis3D) -> ProjectiveTransform3D {
return spProjectiveTransform3D_flip(self, axis)
  }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func scaledBy(x: Swift.Double, y: Swift.Double, z: Swift.Double) -> ProjectiveTransform3D {
        return spProjectiveTransform3D_scaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(truncatingIfNeeded: overDimensions.rawValue))
        
        return spProjectiveTransform3D_isUniformOverDimensions(self,
                                                                axes)
    }
  public init(shear: AxisWithFactors) {
        switch shear {
            case .xAxis(let yAmount, let zAmount):
                self = spProjectiveTransform3D_makeShear(.x, yAmount, zAmount)
            case .yAxis(let xAmount, let zAmount):
                self = spProjectiveTransform3D_makeShear(.y, xAmount, zAmount)
            case .zAxis(let xAmount, let yAmount):
                self = spProjectiveTransform3D_makeShear(.z, xAmount, yAmount)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public func sheared(_ shear: AxisWithFactors) -> ProjectiveTransform3D {
        switch shear {
            case .xAxis(let yAmount, let zAmount):
                return spProjectiveTransform3D_shear(self, .x, yAmount, zAmount)
            case .yAxis(let xAmount, let zAmount):
                return spProjectiveTransform3D_shear(self, .y, xAmount, zAmount)
            case .zAxis(let xAmount, let yAmount):
                return spProjectiveTransform3D_shear(self, .z, xAmount, yAmount)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public var rotation: Rotation3D? {
    get {
        
        let r = spProjectiveTransform3D_getRotation(self)
        
        if spRotation3D_isValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  @available(*, deprecated, renamed: "scaleComponent")
  public var scale: Size3D? {
    get {
        
        let s = spProjectiveTransform3D_getScale(self)
        
        if spSize3D_isValid(s) {
            return s
        } else {
            return nil
        }
    }
  }
  public var inverse: ProjectiveTransform3D? {
    get {
        
        let t = spProjectiveTransform3D_inverted(self)
        
        if spProjectiveTransform3D_isValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Swift.Equatable {
  public static func == (lhs: ProjectiveTransform3D, rhs: ProjectiveTransform3D) -> Swift.Bool {
        return lhs.matrix == rhs.matrix
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Swift.Hashable {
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
extension ProjectiveTransform3D : Swift.Codable {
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
let c0 = try container.decode(simd_double4.self, forKey: "col0")
let c1 = try container.decode(simd_double4.self, forKey: "col1")
let c2 = try container.decode(simd_double4.self, forKey: "col2")
let c3 = try container.decode(simd_double4.self, forKey: "col3")
self.matrix = simd_double4x4(c0, c1, c2, c3)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(matrix: simd_double4x4([[\(matrix.columns.0.x), \(matrix.columns.0.y), \(matrix.columns.0.z), \(matrix.columns.0.w)], [\(matrix.columns.1.x), \(matrix.columns.1.y), \(matrix.columns.1.z), \(matrix.columns.1.w)], [\(matrix.columns.2.x), \(matrix.columns.2.y), \(matrix.columns.2.z), \(matrix.columns.2.w)], [\(matrix.columns.3.x), \(matrix.columns.3.y), \(matrix.columns.3.z), \(matrix.columns.3.w)]]))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension ProjectiveTransform3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "matrix", value: matrix as Any)], displayStyle: .struct)
    }
  }
}
