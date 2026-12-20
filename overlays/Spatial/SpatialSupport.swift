@_exported import Spatial
import Darwin
import simd

// Shared helpers that are not scalar-specific: coding keys, shear decomposition, matrix scalar conversion and
// coordinate-space chains.

internal struct __SPKey: CodingKey, ExpressibleByStringLiteral {
    var stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
    init(stringLiteral value: String) { self.stringValue = value }
}

/// (driving axis raw value, first factor, second factor), factors in the order the case names them.
@usableFromInline @_alwaysEmitIntoClient
internal func __spShear(_ s: AxisWithFactors) -> (UInt32, Double, Double) {
    switch s {
    case .xAxis(let a, let b): return (1, a, b)
    case .yAxis(let a, let b): return (2, a, b)
    case .zAxis(let a, let b): return (4, a, b)
    @unknown default: fatalError("Unsupported shear")
    }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func __spShear(_ s: AxisWithFactorsFloat) -> (UInt32, Float, Float) {
    switch s {
    case .xAxis(let a, let b): return (1, a, b)
    case .yAxis(let a, let b): return (2, a, b)
    case .zAxis(let a, let b): return (4, a, b)
    @unknown default: fatalError("Unsupported shear")
    }
}

@usableFromInline @_alwaysEmitIntoClient
internal func __spConv43(_ m: simd_float4x3) -> simd_double4x3 {
    simd_double4x3(columns: (simd_double3(m.columns.0), simd_double3(m.columns.1), simd_double3(m.columns.2), simd_double3(m.columns.3)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func __spConv43(_ m: simd_double4x3) -> simd_float4x3 {
    simd_float4x3(columns: (simd_float3(m.columns.0), simd_float3(m.columns.1), simd_float3(m.columns.2), simd_float3(m.columns.3)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func __spConv44(_ m: simd_float4x4) -> simd_double4x4 {
    simd_double4x4(columns: (simd_double4(m.columns.0), simd_double4(m.columns.1), simd_double4(m.columns.2), simd_double4(m.columns.3)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func __spConv44(_ m: simd_double4x4) -> simd_float4x4 {
    simd_float4x4(columns: (simd_float4(m.columns.0), simd_float4(m.columns.1), simd_float4(m.columns.2), simd_float4(m.columns.3)))
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.x")
public let x: Spatial.Axis3D = Axis3D.x

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.y")
public let y: Spatial.Axis3D = Axis3D.y

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
@available(*, deprecated, renamed: "Axis3D.z")
public let z: Spatial.Axis3D = Axis3D.z

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
public enum AxisWithFactorsFloat {
  case xAxis(yShearFactor: Swift.Float, zShearFactor: Swift.Float)
  case yAxis(xShearFactor: Swift.Float, zShearFactor: Swift.Float)
  case zAxis(xShearFactor: Swift.Float, yShearFactor: Swift.Float)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public enum AxisWithFactors {
  case xAxis(yShearFactor: Swift.Double, zShearFactor: Swift.Double)
  case yAxis(xShearFactor: Swift.Double, zShearFactor: Swift.Double)
  case zAxis(xShearFactor: Swift.Double, yShearFactor: Swift.Double)
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
public struct Dimension3DSet : Swift.OptionSet {
  public let rawValue: Swift.Int
  public static let x: Spatial.Dimension3DSet = Dimension3DSet(rawValue: 1)
  public static let y: Spatial.Dimension3DSet = Dimension3DSet(rawValue: 2)
  public static let z: Spatial.Dimension3DSet = Dimension3DSet(rawValue: 4)
  public static let all: Spatial.Dimension3DSet = Dimension3DSet(rawValue: 7)
  public init(rawValue: Swift.Int) {
    self.rawValue = rawValue
  }
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias ArrayLiteralElement = Spatial.Dimension3DSet
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias Element = Spatial.Dimension3DSet
  @available(iOS 16.0, tvOS 16.0, watchOS 9.0, macOS 13.0, *)
  public typealias RawValue = Swift.Int
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Axis3D : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Axis3D {
  @inlinable public static var x: Spatial.Axis3D {
      return Axis3D(rawValue: 1)
  }
  @inlinable public static var y: Spatial.Axis3D {
      return Axis3D(rawValue: 2)
  }
  @inlinable public static var z: Spatial.Axis3D {
      return Axis3D(rawValue: 4)
  }
}

@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension Spatial.Axis3D : Swift.Hashable, Swift.Codable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(rawValue)
  }
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.singleValueContainer()
      try c.encode(rawValue)
  }
  public init(from decoder: any Swift.Decoder) throws {
      self.init(rawValue: try decoder.singleValueContainer().decode(UInt32.self))
  }
}
