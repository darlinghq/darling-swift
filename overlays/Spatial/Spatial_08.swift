import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Point3DFloat {
  public init(_ xyz: simd.simd_double3) {
        self.init(simd_float3(Float(xyz.x),
                              Float(xyz.y),
                              Float(xyz.z)))
    }
  public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
        self.init(x: Float(x),
                  y: Float(y),
                  z: Float(z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  public init(_ point: Point3DFloat) {
        self.init(x: Double(point.x),
                  y: Double(point.y),
                  z: Double(point.z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Vector3DFloat {
  public init(_ xyz: simd.simd_double3) {
        self.init(simd_float3(Float(xyz.x),
                              Float(xyz.y),
                              Float(xyz.z)))
    }
  public init<T>(x: T, y: T, z: T) where T : Swift.BinaryFloatingPoint {
        self.init(x: Float(x),
                  y: Float(y),
                  z: Float(z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  public init(_ vector: Vector3DFloat) {
        self.init(x: Double(vector.x),
                  y: Double(vector.y),
                  z: Double(vector.z))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Size3DFloat {
  public init(_ xyz: simd.simd_double3) {
        self.init(simd_float3(Float(xyz.x),
                              Float(xyz.y),
                              Float(xyz.z)))
    }
  public init<T>(width: T, height: T, depth: T) where T : Swift.BinaryFloatingPoint {
        self.init(width: Float(width),
                  height: Float(height),
                  depth: Float(depth))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  public init(_ size: Size3DFloat) {
        self.init(x: Double(size.width),
                  y: Double(size.height),
                  z: Double(size.depth))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
  public init(origin: simd.simd_double3 = .zero, size: simd.simd_double3) {
        
        let o = simd_float3(Float(origin.x),
                            Float(origin.y),
                            Float(origin.z))
        
        let s = simd_float3(Float(size.x),
                            Float(size.y),
                            Float(size.z))
        
        self = __SPRect3DFloatMakeAtOriginWithVector(o, s)
    }
  public init(center: simd.simd_double3 = .zero, size: simd.simd_double3) {
        
        let c = simd_float3(Float(center.x),
                            Float(center.y),
                            Float(center.z))
        
        let s = simd_float3(Float(size.x),
                            Float(size.y),
                            Float(size.z))
        
        
        self = __SPRect3DFloatMakeAtCenterWithVector(c, s)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public init(_ matrix: simd.simd_double4x3) {
        
        let column0 = matrix.columns.0
        let column1 = matrix.columns.1
        let column2 = matrix.columns.2
        let column3 = matrix.columns.3
        
        let m = simd_float4x3([
            simd_float3(Float(column0.x), Float(column0.y), Float(column0.z)),
            simd_float3(Float(column1.x), Float(column1.y), Float(column1.z)),
            simd_float3(Float(column2.x), Float(column2.y), Float(column2.z)),
            simd_float3(Float(column3.x), Float(column3.y), Float(column3.z))
        ])
        
        self.init(m)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public init(truncating matrix: simd.simd_double4x4) {
        
        let m = simd_float4x4([
            simd_float(matrix.columns.0),
            simd_float(matrix.columns.1),
            simd_float(matrix.columns.2),
            simd_float(matrix.columns.3)])
        
        self = .init(truncating: m)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_double4x3 {
  public init(_ affineTransform: AffineTransform3DFloat) {
        
        let column0 = affineTransform.matrix.columns.0
        let column1 = affineTransform.matrix.columns.1
        let column2 = affineTransform.matrix.columns.2
        let column3 = affineTransform.matrix.columns.3
        
        self.init([
            simd_double3(Double(column0.x), Double(column0.y), Double(column0.z)),
            simd_double3(Double(column1.x), Double(column1.y), Double(column1.z)),
            simd_double3(Double(column2.x), Double(column2.y), Double(column2.z)),
            simd_double3(Double(column3.x), Double(column3.y), Double(column3.z))
        ])
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public init(_ matrix: simd.simd_double4x4) {
        
        let column0 = matrix.columns.0
        let column1 = matrix.columns.1
        let column2 = matrix.columns.2
        let column3 = matrix.columns.3
        
        let m = simd_float4x4([
            simd_float4(Float(column0.x), Float(column0.y),
                        Float(column0.z), Float(column0.w)),
            
            simd_float4(Float(column1.x), Float(column1.y),
                        Float(column1.z), Float(column1.w)),
            
            simd_float4(Float(column2.x), Float(column2.y),
                        Float(column2.z), Float(column2.w)),
            
            simd_float4(Float(column3.x), Float(column3.y),
                        Float(column3.z), Float(column3.w))
        ])
        
        self.init(m)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_double4x4 {
  public init(_ projectiveTransform: ProjectiveTransform3DFloat) {
        
        self.init(simd_double(projectiveTransform.matrix.columns.0),
                  simd_double(projectiveTransform.matrix.columns.1),
                  simd_double(projectiveTransform.matrix.columns.2),
                  simd_double(projectiveTransform.matrix.columns.3))
    }
  public init(_ affineTransform: AffineTransform3DFloat) {
        let m = affineTransform.matrix4x4
        self.init(simd_double(m.columns.0),
                  simd_double(m.columns.1),
                  simd_double(m.columns.2),
                  simd_double(m.columns.3))
    }
  public init(_ pose: Pose3DFloat) {
        let m = pose.matrix
        self.init(simd_double(m.columns.0),
                  simd_double(m.columns.1),
                  simd_double(m.columns.2),
                  simd_double(m.columns.3))
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat {
  public init(degrees: Swift.Float) {
self.init(radians: degrees * Float.pi / 180)
  }
  public var degrees: Swift.Float {
    get {
return radians * 180 / Float.pi
    }
  }
  public static func radians(_ radians: Swift.Float) -> Angle2DFloat {
        return Angle2DFloat(radians: radians)
    }
  public static func degrees(_ degrees: Swift.Float) -> Angle2DFloat {
        return Angle2DFloat(degrees: degrees)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.Equatable {
  public static func == (lhs: Angle2DFloat, rhs: Angle2DFloat) -> Swift.Bool {
        return lhs.radians == rhs.radians
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(radians)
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
extension Angle2DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: __SPCodingKey.self)
try container.encode(radians, forKey: "radians")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: __SPCodingKey.self)
self.init()
self.radians = try container.decode(Float.self, forKey: "radians")
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "Angle2DFloat(radians: \(radians))"
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "radians", value: radians as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat {
  public var normalized: Angle2DFloat {
    get {
        return __SPAngleFloatNormalize(self)
    }
  }
  public static func acos(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAcos(x)
    }
  public static func asin(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAsin(x)
    }
  public static func atan(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAtan(x)
    }
  public static func acosh(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAcosh(x)
    }
  public static func asinh(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAsinh(x)
    }
  public static func atanh(_ x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAtanh(x)
    }
  public static func atan2(y: Swift.Float, x: Swift.Float) -> Angle2DFloat {
        return __SPAngleFloatAtan2(y, x)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func cos(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatCos(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func sin(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatSin(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func tan(_ angle: Angle2DFloat) -> Swift.Float {
    return __SPAngleFloatTan(angle)
}
