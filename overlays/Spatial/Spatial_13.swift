import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  public init(_ matrix: simd.simd_float4x3) {
        
        let col0 = matrix.columns.0
        let col1 = matrix.columns.1
        let col2 = matrix.columns.2
        let col3 = matrix.columns.3
        
        let m = simd_double4x3([
            simd_double3(Double(col0.x), Double(col0.y), Double(col0.z)),
            simd_double3(Double(col1.x), Double(col1.y), Double(col1.z)),
            simd_double3(Double(col2.x), Double(col2.y), Double(col2.z)),
            simd_double3(Double(col3.x), Double(col3.y), Double(col3.z))
        ])
        
        self.init(m)
    }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension AffineTransform3D {
  public init(truncating matrix: simd.simd_float4x4) {

        let m = simd_double4x4([
            simd_double(matrix.columns.0),
            simd_double(matrix.columns.1),
            simd_double(matrix.columns.2),
            simd_double(matrix.columns.3)])
        
        self = .init(truncating: m)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x3 {
  public init(_ affineTransform: AffineTransform3D) {
        
        let col0 = affineTransform.matrix.columns.0
        let col1 = affineTransform.matrix.columns.1
        let col2 = affineTransform.matrix.columns.2
        let col3 = affineTransform.matrix.columns.3
        
        self.init([
            simd_float3(Float(col0.x), Float(col0.y), Float(col0.z)),
            simd_float3(Float(col1.x), Float(col1.y), Float(col1.z)),
            simd_float3(Float(col2.x), Float(col2.y), Float(col2.z)),
            simd_float3(Float(col3.x), Float(col3.y), Float(col3.z))
        ])
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
  public init(_ matrix: simd.simd_float4x4) {
        
        let col0 = matrix.columns.0
        let col1 = matrix.columns.1
        let col2 = matrix.columns.2
        let col3 = matrix.columns.3
        
        let m = simd_double4x4([
            simd_double4(Double(col0.x), Double(col0.y),
                         Double(col0.z), Double(col0.w)),
            
            simd_double4(Double(col1.x), Double(col1.y),
                         Double(col1.z), Double(col1.w)),
            
            simd_double4(Double(col2.x), Double(col2.y),
                         Double(col2.z), Double(col2.w)),
            
            simd_double4(Double(col3.x), Double(col3.y),
                         Double(col3.z), Double(col3.w))
        ])
        
        self.init(m)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x4 {
  public init(_ projectiveTransform: ProjectiveTransform3D) {
        
        self.init(simd_float(projectiveTransform.matrix.columns.0),
                  simd_float(projectiveTransform.matrix.columns.1),
                  simd_float(projectiveTransform.matrix.columns.2),
                  simd_float(projectiveTransform.matrix.columns.3))
    }
  public init(_ affineTransform: AffineTransform3D) {
        let m = affineTransform.matrix4x4
        self.init(simd_float(m.columns.0),
                  simd_float(m.columns.1),
                  simd_float(m.columns.2),
                  simd_float(m.columns.3))
    }
  public init(_ pose: Pose3D) {
        let m = pose.matrix
        self.init(simd_float(m.columns.0),
                  simd_float(m.columns.1),
                  simd_float(m.columns.2),
                  simd_float(m.columns.3))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D {
  public init(origin: Point3D = .zero, direction: Vector3D) {
self.init()
self.origin = origin
let d = direction.vector, n = simd_length(d)
self.direction = spVector3D_makeWithVector(n > 0 ? d / n : d)
  }
  public init(origin: simd.simd_double3 = .zero, direction: simd.simd_double3) {
self.init(origin: spPoint3D_makeWithVector(origin), direction: spVector3D_makeWithVector(direction))
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
self.init(origin: spPoint3D_makeWithVector(simd_double(origin)), direction: spVector3D_makeWithVector(simd_double(direction)))
  }
  public func intersects(_ rect: Rect3D) -> Swift.Bool {
let lo = rect.origin.vector, hi = rect.origin.vector + rect.size.vector
var tmin = -Double.infinity, tmax = Double.infinity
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
  public func applying(_ pose: Pose3D) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(spPose3D_applyToPoint(pose, origin.vector)), direction: spVector3D_makeWithVector(spPose3D_applyToDirection(pose, direction.vector)))
  }
  public mutating func apply(_ pose: Pose3D) {
self = applying(pose)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Ray3D {
  public func unapplying(_ scaledPose: ScaledPose3D) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(spScaledPose3D_unapplyToPoint(scaledPose, origin.vector)), direction: spVector3D_makeWithVector(spScaledPose3D_unapplyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ scaledPose: ScaledPose3D) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(spScaledPose3D_applyToPoint(scaledPose, origin.vector)), direction: spVector3D_makeWithVector(spScaledPose3D_applyToDirection(scaledPose, direction.vector)))
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Ray3D : Primitive3D {
  public func applying(_ transform: AffineTransform3D) -> Ray3D {
let p0 = { spAffineTransform3D_applyToPoint(transform, $0) }(origin.vector)
let p1 = { spAffineTransform3D_applyToPoint(transform, $0) }(origin.vector + direction.vector)
return Ray3D(origin: spPoint3D_makeWithVector(p0), direction: spVector3D_makeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: AffineTransform3D) -> Ray3D {
let inv = spAffineTransform3D_inverted(transform)
return applying(inv)
  }
  public func applying(_ transform: ProjectiveTransform3D) -> Ray3D {
let p0 = { spProjectiveTransform3D_applyToPoint(transform, $0, 1) }(origin.vector)
let p1 = { spProjectiveTransform3D_applyToPoint(transform, $0, 1) }(origin.vector + direction.vector)
return Ray3D(origin: spPoint3D_makeWithVector(p0), direction: spVector3D_makeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Ray3D {
let inv = spProjectiveTransform3D_inverted(transform)
return applying(inv)
  }
  public func unapplying(_ pose: Pose3D) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(spPose3D_unapplyToPoint(pose, origin.vector)), direction: spVector3D_makeWithVector(spPose3D_unapplyToDirection(pose, direction.vector)))
  }
  public func rotated(by rotation: Rotation3D, around pivot: Point3D) -> Ray3D {
return rotated(by: rotation.quaternion, around: pivot)
  }
  public func rotated(by quaternion: simd.simd_quatd, around pivot: Point3D) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(simd_act(quaternion, origin.vector - pivot.vector) + pivot.vector), direction: spVector3D_makeWithVector(simd_act(quaternion, direction.vector)))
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
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Translatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Rotatable3D {
  public func rotated(by rotation: Rotation3D) -> Ray3D {
return rotated(by: rotation.quaternion)
  }
  public func rotated(by quaternion: simd.simd_quatd) -> Ray3D {
return Ray3D(origin: spPoint3D_makeWithVector(simd_act(quaternion, origin.vector)), direction: spVector3D_makeWithVector(simd_act(quaternion, direction.vector)))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Swift.Equatable {
  public static func == (lhs: Ray3D, rhs: Ray3D) -> Swift.Bool {
        return lhs.origin == rhs.origin && lhs.direction == rhs.direction
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Swift.Hashable {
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
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
let o = try container.decode(Point3D.self, forKey: "origin")
let d = try container.decode(Vector3D.self, forKey: "direction")
self.init(origin: o, direction: d)
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Ray3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(origin: \(origin), direction: \(direction))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Ray3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "origin", value: origin as Any), (label: "direction", value: direction as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public protocol CoordinateSpaceValue3D<Value> {
  associatedtype Value : ProjectiveTransformable3D
  func resolve<Space>(in otherSpace: Space) throws -> Self.Value where Space : CoordinateSpace3D
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension CoordinateSpace3D {
  public func transform<Space>(from target: Space) throws -> ProjectiveTransform3D where Space : CoordinateSpace3D {
return try spCoordinateSpaceTransform(from: target, to: self)
  }
  public func convert<T, Space>(value: T, to targetCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3D, Space : CoordinateSpace3D {
return value.applying(try targetCoordinateSpace.transform(from: self))
  }
  public func convert<T, Space>(value: T, from sourceCoordinateSpace: Space) throws -> T where T : ProjectiveTransformable3D, Space : CoordinateSpace3D {
return value.applying(try transform(from: sourceCoordinateSpace))
  }
  public func convert<T>(value: T, to targetCoordinateSpace: Self) throws -> T where T : ProjectiveTransformable3D {
return value.applying(try targetCoordinateSpace.transform(from: self))
  }
  public func convert<T>(value: T, from targetCoordinateSpace: Self) throws -> T where T : ProjectiveTransformable3D {
return value.applying(try transform(from: targetCoordinateSpace))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D : @unchecked Swift.Sendable {
  public static var right: Vector3D { spVector3D_make(1, 0, 0) }
  public static var up: Vector3D { spVector3D_make(0, 1, 0) }
  public static var forward: Vector3D { spVector3D_make(0, 0, 1) }
  public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
        self = spVector3D_make(x, y, z)
    }
  public init(_ xyz: simd.simd_double3) {
        self = spVector3D_makeWithVector(xyz)
    }
  public init(_ size: Size3D) {
        self = spVector3D_makeWithSize(size)
    }
  public init(_ point: Point3D) {
        self = spVector3D_makeWithPoint(point)
    }
  public init(_ axis: RotationAxis3D) {
        self = spVector3D_makeWithRotationAxis(axis)
    }
  public func dot(_ other: Vector3D) -> Swift.Double {
        return spVector3D_dotProduct(self, other)
    }
  public func cross(_ other: Vector3D) -> Vector3D {
        return spVector3D_crossProduct(self, other)
    }
  public var normalized: Vector3D {
    get {
        return spVector3D_normalize(self)
    }
  }
}
