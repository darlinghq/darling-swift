import Darwin
import simd

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D {
  @inlinable public init(position: Spatial.Point3D = .zero, rotation: Spatial.Rotation3D, scale: Swift.Double = 1) {
      self.init()
      self.position = position
      self.rotation = rotation
      self.scale = scale
  }
  @inlinable public init(position: simd.simd_double3 = .zero, rotation: simd.simd_quatd, scale: Swift.Double = 1) {
      self = _spScaledPose(position, rotation.vector, scale)
  }
  @inlinable public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf, scale: Swift.Float = 1) {
      self = _spScaledPose(simd_double3(position), simd_double4(rotation.vector), Double(scale))
  }
  @inlinable public init(position: Spatial.Point3D = .zero, target: Spatial.Point3D, scale: Swift.Double = 1, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self = _spScaledPose(position.vector, _spLookAt(target.vector - position.vector, up.vector), scale)
  }
  @inlinable public init(forward: Spatial.Vector3D, scale: Swift.Double = 1, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self = _spScaledPose(simd_double3(0, 0, 0), _spLookAt(forward.vector, up.vector), scale)
  }
  @inlinable public init?(transform: Spatial.AffineTransform3D) {
      self.init(_spAffineTo44(transform.matrix))
  }
  @inlinable public init?(transform: Spatial.ProjectiveTransform3D) {
      self.init(transform.matrix)
  }
  @inlinable public init?(_ matrix: simd.simd_double4x4) {
      guard let d = _spDecompose(matrix, true) else { return nil }
      self = _spScaledPose(d.0, d.1, d.2)
  }
  @inlinable public init?(_ matrix: simd.simd_float4x4) {
      self.init(__spConv44(matrix))
  }
  @inlinable public var matrix: simd.simd_double4x4 {
      return _spPoseMatrix(position.vector, rotation.quaternion.vector, scale)
  }
  @inlinable public var inverse: Spatial.ScaledPose3D {
      guard scale != 0 else { return _spScaledPose(simd_double3(repeating: .infinity), simd_double4(repeating: .infinity), .infinity) }
      let qi = _spQInv(rotation.quaternion.vector)
      return _spScaledPose(-_spQAct(qi, position.vector) / scale, qi, 1 / scale)
  }
  @inlinable public func concatenating(_ transform: Spatial.ScaledPose3D) -> Spatial.ScaledPose3D {
      let q = rotation.quaternion.vector
      return _spScaledPose(_spQAct(q, transform.position.vector) * scale + position.vector, _spQMul(q, transform.rotation.quaternion.vector), scale * transform.scale)
  }
  @inlinable public func concatenating(_ transform: Spatial.Pose3D) -> Spatial.ScaledPose3D {
      let q = rotation.quaternion.vector
      return _spScaledPose(_spQAct(q, transform.position.vector) * scale + position.vector, _spQMul(q, transform.rotation.quaternion.vector), scale)
  }
  @inlinable public static var identity: Spatial.ScaledPose3D {
      return _spScaledPose(simd_double3(0, 0, 0), simd_double4(0, 0, 0, 1), 1)
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.ScaledPose3D {
      let f = _spFlipPose(position.vector, rotation.quaternion.vector, axis.rawValue)
      return _spScaledPose(f.0, f.1, scale)
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat {
  @inlinable public init(position: Spatial.Point3DFloat = .zero, rotation: Spatial.Rotation3DFloat, scale: Swift.Float = 1) {
      self.init()
      self.position = position
      self.rotation = rotation
      self.scale = scale
  }
  @inlinable public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf, scale: Swift.Float = 1) {
      self = _spScaledPoseF(position, rotation.vector, scale)
  }
  @inlinable public init(position: Spatial.Point3DFloat = .zero, target: Spatial.Point3DFloat, scale: Swift.Float = 1, up: Spatial.Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
      self = _spScaledPoseF(position.vector, _spLookAtF(target.vector - position.vector, up.vector), scale)
  }
  @inlinable public init(forward: Spatial.Vector3DFloat, scale: Swift.Float = 1, up: Spatial.Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
      self = _spScaledPoseF(simd_float3(0, 0, 0), _spLookAtF(forward.vector, up.vector), scale)
  }
  @inlinable public init?(transform: Spatial.AffineTransform3DFloat) {
      self.init(_spAffineTo44F(transform.matrix))
  }
  @inlinable public init?(transform: Spatial.ProjectiveTransform3DFloat) {
      self.init(transform.matrix)
  }
  @inlinable public init?(_ matrix: simd.simd_float4x4) {
      guard let d = _spDecomposeF(matrix, true) else { return nil }
      self = _spScaledPoseF(d.0, d.1, d.2)
  }
  @inlinable public var matrix: simd.simd_float4x4 {
      return _spPoseMatrixF(position.vector, rotation.quaternion.vector, scale)
  }
  @inlinable public var inverse: Spatial.ScaledPose3DFloat {
      guard scale != 0 else { return _spScaledPoseF(simd_float3(repeating: .infinity), simd_float4(repeating: .infinity), .infinity) }
      let qi = _spQInvF(rotation.quaternion.vector)
      return _spScaledPoseF(-_spQActF(qi, position.vector) / scale, qi, 1 / scale)
  }
  @inlinable public func concatenating(_ transform: Spatial.ScaledPose3DFloat) -> Spatial.ScaledPose3DFloat {
      let q = rotation.quaternion.vector
      return _spScaledPoseF(_spQActF(q, transform.position.vector) * scale + position.vector, _spQMulF(q, transform.rotation.quaternion.vector), scale * transform.scale)
  }
  @inlinable public func concatenating(_ transform: Spatial.Pose3DFloat) -> Spatial.ScaledPose3DFloat {
      let q = rotation.quaternion.vector
      return _spScaledPoseF(_spQActF(q, transform.position.vector) * scale + position.vector, _spQMulF(q, transform.rotation.quaternion.vector), scale)
  }
  @inlinable public static var identity: Spatial.ScaledPose3DFloat {
      return _spScaledPoseF(simd_float3(0, 0, 0), simd_float4(0, 0, 0, 1), 1)
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.ScaledPose3DFloat {
      let f = _spFlipPoseF(position.vector, rotation.quaternion.vector, axis.rawValue)
      return _spScaledPoseF(f.0, f.1, scale)
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public func rotated(by rotation: Spatial.Rotation3DFloat) -> Spatial.ScaledPose3DFloat {
      return _spScaledPoseF(position.vector, _spQMulF(rotation.quaternion.vector, self.rotation.quaternion.vector), scale)
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatf) -> Spatial.ScaledPose3DFloat {
      return _spScaledPoseF(position.vector, _spQMulF(quaternion.vector, rotation.quaternion.vector), scale)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3D {
  public init(_ pose: Spatial.ScaledPose3DFloat) {
      self = _spScaledPose(simd_double3(pose.position.vector), simd_double4(pose.rotation.quaternion.vector), Double(pose.scale))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat {
  public init(_ pose: Spatial.ScaledPose3D) {
      self = _spScaledPoseF(simd_float3(pose.position.vector), simd_float4(pose.rotation.quaternion.vector), Float(pose.scale))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.ScaledPose3D {
      return translated(by: _spVector(size.vector))
  }
  @inlinable public func translated(by offset: Spatial.Vector3D) -> Spatial.ScaledPose3D {
      return _spScaledPose(position.vector + offset.vector, rotation.quaternion.vector, scale)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D {
  @inlinable public func rotated(by rotation: Spatial.Rotation3D) -> Spatial.ScaledPose3D {
      return _spScaledPose(position.vector, _spQMul(rotation.quaternion.vector, self.rotation.quaternion.vector), scale)
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatd) -> Spatial.ScaledPose3D {
      return _spScaledPose(position.vector, _spQMul(quaternion.vector, rotation.quaternion.vector), scale)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat {
  @inlinable public func translated(by offset: Spatial.Vector3DFloat) -> Spatial.ScaledPose3DFloat {
      return _spScaledPoseF(position.vector + offset.vector, rotation.quaternion.vector, scale)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D {
  @inlinable public static func * (lhs: Spatial.ScaledPose3D, rhs: Spatial.Pose3D) -> Spatial.ScaledPose3D {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func * (lhs: Spatial.ScaledPose3D, rhs: Spatial.ScaledPose3D) -> Spatial.ScaledPose3D {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.ScaledPose3D) -> Spatial.ScaledPose3D {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.ScaledPose3D, rhs: Spatial.ScaledPose3D) {
      lhs = lhs.concatenating(rhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat {
  @inlinable public static func * (lhs: Spatial.ScaledPose3DFloat, rhs: Spatial.Pose3DFloat) -> Spatial.ScaledPose3DFloat {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func * (lhs: Spatial.ScaledPose3DFloat, rhs: Spatial.ScaledPose3DFloat) -> Spatial.ScaledPose3DFloat {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.ScaledPose3DFloat) -> Spatial.ScaledPose3DFloat {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.ScaledPose3DFloat, rhs: Spatial.ScaledPose3DFloat) {
      lhs = lhs.concatenating(rhs)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.ScaledPose3D, rhs: Spatial.ScaledPose3D) -> Swift.Bool {
      return lhs.position == rhs.position && lhs.rotation == rhs.rotation && lhs.scale == rhs.scale
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.ScaledPose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      return position.isApproximatelyEqual(to: other.position, tolerance: tolerance) && rotation.isApproximatelyEqual(to: other.rotation, tolerance: tolerance) && abs(scale - other.scale) < tolerance
  }
  @inlinable public var isIdentity: Swift.Bool {
      return isApproximatelyEqual(to: .identity, tolerance: Double.ulpOfOne.squareRoot())
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(position)
      hasher.combine(rotation)
      hasher.combine(scale)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(position, forKey: "position")
      try c.encode(rotation, forKey: "rotation")
      try c.encode(scale, forKey: "scale")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(position: try c.decode(Point3D.self, forKey: "position"), rotation: try c.decode(Rotation3D.self, forKey: "rotation"), scale: try c.decode(Double.self, forKey: "scale"))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      // Mac probe X132 P14: the SDK text has no closing parenthesis.
      return "(position: \(position), rotation: \(rotation), scale: \(scale)"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.ScaledPose3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["position": position, "rotation": rotation, "scale": scale], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.ScaledPose3DFloat, rhs: Spatial.ScaledPose3DFloat) -> Swift.Bool {
      return lhs.position == rhs.position && lhs.rotation == rhs.rotation && lhs.scale == rhs.scale
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.ScaledPose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      return position.isApproximatelyEqual(to: other.position, tolerance: tolerance) && rotation.isApproximatelyEqual(to: other.rotation, tolerance: tolerance) && abs(scale - other.scale) < tolerance
  }
  @inlinable public var isIdentity: Swift.Bool {
      return isApproximatelyEqual(to: .identity, tolerance: Float.ulpOfOne.squareRoot())
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(position)
      hasher.combine(rotation)
      hasher.combine(scale)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(position, forKey: "position")
      try c.encode(rotation, forKey: "rotation")
      try c.encode(scale, forKey: "scale")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(position: try c.decode(Point3DFloat.self, forKey: "position"), rotation: try c.decode(Rotation3DFloat.self, forKey: "rotation"), scale: try c.decode(Float.self, forKey: "scale"))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      // Mac probe X132 P14: the SDK text has no closing parenthesis.
      return "(position: \(position), rotation: \(rotation), scale: \(scale)"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ScaledPose3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["position": position, "rotation": rotation, "scale": scale], displayStyle: .struct)
  }
}
