import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.Pose3D {
      return translated(by: _spVector(size.vector))
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init?(matrix: simd.simd_double4x4) {
      self.init(matrix)
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init?(matrix: simd.simd_float4x4) {
      self.init(__spConv44(matrix))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D {
  @inlinable public init(position: Spatial.Point3D = .zero, rotation: Spatial.Rotation3D) {
      self.init()
      self.position = position
      self.rotation = rotation
  }
  @inlinable public init(position: simd.simd_double3 = .zero, rotation: simd.simd_quatd) {
      self = _spPose(position, rotation.vector)
  }
  @inlinable public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
      self = _spPose(simd_double3(position), simd_double4(rotation.vector))
  }
  @inlinable public init(position: Spatial.Point3D = .zero, target: Spatial.Point3D, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self = _spPose(position.vector, _spLookAt(target.vector - position.vector, up.vector))
  }
  @inlinable public init(forward: Spatial.Vector3D, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self = _spPose(simd_double3(0, 0, 0), _spLookAt(forward.vector, up.vector))
  }
  @inlinable public init?(transform: Spatial.AffineTransform3D) {
      self.init(_spAffineTo44(transform.matrix))
  }
  @inlinable public init?(transform: Spatial.ProjectiveTransform3D) {
      self.init(transform.matrix)
  }
  @inlinable public init?(_ matrix: simd.simd_double4x4) {
      guard let d = _spDecompose(matrix, false) else { return nil }
      self = _spPose(d.0, d.1)
  }
  @inlinable public init?(_ matrix: simd.simd_float4x4) {
      self.init(__spConv44(matrix))
  }
  @inlinable public var matrix: simd.simd_double4x4 {
      return _spPoseMatrix(position.vector, rotation.quaternion.vector, 1)
  }
  @inlinable public var inverse: Spatial.Pose3D {
      let qi = _spQInv(rotation.quaternion.vector)
      return _spPose(-_spQAct(qi, position.vector), qi)
  }
  @inlinable public func concatenating(_ transform: Spatial.Pose3D) -> Spatial.Pose3D {
      let q = rotation.quaternion.vector
      return _spPose(_spQAct(q, transform.position.vector) + position.vector, _spQMul(q, transform.rotation.quaternion.vector))
  }
  @inlinable public static var identity: Spatial.Pose3D {
      return _spPose(simd_double3(0, 0, 0), simd_double4(0, 0, 0, 1))
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.Pose3D {
      let f = _spFlipPose(position.vector, rotation.quaternion.vector, axis.rawValue)
      return _spPose(f.0, f.1)
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3D {
  public init(_ pose: Spatial.Pose3DFloat) {
      self = _spPose(simd_double3(pose.position.vector), simd_double4(pose.rotation.quaternion.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat {
  public init(_ pose: Spatial.Pose3D) {
      self = _spPoseF(simd_float3(pose.position.vector), simd_float4(pose.rotation.quaternion.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat {
  @inlinable public init(position: Spatial.Point3DFloat = .zero, rotation: Spatial.Rotation3DFloat) {
      self.init()
      self.position = position
      self.rotation = rotation
  }
  @inlinable public init(position: simd.simd_float3 = .zero, rotation: simd.simd_quatf) {
      self = _spPoseF(position, rotation.vector)
  }
  @inlinable public init(position: Spatial.Point3DFloat = .zero, target: Spatial.Point3DFloat, up: Spatial.Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
      self = _spPoseF(position.vector, _spLookAtF(target.vector - position.vector, up.vector))
  }
  @inlinable public init(forward: Spatial.Vector3DFloat, up: Spatial.Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
      self = _spPoseF(simd_float3(0, 0, 0), _spLookAtF(forward.vector, up.vector))
  }
  @inlinable public init?(transform: Spatial.AffineTransform3DFloat) {
      self.init(_spAffineTo44F(transform.matrix))
  }
  @inlinable public init?(transform: Spatial.ProjectiveTransform3DFloat) {
      self.init(transform.matrix)
  }
  @inlinable public init?(_ matrix: simd.simd_float4x4) {
      guard let d = _spDecomposeF(matrix, false) else { return nil }
      self = _spPoseF(d.0, d.1)
  }
  @inlinable public var matrix: simd.simd_float4x4 {
      return _spPoseMatrixF(position.vector, rotation.quaternion.vector, 1)
  }
  @inlinable public var inverse: Spatial.Pose3DFloat {
      let qi = _spQInvF(rotation.quaternion.vector)
      return _spPoseF(-_spQActF(qi, position.vector), qi)
  }
  @inlinable public func concatenating(_ transform: Spatial.Pose3DFloat) -> Spatial.Pose3DFloat {
      let q = rotation.quaternion.vector
      return _spPoseF(_spQActF(q, transform.position.vector) + position.vector, _spQMulF(q, transform.rotation.quaternion.vector))
  }
  @inlinable public static var identity: Spatial.Pose3DFloat {
      return _spPoseF(simd_float3(0, 0, 0), simd_float4(0, 0, 0, 1))
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.Pose3DFloat {
      let f = _spFlipPoseF(position.vector, rotation.quaternion.vector, axis.rawValue)
      return _spPoseF(f.0, f.1)
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public func translated(by offset: Spatial.Vector3DFloat) -> Spatial.Pose3DFloat {
      return _spPoseF(position.vector + offset.vector, rotation.quaternion.vector)
  }
  @inlinable public func rotated(by rotation: Spatial.Rotation3DFloat) -> Spatial.Pose3DFloat {
      return _spPoseF(position.vector, _spQMulF(rotation.quaternion.vector, self.rotation.quaternion.vector))
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatf) -> Spatial.Pose3DFloat {
      return _spPoseF(position.vector, _spQMulF(quaternion.vector, rotation.quaternion.vector))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Pose3D {
  @inlinable public func concatenating(_ transform: Spatial.ScaledPose3D) -> Spatial.ScaledPose3D {
      let q = rotation.quaternion.vector
      return _spScaledPose(_spQAct(q, transform.position.vector) + position.vector, _spQMul(q, transform.rotation.quaternion.vector), transform.scale)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D {
  @inlinable public func translated(by offset: Spatial.Vector3D) -> Spatial.Pose3D {
      return _spPose(position.vector + offset.vector, rotation.quaternion.vector)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D {
  @inlinable public func rotated(by rotation: Spatial.Rotation3D) -> Spatial.Pose3D {
      return _spPose(position.vector, _spQMul(rotation.quaternion.vector, self.rotation.quaternion.vector))
  }
  @inlinable public func rotated(by quaternion: simd.simd_quatd) -> Spatial.Pose3D {
      return _spPose(position.vector, _spQMul(quaternion.vector, rotation.quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat {
  @inlinable public func concatenating(_ transform: Spatial.ScaledPose3DFloat) -> Spatial.ScaledPose3DFloat {
      let q = rotation.quaternion.vector
      return _spScaledPoseF(_spQActF(q, transform.position.vector) + position.vector, _spQMulF(q, transform.rotation.quaternion.vector), transform.scale)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D {
  @inlinable public static func * (lhs: Spatial.Pose3D, rhs: Spatial.Pose3D) -> Spatial.Pose3D {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Pose3D, rhs: Spatial.Pose3D) {
      lhs = lhs.concatenating(rhs)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat {
  @inlinable public static func * (lhs: Spatial.Pose3DFloat, rhs: Spatial.Pose3DFloat) -> Spatial.Pose3DFloat {
      return lhs.concatenating(rhs)
  }
  @inlinable public static func *= (lhs: inout Spatial.Pose3DFloat, rhs: Spatial.Pose3DFloat) {
      lhs = lhs.concatenating(rhs)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Pose3D, rhs: Spatial.Pose3D) -> Swift.Bool {
      return lhs.position == rhs.position && lhs.rotation == rhs.rotation
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.Pose3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      return position.isApproximatelyEqual(to: other.position, tolerance: tolerance) && rotation.isApproximatelyEqual(to: other.rotation, tolerance: tolerance)
  }
  @inlinable public var isIdentity: Swift.Bool {
      return isApproximatelyEqual(to: .identity, tolerance: Double.ulpOfOne.squareRoot())
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(position)
      hasher.combine(rotation)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(position, forKey: "position")
      try c.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(position: try c.decode(Point3D.self, forKey: "position"), rotation: try c.decode(Rotation3D.self, forKey: "rotation"))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Pose3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(position: \(position), rotation: \(rotation))"
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Pose3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["position": position, "rotation": rotation], displayStyle: .struct)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.Pose3DFloat, rhs: Spatial.Pose3DFloat) -> Swift.Bool {
      return lhs.position == rhs.position && lhs.rotation == rhs.rotation
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.Pose3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      return position.isApproximatelyEqual(to: other.position, tolerance: tolerance) && rotation.isApproximatelyEqual(to: other.rotation, tolerance: tolerance)
  }
  @inlinable public var isIdentity: Swift.Bool {
      return isApproximatelyEqual(to: .identity, tolerance: Float.ulpOfOne.squareRoot())
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      hasher.combine(position)
      hasher.combine(rotation)
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
      var c = encoder.container(keyedBy: __SPKey.self)
      try c.encode(position, forKey: "position")
      try c.encode(rotation, forKey: "rotation")
  }
  public init(from decoder: any Swift.Decoder) throws {
      let c = try decoder.container(keyedBy: __SPKey.self)
      self.init(position: try c.decode(Point3DFloat.self, forKey: "position"), rotation: try c.decode(Rotation3DFloat.self, forKey: "rotation"))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : Swift.CustomStringConvertible {
  public var description: Swift.String {
      return "(position: \(position), rotation: \(rotation))"
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Pose3DFloat : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
      return Mirror(self, children: ["position": position, "rotation": rotation], displayStyle: .struct)
  }
}
