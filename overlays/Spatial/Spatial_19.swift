import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.Never : CoordinateSpace3D, CoordinateSpace3DFloat {
  public var ancestorSpace: Swift.Never? {
    get {
return nil
    }
  }
  public typealias AncestorCoordinateSpace = Swift.Never
  public func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
switch self {}
  }
  public func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat {
switch self {}
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D where Self == WorldReferenceCoordinateSpace {
  public static var worldReference: WorldReferenceCoordinateSpace {
    get {
return WorldReferenceCoordinateSpace()
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpace3DFloat : CoordinateSpace3D where Self.AncestorCoordinateSpace : CoordinateSpace3DFloat {
  func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol ProjectiveTransformable3DFloat : ProjectiveTransformable3D {
  func applying(_ transform: ProjectiveTransform3DFloat) -> Self
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransformable3DFloat {
  public func applying(_ transform: ProjectiveTransform3D) -> Self {
return applying(ProjectiveTransform3DFloat(transform))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3DFloat {
  public func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
return ProjectiveTransform3D(try ancestorFromSpaceTransformFloat())
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3DFloat {
  public func transform<Space>(from target: Space) throws -> ProjectiveTransform3DFloat where Space : CoordinateSpace3DFloat {
return try spCoordinateSpaceTransformFloat(from: target, to: self)
  }
  public func convert<T, Space>(value: T, to targetCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3DFloat, Space : CoordinateSpace3DFloat {
return value.applying(try targetCoordinateSpace.transform(from: self))
  }
  public func convert<T, Space>(value: T, from sourceCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3DFloat, Space : CoordinateSpace3DFloat {
return value.applying(try transform(from: sourceCoordinateSpace))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat : ProjectiveTransformable3DFloat {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat : ProjectiveTransformable3DFloat {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat : ProjectiveTransformable3DFloat {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat : ProjectiveTransformable3DFloat {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2D {
  public init(_ angle: Angle2DFloat) {
self.init(radians: Double(angle.radians))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat {
  public init(_ angle: Angle2D) {
self.init(radians: Float(angle.radians))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3D {
  public init(_ axis: RotationAxis3DFloat) {
self = spRotationAxis3D_makeWithVector(simd_double(axis.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat {
  public init(_ axis: RotationAxis3D) {
self = spRotationAxis3DFloat_makeWithVector(simd_float(axis.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3D {
  public init(_ rotation: Rotation3DFloat) {
self = spRotation3D_makeWithQuaternion(simd_quatd(vector: simd_double(rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
  public init(_ rotation: Rotation3D) {
self = spRotation3DFloat_makeWithQuaternion(simd_quatf(vector: simd_float(rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D {
  public init(_ point: Point3DFloat) {
self = spPoint3D_makeWithVector(simd_double(point.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(_ point: Point3D) {
self = spPoint3DFloat_makeWithVector(simd_float(point.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D {
  public init(_ vector: Vector3DFloat) {
self = spVector3D_makeWithVector(simd_double(vector.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public init(_ vector: Vector3D) {
self = spVector3DFloat_makeWithVector(simd_float(vector.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D {
  public init(_ size: Size3DFloat) {
self = spSize3D_makeWithVector(simd_double(size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public init(_ size: Size3D) {
self = spSize3DFloat_makeWithVector(simd_float(size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D {
  public init(_ rect: Rect3DFloat) {
self = spRect3D_makeAtOriginWithVector(simd_double(rect.origin.vector), simd_double(rect.size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public init(_ rect: Rect3D) {
self = spRect3DFloat_makeAtOriginWithVector(simd_float(rect.origin.vector), simd_float(rect.size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3D {
  public init(_ ray: Ray3DFloat) {
self = Ray3D(origin: Point3D(ray.origin), direction: Vector3D(ray.direction))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Ray3DFloat {
  public init(_ ray: Ray3D) {
self = Ray3DFloat(origin: Point3DFloat(ray.origin), direction: Vector3DFloat(ray.direction))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3D {
  public init(_ pose: Pose3DFloat) {
self = spPose3D_makeWithVector(simd_double(pose.position.vector), simd_quatd(vector: simd_double(pose.rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat {
  public init(_ pose: Pose3D) {
self = spPose3DFloat_makeWithVector(simd_float(pose.position.vector), simd_quatf(vector: simd_float(pose.rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3D {
  public init(_ pose: ScaledPose3DFloat) {
self = spScaledPose3D_makeWithVector(simd_double(pose.position.vector), simd_quatd(vector: simd_double(pose.rotation.quaternion.vector)), Double(pose.scale))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public init(_ pose: ScaledPose3D) {
self = spScaledPose3DFloat_makeWithVector(simd_float(pose.position.vector), simd_quatf(vector: simd_float(pose.rotation.quaternion.vector)), Float(pose.scale))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3D {
  public init(_ transform: AffineTransform3DFloat) {
self.init()
self.matrix = simd_double4x3(simd_double(transform.matrix.columns.0), simd_double(transform.matrix.columns.1), simd_double(transform.matrix.columns.2), simd_double(transform.matrix.columns.3))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public init(_ transform: AffineTransform3D) {
self.init()
self.matrix = simd_float4x3(simd_float(transform.matrix.columns.0), simd_float(transform.matrix.columns.1), simd_float(transform.matrix.columns.2), simd_float(transform.matrix.columns.3))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3D {
  public init(_ transform: ProjectiveTransform3DFloat) {
self = spProjectiveTransform3D_makeWithMatrix(simd_double4x4(simd_double(transform.matrix.columns.0), simd_double(transform.matrix.columns.1), simd_double(transform.matrix.columns.2), simd_double(transform.matrix.columns.3)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public init(_ transform: ProjectiveTransform3D) {
self = spProjectiveTransform3DFloat_makeWithMatrix(simd_float4x4(simd_float(transform.matrix.columns.0), simd_float(transform.matrix.columns.1), simd_float(transform.matrix.columns.2), simd_float(transform.matrix.columns.3)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3D {
  public init(_ coords: SphericalCoordinates3DFloat) {
self.init(radius: Double(coords.radius), inclination: Angle2D(coords.inclination), azimuth: Angle2D(coords.azimuth))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension SphericalCoordinates3DFloat {
  public init(_ coords: SphericalCoordinates3D) {
self.init(radius: Float(coords.radius), inclination: Angle2DFloat(coords.inclination), azimuth: Angle2DFloat(coords.azimuth))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  public var translation: Vector3D {
    get {
            return spAffineTransform3D_getTranslation(self)
        }
    set {
            spAffineTransform3D_setTranslation(&self, newValue)
        }
  }
  public func isApproximatelyEqual(to other: AffineTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return spAffineTransform3D_almostEqualToTransform(self, other, tolerance)
    }
  public init() {
         self.init(scale: Size3D(width: 1.0, height: 1.0, depth: 1.0))
     }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Size3D) {
        
        
        self = spAffineTransform3D_make(scale,
                                         rotation,
                                         Vector3D(translation))
    }
  public init(scale: Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Rotation3D = .zero, translation: Vector3D = .zero) {
        
        
        self = spAffineTransform3D_make(scale,
                                         rotation,
                                         translation)
    }
  public init(shear: AxisWithFactors) {
        switch shear {
            case .xAxis(let yAmount, let zAmount):
                self = spAffineTransform3D_makeShear(.x, yAmount, zAmount)
            case .yAxis(let xAmount, let zAmount):
                self = spAffineTransform3D_makeShear(.y, xAmount, zAmount)
            case .zAxis(let xAmount, let yAmount):
                self = spAffineTransform3D_makeShear(.z, xAmount, yAmount)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public init(pose: Pose3D) {
        
        self = spAffineTransform3D_makeWithPose(pose)
    }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  public init(scaledPose: ScaledPose3D) {
        
        self = spAffineTransform3D_makeWithScaledPose(scaledPose)
    }
  public func sheared(_ shear: AxisWithFactors) -> AffineTransform3D {
        return _shear(shearFunc: spAffineTransform3D_shear, shear: shear)
    }
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> AffineTransform3D {
        return spAffineTransform3D_scaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(truncatingIfNeeded: overDimensions.rawValue))
        
        return spAffineTransform3D_isUniformOverDimensions(self,
                                                            axes)
    }
  public func flipped(along axis: Axis3D) -> AffineTransform3D {
        return spAffineTransform3D_flip(self, axis)
    }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public var rotation: Rotation3D? {
    get {
        
        let r = spAffineTransform3D_getRotation(self)
        
        if spRotation3D_isValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  public var inverse: AffineTransform3D? {
    get {
        
        let t = spAffineTransform3D_inverted(self)
        
        if spAffineTransform3D_isValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
}
