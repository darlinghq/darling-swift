import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
    @_alwaysEmitIntoClient public init(_ matrix: simd_double4x3) { self.init(matrix: matrix) }
    @_alwaysEmitIntoClient public init(truncating matrix: simd_double4x4) { self.init(matrix: _spTruncate(matrix)) }
    @_alwaysEmitIntoClient public init(scale: Size3D) { self.init(matrix: _spAffineTRS(scale.vector, simd_double4(0, 0, 0, 1), simd_double3(0, 0, 0))) }
    @_alwaysEmitIntoClient public init(rotation: Rotation3D) { self.init(matrix: _spAffineTRS(simd_double3(1, 1, 1), rotation.quaternion.vector, simd_double3(0, 0, 0))) }
    @_alwaysEmitIntoClient public init(translation: Vector3D) { self.init(matrix: _spAffineTRS(simd_double3(1, 1, 1), simd_double4(0, 0, 0, 1), translation.vector)) }
    @_alwaysEmitIntoClient public static var identity: AffineTransform3D { AffineTransform3D(matrix: _spAffineIdentity()) }
    @_alwaysEmitIntoClient public var isIdentity: Bool { _spEq43(matrix, _spAffineIdentity()) }
    @_alwaysEmitIntoClient public var isTranslation: Bool { _spIsIdentity3(matrix.columns.0, matrix.columns.1, matrix.columns.2) }
    @_alwaysEmitIntoClient public var isUniform: Bool { _spIsUniform(matrix.columns.0, matrix.columns.1, matrix.columns.2, 7) }
    @_alwaysEmitIntoClient public var isRectilinear: Bool { _spIsRectilinear(matrix.columns.0, matrix.columns.1, matrix.columns.2) }
    @_alwaysEmitIntoClient public func concatenating(_ transform: AffineTransform3D) -> AffineTransform3D {
        AffineTransform3D(matrix: _spAffineMul(matrix, transform.matrix))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3D) -> AffineTransform3D { concatenating(AffineTransform3D(rotation: rotation)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatd) -> AffineTransform3D { rotated(by: _spRot(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3D) -> AffineTransform3D {
        AffineTransform3D(matrix: _spAffineScaleColumns(matrix, size.vector))
    }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Double) -> AffineTransform3D {
        AffineTransform3D(matrix: _spAffineScaleColumns(matrix, simd_double3(scale, scale, scale)))
    }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3D) -> AffineTransform3D { concatenating(AffineTransform3D(translation: vector)) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension AffineTransform3DFloat {
    @_alwaysEmitIntoClient public init(_ matrix: simd_float4x3) { self.init(matrix: matrix) }
    @_alwaysEmitIntoClient public init(truncating matrix: simd_float4x4) { self.init(matrix: _spTruncateF(matrix)) }
    @_alwaysEmitIntoClient public init(scale: Size3DFloat) { self.init(matrix: _spAffineTRSF(scale.vector, simd_float4(0, 0, 0, 1), simd_float3(0, 0, 0))) }
    @_alwaysEmitIntoClient public init(rotation: Rotation3DFloat) { self.init(matrix: _spAffineTRSF(simd_float3(1, 1, 1), rotation.quaternion.vector, simd_float3(0, 0, 0))) }
    @_alwaysEmitIntoClient public init(translation: Vector3DFloat) { self.init(matrix: _spAffineTRSF(simd_float3(1, 1, 1), simd_float4(0, 0, 0, 1), translation.vector)) }
    @_alwaysEmitIntoClient public static var identity: AffineTransform3DFloat { AffineTransform3DFloat(matrix: _spAffineIdentityF()) }
    @_alwaysEmitIntoClient public var isIdentity: Bool { _spEq43F(matrix, _spAffineIdentityF()) }
    @_alwaysEmitIntoClient public var isTranslation: Bool { _spIsIdentity3F(matrix.columns.0, matrix.columns.1, matrix.columns.2) }
    @_alwaysEmitIntoClient public var isUniform: Bool { _spIsUniformF(matrix.columns.0, matrix.columns.1, matrix.columns.2, 7) }
    @_alwaysEmitIntoClient public var isRectilinear: Bool { _spIsRectilinearF(matrix.columns.0, matrix.columns.1, matrix.columns.2) }
    @_alwaysEmitIntoClient public func concatenating(_ transform: AffineTransform3DFloat) -> AffineTransform3DFloat {
        AffineTransform3DFloat(matrix: _spAffineMulF(matrix, transform.matrix))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(rotation: rotation)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatf) -> AffineTransform3DFloat { rotated(by: _spRotF(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3DFloat) -> AffineTransform3DFloat {
        AffineTransform3DFloat(matrix: _spAffineScaleColumnsF(matrix, size.vector))
    }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Float) -> AffineTransform3DFloat {
        AffineTransform3DFloat(matrix: _spAffineScaleColumnsF(matrix, simd_float3(scale, scale, scale)))
    }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3DFloat) -> AffineTransform3DFloat { concatenating(AffineTransform3DFloat(translation: vector)) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D {
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  @inlinable public init?(projectiveTransform transform: Spatial.ProjectiveTransform3D) {
      self.init(transform.matrix)
  }
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  @inlinable public init?(_ matrix: simd.simd_double4x4) {
      guard let m = _spTruncateChecked(matrix) else { return nil }
      self.init(matrix: m)
  }
  @available(*, deprecated, renamed: "init(offset:)", message: "Use `Vector3D` variant.")
  @inlinable public init(translation: Spatial.Size3D) {
      self.init(translation: _spVector(translation.vector))
  }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.AffineTransform3D {
      return translated(by: _spVector(size.vector))
  }
  @available(*, deprecated, renamed: "translation")
  @inlinable public var offset: Spatial.Vector3D {
    get {
        return _spVector(matrix.columns.3)
    }
    set {
        matrix.columns.3 = newValue.vector
    }
  }
  @available(*, deprecated, message: "Use `AffineTransform3D.getter:inverse` instead.")
  @inlinable public func inverted() -> Spatial.AffineTransform3D? {
      return inverse
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init(matrix: simd.simd_float4x3) {
      self.init(matrix: __spConv43(matrix))
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init?(matrix: simd.simd_float4x4) {
      self.init(__spConv44(matrix))
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init?(matrix: simd.simd_double4x4) {
      self.init(matrix)
  }
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  @inlinable public init?(_ matrix: simd.simd_float4x4) {
      self.init(__spConv44(matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  @inlinable public init(_ matrix: simd.simd_double4x3) {
      self.init(matrix: __spConv43(matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  @inlinable public init(truncating matrix: simd.simd_double4x4) {
      self.init(matrix: _spTruncateF(__spConv44(matrix)))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D {
  @inlinable public init(_ matrix: simd.simd_float4x3) {
      self.init(matrix: __spConv43(matrix))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.AffineTransform3D {
  @inlinable public init(truncating matrix: simd.simd_float4x4) {
      self.init(matrix: _spTruncate(__spConv44(matrix)))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  @inlinable public var translation: Spatial.Vector3DFloat {
    get {
        return _spVectorF(matrix.columns.3)
    }
    set {
        matrix.columns.3 = newValue.vector
    }
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.AffineTransform3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear43F(matrix, other.matrix, tolerance)
  }
  @inlinable public init() {
      self.init(matrix: _spAffineIdentityF())
  }
  @inlinable public init(scale: Spatial.Size3DFloat = Size3DFloat(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3DFloat = .identity, translation: Spatial.Vector3DFloat = .zero) {
      self.init(matrix: _spAffineTRSF(scale.vector, rotation.quaternion.vector, translation.vector))
  }
  @inlinable public init(shear: Spatial.AxisWithFactorsFloat) {
      let p = __spShear(shear)
      let c = _spShearColumnsF(p.0, Float(p.1), Float(p.2))
      self.init(matrix: _spAffineMakeF(c.0, c.1, c.2, simd_float3(0, 0, 0)))
  }
  @inlinable public init(pose: Spatial.Pose3DFloat) {
      self.init(matrix: _spAffineTRSF(simd_float3(1, 1, 1), pose.rotation.quaternion.vector, pose.position.vector))
  }
  @inlinable public init(scaledPose: Spatial.ScaledPose3DFloat) {
      let s = scaledPose.scale
      self.init(matrix: _spAffineTRSF(simd_float3(s, s, s), scaledPose.rotation.quaternion.vector, scaledPose.position.vector))
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactorsFloat) -> Spatial.AffineTransform3DFloat {
      return self * AffineTransform3DFloat(shear: shear)
  }
  @usableFromInline
  internal func _shear(shearFunc: (Spatial.AffineTransform3DFloat, Spatial.Axis3D, Swift.Float, Swift.Float) -> Spatial.AffineTransform3DFloat, shear: Spatial.AxisWithFactors) -> Spatial.AffineTransform3DFloat {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), Float(p.1), Float(p.2))
  }
  @inlinable public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Spatial.AffineTransform3DFloat {
      return AffineTransform3DFloat(matrix: _spAffineScaleColumnsF(matrix, simd_float3(x, y, z)))
  }
  @inlinable public func isUniform(overDimensions: Spatial.Dimension3DSet) -> Swift.Bool {
      return _spIsUniformF(matrix.columns.0, matrix.columns.1, matrix.columns.2, UInt32(truncatingIfNeeded: overDimensions.rawValue))
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.AffineTransform3DFloat {
      return AffineTransform3DFloat(matrix: _spAffineScaleColumnsF(matrix, _spFlipScaleF(axis.rawValue)))
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public var rotation: Spatial.Rotation3DFloat? {
      return _spRotationOfF(matrix.columns.0, matrix.columns.1, matrix.columns.2).map { _spRotF($0) }
  }
  @inlinable public var inverse: Spatial.AffineTransform3DFloat? {
      return _spAffineInverseF(matrix).map { AffineTransform3DFloat(matrix: $0) }
  }
  public func changeBasis(from: Spatial.AffineTransform3DFloat = .identity, to: Spatial.AffineTransform3DFloat) -> Spatial.AffineTransform3DFloat? {
      guard let fromInverse = _spAffineInverseF(from.matrix) else { return nil }
      let m = _spAffineMulF(fromInverse, to.matrix)
      guard let mInverse = _spAffineInverseF(m) else { return nil }
      return AffineTransform3DFloat(matrix: _spAffineMulF(_spAffineMulF(mInverse, matrix), m))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3D {
  public init(_ transform: Spatial.AffineTransform3DFloat) {
      self.init(matrix: __spConv43(transform.matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  public init(_ transform: Spatial.AffineTransform3D) {
      self.init(matrix: __spConv43(transform.matrix))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D {
  @inlinable public var translation: Spatial.Vector3D {
    get {
        return _spVector(matrix.columns.3)
    }
    set {
        matrix.columns.3 = newValue.vector
    }
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.AffineTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear43(matrix, other.matrix, tolerance)
  }
  @inlinable public init() {
      self.init(matrix: _spAffineIdentity())
  }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public init(scale: Spatial.Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3D = .zero, translation: Spatial.Size3D) {
      self.init(matrix: _spAffineTRS(scale.vector, rotation.quaternion.vector, translation.vector))
  }
  @inlinable public init(scale: Spatial.Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3D = .zero, translation: Spatial.Vector3D = .zero) {
      self.init(matrix: _spAffineTRS(scale.vector, rotation.quaternion.vector, translation.vector))
  }
  @inlinable public init(shear: Spatial.AxisWithFactors) {
      let p = __spShear(shear)
      let c = _spShearColumns(p.0, Double(p.1), Double(p.2))
      self.init(matrix: _spAffineMake(c.0, c.1, c.2, simd_double3(0, 0, 0)))
  }
  @inlinable public init(pose: Spatial.Pose3D) {
      self.init(matrix: _spAffineTRS(simd_double3(1, 1, 1), pose.rotation.quaternion.vector, pose.position.vector))
  }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  @inlinable public init(scaledPose: Spatial.ScaledPose3D) {
      let s = scaledPose.scale
      self.init(matrix: _spAffineTRS(simd_double3(s, s, s), scaledPose.rotation.quaternion.vector, scaledPose.position.vector))
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.AffineTransform3D {
      return self * AffineTransform3D(shear: shear)
  }
  @inlinable public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Spatial.AffineTransform3D {
      return AffineTransform3D(matrix: _spAffineScaleColumns(matrix, simd_double3(x, y, z)))
  }
  @inlinable public func isUniform(overDimensions: Spatial.Dimension3DSet) -> Swift.Bool {
      return _spIsUniform(matrix.columns.0, matrix.columns.1, matrix.columns.2, UInt32(truncatingIfNeeded: overDimensions.rawValue))
  }
  @inlinable public func flipped(along axis: Spatial.Axis3D) -> Spatial.AffineTransform3D {
      return AffineTransform3D(matrix: _spAffineScaleColumns(matrix, _spFlipScale(axis.rawValue)))
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public var rotation: Spatial.Rotation3D? {
      return _spRotationOf(matrix.columns.0, matrix.columns.1, matrix.columns.2).map { _spRot($0) }
  }
  @inlinable public var inverse: Spatial.AffineTransform3D? {
      return _spAffineInverse(matrix).map { AffineTransform3D(matrix: $0) }
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  public var columns: (Spatial.Vector3DFloat, Spatial.Vector3DFloat, Spatial.Vector3DFloat, Spatial.Vector3DFloat) {
      return (_spVectorF(matrix.columns.0), _spVectorF(matrix.columns.1), _spVectorF(matrix.columns.2), _spVectorF(matrix.columns.3))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D : @unchecked Swift.Sendable {
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.AffineTransform3D {
  public func changeBasis(from: Spatial.AffineTransform3D = .identity, to: Spatial.AffineTransform3D) -> Spatial.AffineTransform3D? {
      guard let fromInverse = _spAffineInverse(from.matrix) else { return nil }
      let m = _spAffineMul(fromInverse, to.matrix)
      guard let mInverse = _spAffineInverse(m) else { return nil }
      return AffineTransform3D(matrix: _spAffineMul(_spAffineMul(mInverse, matrix), m))
  }
}

@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3D {
  @_alwaysEmitIntoClient public var columns: (Spatial.Vector3D, Spatial.Vector3D, Spatial.Vector3D, Spatial.Vector3D) {
      return (_spVector(matrix.columns.0), _spVector(matrix.columns.1), _spVector(matrix.columns.2), _spVector(matrix.columns.3))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.AffineTransform3D {
  @inlinable public static func * (lhs: Spatial.AffineTransform3D, rhs: Spatial.AffineTransform3D) -> Spatial.AffineTransform3D {
      return AffineTransform3D(matrix: _spAffineMul(lhs.matrix, rhs.matrix))
  }
  @inlinable public static func *= (lhs: inout Spatial.AffineTransform3D, rhs: Spatial.AffineTransform3D) {
      lhs = lhs * rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat {
  @inlinable public static func * (lhs: Spatial.AffineTransform3DFloat, rhs: Spatial.AffineTransform3DFloat) -> Spatial.AffineTransform3DFloat {
      return AffineTransform3DFloat(matrix: _spAffineMulF(lhs.matrix, rhs.matrix))
  }
  @inlinable public static func *= (lhs: inout Spatial.AffineTransform3DFloat, rhs: Spatial.AffineTransform3DFloat) {
      lhs = lhs * rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.AffineTransform3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.AffineTransform3DFloat, rhs: Spatial.AffineTransform3DFloat) -> Swift.Bool {
      return _spEq43F(lhs.matrix, rhs.matrix)
  }
}
