import Darwin
import simd

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension ProjectiveTransform3D {
  public var scaleComponent: Size3D {
    get {
        
        return spProjectiveTransform3D_getScale(self)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Primitive3D {
  public func unapplying(_ transform: AffineTransform3D) -> Rect3D {
        
        let unapplied = spRect3D_unapplyAffineTransform(self, transform)
        
        if spRect3D_isNull(unapplied) {
            return self
        } else {
            return unapplied
        }
    }
  public func unapplying(_ transform: ProjectiveTransform3D) -> Rect3D {
        
        let unapplied = spRect3D_unapplyProjectiveTransform(self, transform)
        
        if spRect3D_isNull(unapplied) {
            return self
        } else {
            return unapplied
        }
    }
  public func applying(_ pose: Pose3D) -> Rect3D {
return spRect3D_bounds(self) { spPose3D_applyToPoint(pose, $0) }
  }
  public func unapplying(_ pose: Pose3D) -> Rect3D {
return spRect3D_bounds(self) { spPose3D_unapplyToPoint(pose, $0) }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rect3D {
  public func applying(_ scaledPose: ScaledPose3D) -> Rect3D {
return spRect3D_bounds(self) { spScaledPose3D_applyToPoint(scaledPose, $0) }
  }
  public func unapplying(_ scaledPose: ScaledPose3D) -> Rect3D {
return spRect3D_bounds(self) { spScaledPose3D_unapplyToPoint(scaledPose, $0) }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Translatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Scalable3D {
  public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Rect3D {
        
        return spRect3D_scaleBy(self, x, y, z)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Rotatable3D {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Shearable3D {
  public func sheared(_ shear: AxisWithFactors) -> Rect3D {
        
        return _shear(shearFunc: spRect3D_shear,
                      shear: shear)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Volumetric {
  public func contains(anyOf points: [Point3D]) -> Swift.Bool {
        return spRect3D_containsAnyPoint(self,
                                          points,
                                          Int32(points.count))
    }
  public mutating func formInset(by dXYZ: Size3D) {
        
        self = self.inset(by: dXYZ)
    }
  public func intersection(_ other: Rect3D) -> Rect3D? {
        let intersection = spRect3D_intersection(self, other)
        
        if intersection.origin.isFinite {
            return intersection
        } else {
            return nil
        }
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Swift.Equatable {
  public static func == (lhs: Rect3D, rhs: Rect3D) -> Swift.Bool {
        return lhs.origin == rhs.origin && lhs.size == rhs.size
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Swift.Hashable {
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
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(origin, forKey: "origin")
try container.encode(size, forKey: "size")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.origin = try container.decode(Point3D.self, forKey: "origin")
self.size = try container.decode(Size3D.self, forKey: "size")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
  public init(origin: simd.simd_double3 = .zero, size: simd.simd_double3) {
self = spRect3D_makeAtOriginWithVector(origin, size)
  }
  public init(origin: Vector3D = .zero, size: Vector3D) {
self = spRect3D_makeAtOriginWithVector(origin.vector, size.vector)
  }
  public init(center: simd.simd_double3 = .zero, size: simd.simd_double3) {
self = spRect3D_makeAtCenterWithVector(center, size)
  }
  public init(center: Vector3D = .zero, size: Vector3D) {
self = spRect3D_makeAtCenterWithVector(center.vector, size.vector)
  }
  public init(points: [Point3D]) {
guard let first = points.first else { self = spRect3D_makeAtOriginWithVector(.zero, .zero); return }
var lo = first.vector, hi = first.vector
for p in points { lo = simd_min(lo, p.vector); hi = simd_max(hi, p.vector) }
self = spRect3D_makeAtOriginWithVector(lo, hi - lo)
  }
  public var cornerPoints: [Point3D] {
    get {
let o = origin.vector, s = size.vector
return (0..<8).map { i in spPoint3D_makeWithVector(o + simd_double3((i & 1) != 0 ? s.x : 0, (i & 2) != 0 ? s.y : 0, (i & 4) != 0 ? s.z : 0)) }
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(origin: \(origin), size: \(size))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Rect3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "origin", value: origin as Any), (label: "size", value: size as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D {
  public init<T>(radians: T) where T : Swift.BinaryFloatingPoint {
        self.init(radians: Double(radians))
    }
  public init<T>(degrees: T) where T : Swift.BinaryFloatingPoint {
        self.init(degrees: Double(degrees))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D {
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
  public init(_ rotationAxis: RotationAxis3D) {
        self.init(x: Float(rotationAxis.x),
                  y: Float(rotationAxis.y),
                  z: Float(rotationAxis.z))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
  public init(_ quaternion: simd.simd_quatf) {
        
        let q = simd_quatd(vector: simd_double(quaternion.vector))
    
        self.init(q)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_quatf {
  public init(_ rotation: Rotation3D) {
        
        self.init(vector: simd_float(rotation.quaternion.vector))
        
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Point3D {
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
  public init(_ point: Point3D) {
        self.init(x: Float(point.x),
                  y: Float(point.y),
                  z: Float(point.z))
    }
}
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
        
        self = spRect3D_makeAtOriginWithVector(o, s)
    }
  public init(center: simd.simd_float3 = .zero, size: simd.simd_float3) {
        
        let c = simd_double3(Double(center.x),
                             Double(center.y),
                             Double(center.z))
        
        let s = simd_double3(Double(size.x),
                             Double(size.y),
                             Double(size.z))
        
        
        self = spRect3D_makeAtCenterWithVector(c, s)
    }
}
