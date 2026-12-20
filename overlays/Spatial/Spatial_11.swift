import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Scalable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func scaleBy(x: Self.Scalar = 1, y: Self.Scalar = 1, z: Self.Scalar = 1) {
self = scaledBy(x: x, y: y, z: z)
  }
  public mutating func scale(by scale: Self.Size) {
self = scaled(by: scale)
  }
  public mutating func uniformlyScale(by scale: Self.Scalar) {
self = uniformlyScaled(by: scale)
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D : Scalable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol Rotatable3DProtocol<Scalar> : SpatialTypeProtocol {
  func rotated(by rotation: Self.Rotation) -> Self
  mutating func rotate(by rotation: Self.Rotation)
  func rotated(by quaternion: Self.Quaternion) -> Self
  mutating func rotate(by quaternion: Self.Quaternion)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotatable3DProtocol where Self.Scalar == Swift.Float {
  public mutating func rotate(by rotation: Self.Rotation) {
self = rotated(by: rotation)
  }
  public mutating func rotate(by rotation: Self.Quaternion) {
self = rotated(by: rotation)
  }
  @available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
  public static func * (lhs: Self.Rotation, rhs: Self) -> Self {
        
        let result = rhs.rotated(by: lhs)
        
        return result
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : Rotatable3DProtocol {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D : Rotatable3DProtocol {
}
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
case .xAxis(let a, let b): return shearFunc(self, __SPAxisX, Float(a), Float(b))
case .yAxis(let a, let b): return shearFunc(self, __SPAxisY, Float(a), Float(b))
case .zAxis(let a, let b): return shearFunc(self, __SPAxisZ, Float(a), Float(b))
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
  #if compiler(>=5.3) && $NonescapableTypes
  var inverse: Self? { get }
  #endif
  func isApproximatelyEqual(to other: Self, tolerance: Self.Scalar) -> Swift.Bool
  var translation: Self.Vector { get set }
  #if compiler(>=5.3) && $NonescapableTypes
  var rotation: Self.Rotation? { get }
  #endif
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
  #if compiler(>=5.3) && $NonescapableTypes
  func intersection(_ other: Self) -> Self?
  #endif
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
            return __SPProjectiveTransform3DGetTranslation(self)
        }
    set {
            __SPProjectiveTransform3DSetTranslation(&self, newValue)
        }
  }
  public init() {
         self.init(scale: Size3D(width: 1, height: 1, depth: 1))
     }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Size3D) {
        
        self = __SPProjectiveTransform3DMake(scale,
                                             rotation,
                                             Vector3D(translation))
    }
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Vector3D = .zero) {
        
        
        self = __SPProjectiveTransform3DMake(scale,
                                             rotation,
                                             translation)
    }
  public init(pose: Pose3D) {
        
        self = __SPProjectiveTransform3DMakeWithPose(pose)
    }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  public init(scaledPose: ScaledPose3D) {
        
        self = __SPProjectiveTransform3DMakeWithScaledPose(scaledPose)
    }
  public func isApproximatelyEqual(to other: ProjectiveTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPProjectiveTransform3DAlmostEqualToTransform(self, other, tolerance)
    }
  public func flipped(along axis: Axis3D) -> ProjectiveTransform3D {
return __SPProjectiveTransform3DFlip(self, axis)
  }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func scaledBy(x: Swift.Double, y: Swift.Double, z: Swift.Double) -> ProjectiveTransform3D {
        return __SPProjectiveTransform3DScaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(overDimensions.rawValue))
        
        return __SPProjectiveTransform3DIsUniformOverDimensions(self,
                                                                axes)
    }
  public init(shear: AxisWithFactors) {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                self = __SPProjectiveTransform3DMakeShear(.x, yShearFactor, zShearFactor)
            case .yAxis(let xShearFactor, let zShearFactor):
                self = __SPProjectiveTransform3DMakeShear(.y, xShearFactor, zShearFactor)
            case .zAxis(let xShearFactor, let yShearFactor):
                self = __SPProjectiveTransform3DMakeShear(.z, xShearFactor, yShearFactor)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public func sheared(_ shear: AxisWithFactors) -> ProjectiveTransform3D {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                return __SPProjectiveTransform3DShear(self, .x, yShearFactor, zShearFactor)
            case .yAxis(let xShearFactor, let zShearFactor):
                return __SPProjectiveTransform3DShear(self, .y, xShearFactor, zShearFactor)
            case .zAxis(let xShearFactor, let yShearFactor):
                return __SPProjectiveTransform3DShear(self, .z, xShearFactor, yShearFactor)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public var rotation: Rotation3D? {
    get {
        
        let r = __SPProjectiveTransform3DGetRotation(self)
        
        if __SPRotation3DIsValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, renamed: "scaleComponent")
  public var scale: Size3D? {
    get {
        
        let s = __SPProjectiveTransform3DGetScale(self)
        
        if __SPSize3DIsValid(s) {
            return s
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public var inverse: ProjectiveTransform3D? {
    get {
        
        let t = __SPProjectiveTransform3DInverted(self)
        
        if __SPProjectiveTransform3DIsValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
  #endif
}
