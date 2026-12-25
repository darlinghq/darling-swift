import Darwin
import simd

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      for c in [matrix.columns.0, matrix.columns.1, matrix.columns.2, matrix.columns.3] {
          hasher.combine(c.x)
          hasher.combine(c.y)
          hasher.combine(c.z)
      }
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      let m = matrix.columns
      try c.encode([m.0.x, m.0.y, m.0.z], forKey: "column0")
      try c.encode([m.1.x, m.1.y, m.1.z], forKey: "column1")
      try c.encode([m.2.x, m.2.y, m.2.z], forKey: "column2")
      try c.encode([m.3.x, m.3.y, m.3.z], forKey: "column3")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      var cols: [simd_float3] = []
      for k in ["column0", "column1", "column2", "column3"] {
          let a = try c.decode([Float].self, forKey: __SPKey(stringValue: k))
          guard a.count == 3 else {
              throw DecodingError.dataCorruptedError(forKey: __SPKey(stringValue: k), in: c, debugDescription: "Expected 3 values")
          }
          cols.append(simd_float3(a[0], a[1], a[2]))
      }
      self.init(matrix: _spAffineMakeF(cols[0], cols[1], cols[2], cols[3]))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(matrix: \(matrix))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["matrix": matrix], displayStyle: .struct)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.AffineTransform3D, rhs: Spatial.AffineTransform3D) -> Swift.Bool {
      return _spEq43(lhs.matrix, rhs.matrix)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      for c in [matrix.columns.0, matrix.columns.1, matrix.columns.2, matrix.columns.3] {
          hasher.combine(c.x)
          hasher.combine(c.y)
          hasher.combine(c.z)
      }
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      let m = matrix.columns
      try c.encode([m.0.x, m.0.y, m.0.z], forKey: "column0")
      try c.encode([m.1.x, m.1.y, m.1.z], forKey: "column1")
      try c.encode([m.2.x, m.2.y, m.2.z], forKey: "column2")
      try c.encode([m.3.x, m.3.y, m.3.z], forKey: "column3")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      var cols: [simd_double3] = []
      for k in ["column0", "column1", "column2", "column3"] {
          let a = try c.decode([Double].self, forKey: __SPKey(stringValue: k))
          guard a.count == 3 else {
              throw DecodingError.dataCorruptedError(forKey: __SPKey(stringValue: k), in: c, debugDescription: "Expected 3 values")
          }
          cols.append(simd_double3(a[0], a[1], a[2]))
      }
      self.init(matrix: _spAffineMake(cols[0], cols[1], cols[2], cols[3]))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(matrix: \(matrix))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.AffineTransform3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["matrix": matrix], displayStyle: .struct)
  }
}
