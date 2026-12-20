import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
    @_alwaysEmitIntoClient public init(_ matrix: simd_double4x4) { self.init(matrix: matrix) }
    @_alwaysEmitIntoClient public init(scale: Size3D) { self.init(matrix: _spAffineTo44(_spAffineTRS(scale.vector, simd_double4(0, 0, 0, 1), simd_double3(0, 0, 0)))) }
    @_alwaysEmitIntoClient public init(rotation: Rotation3D) { self.init(matrix: _spAffineTo44(_spAffineTRS(simd_double3(1, 1, 1), rotation.quaternion.vector, simd_double3(0, 0, 0)))) }
    @_alwaysEmitIntoClient public init(translation: Vector3D) { self.init(matrix: _spAffineTo44(_spAffineTRS(simd_double3(1, 1, 1), simd_double4(0, 0, 0, 1), translation.vector))) }
    @_alwaysEmitIntoClient public static var identity: ProjectiveTransform3D { ProjectiveTransform3D(matrix: _spIdentity44()) }
    @_alwaysEmitIntoClient public var isIdentity: Bool { _spEq44(matrix, _spIdentity44()) }
    @_alwaysEmitIntoClient public var isTranslation: Bool {
        let u = _spUpper(matrix), c = matrix.columns
        return _spIsIdentity3(u.0, u.1, u.2) && c.0.w == 0 && c.1.w == 0 && c.2.w == 0 && c.3.w == 1
    }
    @_alwaysEmitIntoClient public var isUniform: Bool {
        let u = _spUpper(matrix)
        return _spIsUniform(u.0, u.1, u.2, 7)
    }
    @_alwaysEmitIntoClient public var isRectilinear: Bool {
        let u = _spUpper(matrix)
        return _spIsRectilinear(u.0, u.1, u.2)
    }
    @_alwaysEmitIntoClient public func concatenating(_ transform: ProjectiveTransform3D) -> ProjectiveTransform3D {
        ProjectiveTransform3D(matrix: _spMul44(matrix, transform.matrix))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(rotation: rotation)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatd) -> ProjectiveTransform3D { rotated(by: _spRot(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3D) -> ProjectiveTransform3D {
        ProjectiveTransform3D(matrix: _spScaleColumns44(matrix, size.vector))
    }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Double) -> ProjectiveTransform3D {
        ProjectiveTransform3D(matrix: _spScaleColumns44(matrix, simd_double3(scale, scale, scale)))
    }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3D) -> ProjectiveTransform3D { concatenating(ProjectiveTransform3D(translation: vector)) }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
    @_alwaysEmitIntoClient public init(_ matrix: simd_float4x4) { self.init(matrix: matrix) }
    @_alwaysEmitIntoClient public init(scale: Size3DFloat) { self.init(matrix: _spAffineTo44F(_spAffineTRSF(scale.vector, simd_float4(0, 0, 0, 1), simd_float3(0, 0, 0)))) }
    @_alwaysEmitIntoClient public init(rotation: Rotation3DFloat) { self.init(matrix: _spAffineTo44F(_spAffineTRSF(simd_float3(1, 1, 1), rotation.quaternion.vector, simd_float3(0, 0, 0)))) }
    @_alwaysEmitIntoClient public init(translation: Vector3DFloat) { self.init(matrix: _spAffineTo44F(_spAffineTRSF(simd_float3(1, 1, 1), simd_float4(0, 0, 0, 1), translation.vector))) }
    @_alwaysEmitIntoClient public static var identity: ProjectiveTransform3DFloat { ProjectiveTransform3DFloat(matrix: _spIdentity44F()) }
    @_alwaysEmitIntoClient public var isIdentity: Bool { _spEq44F(matrix, _spIdentity44F()) }
    @_alwaysEmitIntoClient public var isTranslation: Bool {
        let u = _spUpperF(matrix), c = matrix.columns
        return _spIsIdentity3F(u.0, u.1, u.2) && c.0.w == 0 && c.1.w == 0 && c.2.w == 0 && c.3.w == 1
    }
    @_alwaysEmitIntoClient public var isUniform: Bool {
        let u = _spUpperF(matrix)
        return _spIsUniformF(u.0, u.1, u.2, 7)
    }
    @_alwaysEmitIntoClient public var isRectilinear: Bool {
        let u = _spUpperF(matrix)
        return _spIsRectilinearF(u.0, u.1, u.2)
    }
    @_alwaysEmitIntoClient public func concatenating(_ transform: ProjectiveTransform3DFloat) -> ProjectiveTransform3DFloat {
        ProjectiveTransform3DFloat(matrix: _spMul44F(matrix, transform.matrix))
    }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(rotation: rotation)) }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatf) -> ProjectiveTransform3DFloat { rotated(by: _spRotF(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3DFloat) -> ProjectiveTransform3DFloat {
        ProjectiveTransform3DFloat(matrix: _spScaleColumns44F(matrix, size.vector))
    }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Float) -> ProjectiveTransform3DFloat {
        ProjectiveTransform3DFloat(matrix: _spScaleColumns44F(matrix, simd_float3(scale, scale, scale)))
    }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3DFloat) -> ProjectiveTransform3DFloat { concatenating(ProjectiveTransform3DFloat(translation: vector)) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.ProjectiveTransform3D {
  @available(*, deprecated, renamed: "init(offset:)", message: "Use `Vector3D` variant.")
  @inlinable public init(translation: Spatial.Size3D) {
      self.init(translation: _spVector(translation.vector))
  }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.ProjectiveTransform3D {
      return translated(by: _spVector(size.vector))
  }
  @available(*, deprecated, renamed: "translation")
  @inlinable public var offset: Spatial.Vector3D {
    get {
        return _spVector(_spImag(matrix.columns.3))
    }
    set {
        matrix.columns.3 = simd_double4(newValue.x, newValue.y, newValue.z, matrix.columns.3.w)
    }
  }
  @available(*, deprecated, message: "Use `ProjectiveTransform3D.getter:inverse` instead.")
  @inlinable public func inverted() -> Spatial.ProjectiveTransform3D? {
      return inverse
  }
  @available(*, deprecated, renamed: "init(_:)")
  @inlinable public init(matrix: simd.simd_float4x4) {
      self.init(matrix: __spConv44(matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat {
  @inlinable public var translation: Spatial.Vector3DFloat {
    get {
        return _spVectorF(_spImagF(matrix.columns.3))
    }
    set {
        matrix.columns.3 = simd_float4(newValue.x, newValue.y, newValue.z, matrix.columns.3.w)
    }
  }
  @inlinable public init() {
      self.init(matrix: _spIdentity44F())
  }
  @inlinable public init(scale: Spatial.Size3DFloat = Size3DFloat(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3DFloat = .identity, translation: Spatial.Vector3DFloat = .zero) {
      self.init(matrix: _spAffineTo44F(_spAffineTRSF(scale.vector, rotation.quaternion.vector, translation.vector)))
  }
  @inlinable public init(pose: Spatial.Pose3DFloat) {
      self.init(matrix: _spPoseMatrixF(pose.position.vector, pose.rotation.quaternion.vector, 1))
  }
  @inlinable public init(scaledPose: Spatial.ScaledPose3DFloat) {
      self.init(matrix: _spPoseMatrixF(scaledPose.position.vector, scaledPose.rotation.quaternion.vector, scaledPose.scale))
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.ProjectiveTransform3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear44F(matrix, other.matrix, tolerance)
  }
  public func flipped(along axis: Spatial.Axis3D) -> Spatial.ProjectiveTransform3DFloat {
      return ProjectiveTransform3DFloat(matrix: _spScaleColumns44F(matrix, _spFlipScaleF(axis.rawValue)))
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public func scaledBy(x: Swift.Float, y: Swift.Float, z: Swift.Float) -> Spatial.ProjectiveTransform3DFloat {
      return ProjectiveTransform3DFloat(matrix: _spScaleColumns44F(matrix, simd_float3(x, y, z)))
  }
  @inlinable public func isUniform(overDimensions: Spatial.Dimension3DSet) -> Swift.Bool {
      let u = _spUpperF(matrix)
      return _spIsUniformF(u.0, u.1, u.2, UInt32(truncatingIfNeeded: overDimensions.rawValue))
  }
  @inlinable public init(shear: Spatial.AxisWithFactorsFloat) {
      let p = __spShear(shear)
      let c = _spShearColumnsF(p.0, Float(p.1), Float(p.2))
      self.init(matrix: _spAffineTo44F(_spAffineMakeF(c.0, c.1, c.2, simd_float3(0, 0, 0))))
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactorsFloat) -> Spatial.ProjectiveTransform3DFloat {
      return self * ProjectiveTransform3DFloat(shear: shear)
  }
  @inlinable public var rotation: Spatial.Rotation3DFloat? {
      let u = _spUpperF(matrix)
      return _spRotationOfF(u.0, u.1, u.2).map { _spRotF($0) }
  }
  @inlinable public var inverse: Spatial.ProjectiveTransform3DFloat? {
      return _spInverse44F(matrix).map { ProjectiveTransform3DFloat(matrix: $0) }
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat {
  @inlinable public init(_ matrix: simd.simd_double4x4) {
      self.init(matrix: __spConv44(matrix))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.ProjectiveTransform3D {
  @inlinable public var translation: Spatial.Vector3D {
    get {
        return _spVector(_spImag(matrix.columns.3))
    }
    set {
        matrix.columns.3 = simd_double4(newValue.x, newValue.y, newValue.z, matrix.columns.3.w)
    }
  }
  @inlinable public init() {
      self.init(matrix: _spIdentity44())
  }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public init(scale: Spatial.Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3D = .zero, translation: Spatial.Size3D) {
      self.init(matrix: _spAffineTo44(_spAffineTRS(scale.vector, rotation.quaternion.vector, translation.vector)))
  }
  @inlinable public init(scale: Spatial.Size3D = Size3D(width: 1.0, height: 1, depth: 1), rotation: Spatial.Rotation3D = .zero, translation: Spatial.Vector3D = .zero) {
      self.init(matrix: _spAffineTo44(_spAffineTRS(scale.vector, rotation.quaternion.vector, translation.vector)))
  }
  @inlinable public init(pose: Spatial.Pose3D) {
      self.init(matrix: _spPoseMatrix(pose.position.vector, pose.rotation.quaternion.vector, 1))
  }
  @available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
  @inlinable public init(scaledPose: Spatial.ScaledPose3D) {
      self.init(matrix: _spPoseMatrix(scaledPose.position.vector, scaledPose.rotation.quaternion.vector, scaledPose.scale))
  }
  @inlinable public func isApproximatelyEqual(to other: Spatial.ProjectiveTransform3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      return _spNear44(matrix, other.matrix, tolerance)
  }
  public func flipped(along axis: Spatial.Axis3D) -> Spatial.ProjectiveTransform3D {
      return ProjectiveTransform3D(matrix: _spScaleColumns44(matrix, _spFlipScale(axis.rawValue)))
  }
  public mutating func flip(along axis: Spatial.Axis3D) {
      self = flipped(along: axis)
  }
  @inlinable public func scaledBy(x: Swift.Double, y: Swift.Double, z: Swift.Double) -> Spatial.ProjectiveTransform3D {
      return ProjectiveTransform3D(matrix: _spScaleColumns44(matrix, simd_double3(x, y, z)))
  }
  @inlinable public func isUniform(overDimensions: Spatial.Dimension3DSet) -> Swift.Bool {
      let u = _spUpper(matrix)
      return _spIsUniform(u.0, u.1, u.2, UInt32(truncatingIfNeeded: overDimensions.rawValue))
  }
  @inlinable public init(shear: Spatial.AxisWithFactors) {
      let p = __spShear(shear)
      let c = _spShearColumns(p.0, Double(p.1), Double(p.2))
      self.init(matrix: _spAffineTo44(_spAffineMake(c.0, c.1, c.2, simd_double3(0, 0, 0))))
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.ProjectiveTransform3D {
      return self * ProjectiveTransform3D(shear: shear)
  }
  @inlinable public var rotation: Spatial.Rotation3D? {
      let u = _spUpper(matrix)
      return _spRotationOf(u.0, u.1, u.2).map { _spRot($0) }
  }
  @available(*, deprecated, renamed: "scaleComponent")
  @inlinable public var scale: Spatial.Size3D? {
      let s = scaleComponent
      return s.isFinite ? s : nil
  }
  @inlinable public var inverse: Spatial.ProjectiveTransform3D? {
      return _spInverse44(matrix).map { ProjectiveTransform3D(matrix: $0) }
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.ProjectiveTransform3D {
  @inlinable public init(_ matrix: simd.simd_float4x4) {
      self.init(matrix: __spConv44(matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3D {
  public init(_ transform: Spatial.ProjectiveTransform3DFloat) {
      self.init(matrix: __spConv44(transform.matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat {
  public init(_ transform: Spatial.ProjectiveTransform3D) {
      self.init(matrix: __spConv44(transform.matrix))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat {
  @inlinable public var scaleComponent: Spatial.Size3DFloat {
      let u = _spUpperF(matrix)
      return _spSizeF(_spScaleComponentF(u.0, u.1, u.2))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.ProjectiveTransform3D : @unchecked Swift.Sendable {
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.ProjectiveTransform3D {
  @inlinable public var scaleComponent: Spatial.Size3D {
      let u = _spUpper(matrix)
      return _spSize(_spScaleComponent(u.0, u.1, u.2))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.ProjectiveTransform3D {
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3D, rhs: Spatial.ProjectiveTransform3D) -> Spatial.ProjectiveTransform3D {
      return ProjectiveTransform3D(matrix: _spMul44(lhs.matrix, rhs.matrix))
  }
  @inlinable public static func *= (lhs: inout Spatial.ProjectiveTransform3D, rhs: Spatial.ProjectiveTransform3D) {
      lhs = lhs * rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat {
  @inlinable public static func * (lhs: Spatial.ProjectiveTransform3DFloat, rhs: Spatial.ProjectiveTransform3DFloat) -> Spatial.ProjectiveTransform3DFloat {
      return ProjectiveTransform3DFloat(matrix: _spMul44F(lhs.matrix, rhs.matrix))
  }
  @inlinable public static func *= (lhs: inout Spatial.ProjectiveTransform3DFloat, rhs: Spatial.ProjectiveTransform3DFloat) {
      lhs = lhs * rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat : Swift.Equatable {
  @inlinable public static func == (lhs: Spatial.ProjectiveTransform3DFloat, rhs: Spatial.ProjectiveTransform3DFloat) -> Swift.Bool {
      return _spEq44F(lhs.matrix, rhs.matrix)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.ProjectiveTransform3DFloat : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
      for c in [matrix.columns.0, matrix.columns.1, matrix.columns.2, matrix.columns.3] {
          hasher.combine(c.x)
          hasher.combine(c.y)
          hasher.combine(c.z)
          hasher.combine(c.w)
      }
  }
  public var hashValue: Swift.Int {
      return _hashValue(for: self)
  }
}
