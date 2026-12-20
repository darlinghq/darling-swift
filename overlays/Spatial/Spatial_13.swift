import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Vector3D {
  public init(_ xyz: simd.simd_float3) {
        self.init(simd_double3(Double(xyz.x),
                               Double(xyz.y),
                               Double(xyz.z)))
    }
  public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
        self.init(x: Double(x),
                  y: Double(y),
                  z: Double(z))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  public init(_ vector: Vector3D) {
        self.init(x: Float(vector.x),
                  y: Float(vector.y),
                  z: Float(vector.z))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Size3D {
  public init(_ xyz: simd.simd_float3) {
        self.init(simd_double3(Double(xyz.x),
                               Double(xyz.y),
                               Double(xyz.z)))
    }
  public init<T>(width: T, height: T, depth: T) where T : Swift.BinaryFloatingPoint {
        self.init(width: Double(width),
                  height: Double(height),
                  depth: Double(depth))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  public init(_ size: Size3D) {
        self.init(x: Float(size.width),
                  y: Float(size.height),
                  z: Float(size.depth))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  public init(origin: simd.simd_float3 = .zero, size: simd.simd_float3) {
        
        let o = simd_double3(Double(origin.x),
                             Double(origin.y),
                             Double(origin.z))
        
        let s = simd_double3(Double(size.x),
                             Double(size.y),
                             Double(size.z))
        
        self = __SPRect3DMakeAtOriginWithVector(o, s)
    }
  public init(center: simd.simd_float3 = .zero, size: simd.simd_float3) {
        
        let c = simd_double3(Double(center.x),
                             Double(center.y),
                             Double(center.z))
        
        let s = simd_double3(Double(size.x),
                             Double(size.y),
                             Double(size.z))
        
        
        self = __SPRect3DMakeAtCenterWithVector(c, s)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  public init(_ matrix: simd.simd_float4x3) {
        
        let column0 = matrix.columns.0
        let column1 = matrix.columns.1
        let column2 = matrix.columns.2
        let column3 = matrix.columns.3
        
        let m = simd_double4x3([
            simd_double3(Double(column0.x), Double(column0.y), Double(column0.z)),
            simd_double3(Double(column1.x), Double(column1.y), Double(column1.z)),
            simd_double3(Double(column2.x), Double(column2.y), Double(column2.z)),
            simd_double3(Double(column3.x), Double(column3.y), Double(column3.z))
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
        
        let column0 = affineTransform.matrix.columns.0
        let column1 = affineTransform.matrix.columns.1
        let column2 = affineTransform.matrix.columns.2
        let column3 = affineTransform.matrix.columns.3
        
        self.init([
            simd_float3(Float(column0.x), Float(column0.y), Float(column0.z)),
            simd_float3(Float(column1.x), Float(column1.y), Float(column1.z)),
            simd_float3(Float(column2.x), Float(column2.y), Float(column2.z)),
            simd_float3(Float(column3.x), Float(column3.y), Float(column3.z))
        ])
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
  public init(_ matrix: simd.simd_float4x4) {
        
        let column0 = matrix.columns.0
        let column1 = matrix.columns.1
        let column2 = matrix.columns.2
        let column3 = matrix.columns.3
        
        let m = simd_double4x4([
            simd_double4(Double(column0.x), Double(column0.y),
                         Double(column0.z), Double(column0.w)),
            
            simd_double4(Double(column1.x), Double(column1.y),
                         Double(column1.z), Double(column1.w)),
            
            simd_double4(Double(column2.x), Double(column2.y),
                         Double(column2.z), Double(column2.w)),
            
            simd_double4(Double(column3.x), Double(column3.y),
                         Double(column3.z), Double(column3.w))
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
self.direction = __SPVector3DMakeWithVector(n > 0 ? d / n : d)
  }
  public init(origin: simd.simd_double3 = .zero, direction: simd.simd_double3) {
self.init(origin: __SPPoint3DMakeWithVector(origin), direction: __SPVector3DMakeWithVector(direction))
  }
  public init(origin: simd.simd_float3 = .zero, direction: simd.simd_float3) {
self.init(origin: __SPPoint3DMakeWithVector(simd_double(origin)), direction: __SPVector3DMakeWithVector(simd_double(direction)))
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
return Ray3D(origin: __SPPoint3DMakeWithVector(__SPPose3DApplyToPoint(pose, origin.vector)), direction: __SPVector3DMakeWithVector(__SPPose3DApplyToDirection(pose, direction.vector)))
  }
  public mutating func apply(_ pose: Pose3D) {
self = applying(pose)
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Ray3D {
  public func unapplying(_ scaledPose: ScaledPose3D) -> Ray3D {
return Ray3D(origin: __SPPoint3DMakeWithVector(__SPScaledPose3DUnapplyToPoint(scaledPose, origin.vector)), direction: __SPVector3DMakeWithVector(__SPScaledPose3DUnapplyToDirection(scaledPose, direction.vector)))
  }
  public func applying(_ scaledPose: ScaledPose3D) -> Ray3D {
return Ray3D(origin: __SPPoint3DMakeWithVector(__SPScaledPose3DApplyToPoint(scaledPose, origin.vector)), direction: __SPVector3DMakeWithVector(__SPScaledPose3DApplyToDirection(scaledPose, direction.vector)))
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Ray3D : Primitive3D {
  public func applying(_ transform: AffineTransform3D) -> Ray3D {
let p0 = { __SPAffineTransform3DApplyToPoint(transform, $0) }(origin.vector)
let p1 = { __SPAffineTransform3DApplyToPoint(transform, $0) }(origin.vector + direction.vector)
return Ray3D(origin: __SPPoint3DMakeWithVector(p0), direction: __SPVector3DMakeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: AffineTransform3D) -> Ray3D {
let inv = __SPAffineTransform3DInverted(transform)
return applying(inv)
  }
  public func applying(_ transform: ProjectiveTransform3D) -> Ray3D {
let p0 = { __SPProjectiveTransform3DApplyToPoint(transform, $0, 1) }(origin.vector)
let p1 = { __SPProjectiveTransform3DApplyToPoint(transform, $0, 1) }(origin.vector + direction.vector)
return Ray3D(origin: __SPPoint3DMakeWithVector(p0), direction: __SPVector3DMakeWithVector(p1 - p0))
  }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Ray3D {
let inv = __SPProjectiveTransform3DInverted(transform)
return applying(inv)
  }
  public func unapplying(_ pose: Pose3D) -> Ray3D {
return Ray3D(origin: __SPPoint3DMakeWithVector(__SPPose3DUnapplyToPoint(pose, origin.vector)), direction: __SPVector3DMakeWithVector(__SPPose3DUnapplyToDirection(pose, direction.vector)))
  }
  public func rotated(by rotation: Rotation3D, around pivot: Point3D) -> Ray3D {
return rotated(by: rotation.quaternion, around: pivot)
  }
  public func rotated(by quaternion: simd.simd_quatd, around pivot: Point3D) -> Ray3D {
return Ray3D(origin: __SPPoint3DMakeWithVector(simd_act(quaternion, origin.vector - pivot.vector) + pivot.vector), direction: __SPVector3DMakeWithVector(simd_act(quaternion, direction.vector)))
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
return Ray3D(origin: __SPPoint3DMakeWithVector(simd_act(quaternion, origin.vector)), direction: __SPVector3DMakeWithVector(simd_act(quaternion, direction.vector)))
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
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(direction, forKey: "direction")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
let o = try container.decode(Point3D.self, forKey: "origin")
let d = try container.decode(Vector3D.self, forKey: "direction")
self.init(origin: o, direction: d)
  }
}
