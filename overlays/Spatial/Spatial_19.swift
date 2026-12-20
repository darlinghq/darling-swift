import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat : Swift.Codable {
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
let c0 = try container.decode(simd_float3.self, forKey: "column0")
let c1 = try container.decode(simd_float3.self, forKey: "column1")
let c2 = try container.decode(simd_float3.self, forKey: "column2")
let c3 = try container.decode(simd_float3.self, forKey: "column3")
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
return (__SPVector3DFloatMakeWithVector(matrix.columns.0), __SPVector3DFloatMakeWithVector(matrix.columns.1), __SPVector3DFloatMakeWithVector(matrix.columns.2), __SPVector3DFloatMakeWithVector(matrix.columns.3))
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public struct WorldReferenceCoordinateSpace : CoordinateSpace3D {
  #if compiler(>=5.3) && $NonescapableTypes
  public var ancestorSpace: Swift.Never? {
    get {
return nil
    }
  }
  #endif
  public func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D {
return __SPProjectiveTransform3DMakeWithMatrix(simd_double4x4(diagonal: simd_double4(1, 1, 1, 1)))
  }
  @available(iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, macOS 26.0, *)
  public typealias AncestorCoordinateSpace = Swift.Never
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension WorldReferenceCoordinateSpace : CoordinateSpace3DFloat {
  public func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat {
return __SPProjectiveTransform3DFloatMakeWithMatrix(simd_float4x4(diagonal: simd_float4(1, 1, 1, 1)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.Never : CoordinateSpace3D, CoordinateSpace3DFloat {
  #if compiler(>=5.3) && $NonescapableTypes
  public var ancestorSpace: Swift.Never? {
    get {
return nil
    }
  }
  #endif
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
return try __SPCoordinateSpaceTransformFloat(from: target, to: self)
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
self = __SPRotationAxis3DMakeWithVector(simd_double(axis.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension RotationAxis3DFloat {
  public init(_ axis: RotationAxis3D) {
self = __SPRotationAxis3DFloatMakeWithVector(simd_float(axis.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3D {
  public init(_ rotation: Rotation3DFloat) {
self = __SPRotation3DMakeWithQuaternion(simd_quatd(vector: simd_double(rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
  public init(_ rotation: Rotation3D) {
self = __SPRotation3DFloatMakeWithQuaternion(simd_quatf(vector: simd_float(rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3D {
  public init(_ point: Point3DFloat) {
self = __SPPoint3DMakeWithVector(simd_double(point.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(_ point: Point3D) {
self = __SPPoint3DFloatMakeWithVector(simd_float(point.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3D {
  public init(_ vector: Vector3DFloat) {
self = __SPVector3DMakeWithVector(simd_double(vector.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public init(_ vector: Vector3D) {
self = __SPVector3DFloatMakeWithVector(simd_float(vector.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3D {
  public init(_ size: Size3DFloat) {
self = __SPSize3DMakeWithVector(simd_double(size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public init(_ size: Size3D) {
self = __SPSize3DFloatMakeWithVector(simd_float(size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3D {
  public init(_ rect: Rect3DFloat) {
self = __SPRect3DMakeAtOriginWithVector(simd_double(rect.origin.vector), simd_double(rect.size.vector))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public init(_ rect: Rect3D) {
self = __SPRect3DFloatMakeAtOriginWithVector(simd_float(rect.origin.vector), simd_float(rect.size.vector))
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
self = __SPPose3DMakeWithVector(simd_double(pose.position.vector), simd_quatd(vector: simd_double(pose.rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Pose3DFloat {
  public init(_ pose: Pose3D) {
self = __SPPose3DFloatMakeWithVector(simd_float(pose.position.vector), simd_quatf(vector: simd_float(pose.rotation.quaternion.vector)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3D {
  public init(_ pose: ScaledPose3DFloat) {
self = __SPScaledPose3DMakeWithVector(simd_double(pose.position.vector), simd_quatd(vector: simd_double(pose.rotation.quaternion.vector)), Double(pose.scale))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ScaledPose3DFloat {
  public init(_ pose: ScaledPose3D) {
self = __SPScaledPose3DFloatMakeWithVector(simd_float(pose.position.vector), simd_quatf(vector: simd_float(pose.rotation.quaternion.vector)), Float(pose.scale))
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
self = __SPProjectiveTransform3DMakeWithMatrix(simd_double4x4(simd_double(transform.matrix.columns.0), simd_double(transform.matrix.columns.1), simd_double(transform.matrix.columns.2), simd_double(transform.matrix.columns.3)))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public init(_ transform: ProjectiveTransform3D) {
self = __SPProjectiveTransform3DFloatMakeWithMatrix(simd_float4x4(simd_float(transform.matrix.columns.0), simd_float(transform.matrix.columns.1), simd_float(transform.matrix.columns.2), simd_float(transform.matrix.columns.3)))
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
            return __SPAffineTransform3DGetTranslation(self)
        }
    set {
            __SPAffineTransform3DSetTranslation(&self, newValue)
        }
  }
}
