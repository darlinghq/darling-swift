import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
  public init(_ matrix: simd.simd_double4x3) {
        
        let col0 = matrix.columns.0
        let col1 = matrix.columns.1
        let col2 = matrix.columns.2
        let col3 = matrix.columns.3
        
        let m = simd_float4x3([
            simd_float3(Float(col0.x), Float(col0.y), Float(col0.z)),
            simd_float3(Float(col1.x), Float(col1.y), Float(col1.z)),
            simd_float3(Float(col2.x), Float(col2.y), Float(col2.z)),
            simd_float3(Float(col3.x), Float(col3.y), Float(col3.z))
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
        
        let col0 = affineTransform.matrix.columns.0
        let col1 = affineTransform.matrix.columns.1
        let col2 = affineTransform.matrix.columns.2
        let col3 = affineTransform.matrix.columns.3
        
        self.init([
            simd_double3(Double(col0.x), Double(col0.y), Double(col0.z)),
            simd_double3(Double(col1.x), Double(col1.y), Double(col1.z)),
            simd_double3(Double(col2.x), Double(col2.y), Double(col2.z)),
            simd_double3(Double(col3.x), Double(col3.y), Double(col3.z))
        ])
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public init(_ matrix: simd.simd_double4x4) {
        
        let col0 = matrix.columns.0
        let col1 = matrix.columns.1
        let col2 = matrix.columns.2
        let col3 = matrix.columns.3
        
        let m = simd_float4x4([
            simd_float4(Float(col0.x), Float(col0.y),
                        Float(col0.z), Float(col0.w)),
            
            simd_float4(Float(col1.x), Float(col1.y),
                        Float(col1.z), Float(col1.w)),
            
            simd_float4(Float(col2.x), Float(col2.y),
                        Float(col2.z), Float(col2.w)),
            
            simd_float4(Float(col3.x), Float(col3.y),
                        Float(col3.z), Float(col3.w))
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
var container = encoder.singleValueContainer()
try container.encode(radians)
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.singleValueContainer()
self.init(radians: try container.decode(Float.self))
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(radians: \(radians))"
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
        return spAngleFloat_normalize(self)
    }
  }
  public static func acos(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_acos(x)
    }
  public static func asin(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_asin(x)
    }
  public static func atan(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_atan(x)
    }
  public static func acosh(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_acosh(x)
    }
  public static func asinh(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_asinh(x)
    }
  public static func atanh(_ x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_atanh(x)
    }
  public static func atan2(y: Swift.Float, x: Swift.Float) -> Angle2DFloat {
        return spAngleFloat_atan2(y, x)
    }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func cos(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_cos(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func sin(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_sin(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func tan(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_tan(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func cosh(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_cosh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func sinh(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_sinh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public func tanh(_ angle: Angle2DFloat) -> Swift.Float {
    return spAngleFloat_tanh(angle)
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Angle2DFloat : Swift.Comparable {
  public static func < (lhs: Angle2DFloat, rhs: Angle2DFloat) -> Swift.Bool {
return lhs.radians < rhs.radians
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Angle2D {
  public static func radians(_ radians: Swift.Double) -> Angle2D {
        return Angle2D(radians: radians)
    }
  public static func degrees(_ degrees: Swift.Double) -> Angle2D {
        return Angle2D(degrees: degrees)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : @unchecked Swift.Sendable {
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.Equatable {
  public static func == (lhs: Angle2D, rhs: Angle2D) -> Swift.Bool {
        return lhs.radians == rhs.radians
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.Hashable {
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
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.singleValueContainer()
try container.encode(radians)
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.singleValueContainer()
self.init(radians: try container.decode(Double.self))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Angle2D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(radians: \(radians))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Angle2D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "radians", value: radians as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Angle2D {
  public var normalized: Angle2D {
    get {
        return spAngle_normalize(self)
    }
  }
  public static func acos(_ x: Swift.Double) -> Angle2D {
        return spAngle_acos(x)
    }
  public static func asin(_ x: Swift.Double) -> Angle2D {
        return spAngle_asin(x)
    }
  public static func atan(_ x: Swift.Double) -> Angle2D {
        return spAngle_atan(x)
    }
  public static func acosh(_ x: Swift.Double) -> Angle2D {
        return spAngle_acosh(x)
    }
  public static func asinh(_ x: Swift.Double) -> Angle2D {
        return spAngle_asinh(x)
    }
  public static func atanh(_ x: Swift.Double) -> Angle2D {
        return spAngle_atanh(x)
    }
  public static func atan2(y: Swift.Double, x: Swift.Double) -> Angle2D {
        return spAngle_atan2(y, x)
    }
}
