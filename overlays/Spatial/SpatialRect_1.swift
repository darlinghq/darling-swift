import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rect3D {
    @_alwaysEmitIntoClient public var min: Point3D { _spPoint(_spBoxLo(origin.vector, size.vector)) }
    @_alwaysEmitIntoClient public var max: Point3D { _spPoint(_spBoxHi(origin.vector, size.vector)) }
    @_alwaysEmitIntoClient public var center: Point3D { _spPoint(origin.vector + size.vector / 2) }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3D) -> Rect3D {
        _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spQAct(rotation.quaternion.vector, $0) }))
    }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatd) -> Rect3D { rotated(by: _spRot(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3D) -> Rect3D { _spRect(origin.vector * size.vector, self.size.vector * size.vector) }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Double) -> Rect3D { _spRect(origin.vector * scale, size.vector * scale) }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3D) -> Rect3D { _spRect(origin.vector + vector.vector, size.vector) }
    @_alwaysEmitIntoClient public func inset(by size: Size3D) -> Rect3D {
        let lo = _spBoxLo(origin.vector, self.size.vector), hi = _spBoxHi(origin.vector, self.size.vector)
        return _spRect(lo + size.vector, hi - lo - 2 * size.vector)
    }
    @_alwaysEmitIntoClient public func union(_ other: Rect3D) -> Rect3D {
        _spRectSpanning((pointwiseMin(_spBoxLo(origin.vector, size.vector), _spBoxLo(other.origin.vector, other.size.vector)),
                         pointwiseMax(_spBoxHi(origin.vector, size.vector), _spBoxHi(other.origin.vector, other.size.vector))))
    }
    @_alwaysEmitIntoClient public func contains(_ other: Rect3D) -> Bool {
        let lo = _spBoxLo(origin.vector, size.vector), hi = _spBoxHi(origin.vector, size.vector)
        return _spInBox(_spBoxLo(other.origin.vector, other.size.vector), lo, hi) && _spInBox(_spBoxHi(other.origin.vector, other.size.vector), lo, hi)
    }
    @_alwaysEmitIntoClient public func contains(point: Point3D) -> Bool {
        _spInBox(point.vector, _spBoxLo(origin.vector, size.vector), _spBoxHi(origin.vector, size.vector))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3D) -> Rect3D {
        _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spAffinePoint(transform.matrix, $0) }))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3D) -> Rect3D {
        _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spProjPoint(transform.matrix, $0) }))
    }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rect3DFloat {
    @_alwaysEmitIntoClient public var min: Point3DFloat { _spPointF(_spBoxLoF(origin.vector, size.vector)) }
    @_alwaysEmitIntoClient public var max: Point3DFloat { _spPointF(_spBoxHiF(origin.vector, size.vector)) }
    @_alwaysEmitIntoClient public var center: Point3DFloat { _spPointF(origin.vector + size.vector / 2) }
    @_alwaysEmitIntoClient public func rotated(by rotation: Rotation3DFloat) -> Rect3DFloat {
        _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spQActF(rotation.quaternion.vector, $0) }))
    }
    @_alwaysEmitIntoClient public func rotated(by quaternion: simd_quatf) -> Rect3DFloat { rotated(by: _spRotF(quaternion.vector)) }
    @_alwaysEmitIntoClient public func scaled(by size: Size3DFloat) -> Rect3DFloat { _spRectF(origin.vector * size.vector, self.size.vector * size.vector) }
    @_alwaysEmitIntoClient public func uniformlyScaled(by scale: Float) -> Rect3DFloat { _spRectF(origin.vector * scale, size.vector * scale) }
    @_alwaysEmitIntoClient public func translated(by vector: Vector3DFloat) -> Rect3DFloat { _spRectF(origin.vector + vector.vector, size.vector) }
    @_alwaysEmitIntoClient public func inset(by size: Size3DFloat) -> Rect3DFloat {
        let lo = _spBoxLoF(origin.vector, self.size.vector), hi = _spBoxHiF(origin.vector, self.size.vector)
        return _spRectF(lo + size.vector, hi - lo - 2 * size.vector)
    }
    @_alwaysEmitIntoClient public func union(_ other: Rect3DFloat) -> Rect3DFloat {
        _spRectSpanningF((pointwiseMin(_spBoxLoF(origin.vector, size.vector), _spBoxLoF(other.origin.vector, other.size.vector)),
                         pointwiseMax(_spBoxHiF(origin.vector, size.vector), _spBoxHiF(other.origin.vector, other.size.vector))))
    }
    @_alwaysEmitIntoClient public func contains(_ other: Rect3DFloat) -> Bool {
        let lo = _spBoxLoF(origin.vector, size.vector), hi = _spBoxHiF(origin.vector, size.vector)
        return _spInBoxF(_spBoxLoF(other.origin.vector, other.size.vector), lo, hi) && _spInBoxF(_spBoxHiF(other.origin.vector, other.size.vector), lo, hi)
    }
    @_alwaysEmitIntoClient public func contains(point: Point3DFloat) -> Bool {
        _spInBoxF(point.vector, _spBoxLoF(origin.vector, size.vector), _spBoxHiF(origin.vector, size.vector))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: AffineTransform3DFloat) -> Rect3DFloat {
        _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spAffinePointF(transform.matrix, $0) }))
    }
    @_alwaysEmitIntoClient public func applying(_ transform: ProjectiveTransform3DFloat) -> Rect3DFloat {
        _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spProjPointF(transform.matrix, $0) }))
    }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat {
  public init(origin: simd.simd_float3 = .zero, size: simd.simd_float3) {
      self = _spRectF(origin, size)
  }
  public init(origin: Spatial.Vector3DFloat = .zero, size: Spatial.Vector3DFloat) {
      self = _spRectF(origin.vector, size.vector)
  }
  public init(center: simd.simd_float3 = .zero, size: simd.simd_float3) {
      self = _spRectF(center - size / 2, size)
  }
  public init(center: Spatial.Vector3DFloat = .zero, size: Spatial.Vector3DFloat) {
      self = _spRectF(center.vector - size.vector / 2, size.vector)
  }
  public init(points: [Spatial.Point3DFloat]) {
      self = _spRectSpanningF(_spBoundsF(points.map { $0.vector }))
  }
  public var cornerPoints: [Spatial.Point3DFloat] {
      return _spCornersF(origin.vector, size.vector).map { _spPointF($0) }
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat {
  @inlinable public init(origin: simd.simd_double3 = .zero, size: simd.simd_double3) {
      self = _spRectF(simd_float3(origin), simd_float3(size))
  }
  @inlinable public init(center: simd.simd_double3 = .zero, size: simd.simd_double3) {
      self = _spRectF(simd_float3(center) - simd_float3(size) / 2, simd_float3(size))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  public init(origin: simd.simd_double3 = .zero, size: simd.simd_double3) {
      self = _spRect(origin, size)
  }
  public init(origin: Spatial.Vector3D = .zero, size: Spatial.Vector3D) {
      self = _spRect(origin.vector, size.vector)
  }
  public init(center: simd.simd_double3 = .zero, size: simd.simd_double3) {
      self = _spRect(center - size / 2, size)
  }
  public init(center: Spatial.Vector3D = .zero, size: Spatial.Vector3D) {
      self = _spRect(center.vector - size.vector / 2, size.vector)
  }
  public init(points: [Spatial.Point3D]) {
      self = _spRectSpanning(_spBounds(points.map { $0.vector }))
  }
  public var cornerPoints: [Spatial.Point3D] {
      return _spCorners(origin.vector, size.vector).map { _spPoint($0) }
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public init(origin: simd.simd_float3 = .zero, size: simd.simd_float3) {
      self = _spRect(simd_double3(origin), simd_double3(size))
  }
  @inlinable public init(center: simd.simd_float3 = .zero, size: simd.simd_float3) {
      self = _spRect(simd_double3(center) - simd_double3(size) / 2, simd_double3(size))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3D {
  public init(_ rect: Spatial.Rect3DFloat) {
      self = _spRect(simd_double3(rect.origin.vector), simd_double3(rect.size.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat {
  public init(_ rect: Spatial.Rect3D) {
      self = _spRectF(simd_float3(rect.origin.vector), simd_float3(rect.size.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @available(*, deprecated, renamed: "contains(anyOf:)")
  @inlinable public func containsAny(of points: [Spatial.Point3D]) -> Swift.Bool {
      return contains(anyOf: points)
  }
  @available(*, deprecated, message: "This function is deprecated")
  @inlinable public func distance(to other: Spatial.Rect3D) -> Swift.Double {
      return _spLength(other.origin.vector - origin.vector)
  }
  @available(*, deprecated, message: "This function is deprecated")
  @inlinable public func rotation(to other: Spatial.Rect3D) -> Spatial.Rotation3D {
      return _spRot(_spQBetween(origin.vector, other.origin.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  @inlinable public func translated(by size: Spatial.Size3D) -> Spatial.Rect3D {
      return _spRect(origin.vector + size.vector, self.size.vector)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rect3D {
  @available(*, deprecated, message: "Use `Rect3D.min.x`.")
  public var minX: Swift.Double {
      return _spBoxLo(origin.vector, size.vector).x
  }
  @available(*, deprecated, message: "Use `Rect3D.min.y`.")
  public var minY: Swift.Double {
      return _spBoxLo(origin.vector, size.vector).y
  }
  @available(*, deprecated, message: "Use `Rect3D.min.z`.")
  public var minZ: Swift.Double {
      return _spBoxLo(origin.vector, size.vector).z
  }
  @available(*, deprecated, message: "Use `Rect3D.center.x`.")
  public var midX: Swift.Double {
      return origin.x + size.width / 2
  }
  @available(*, deprecated, message: "Use `Rect3D.center.y`.")
  public var midY: Swift.Double {
      return origin.y + size.height / 2
  }
  @available(*, deprecated, message: "Use `Rect3D.center.z`.")
  public var midZ: Swift.Double {
      return origin.z + size.depth / 2
  }
  @available(*, deprecated, message: "Use `Rect3D.max.x`.")
  public var maxX: Swift.Double {
      return _spBoxHi(origin.vector, size.vector).x
  }
  @available(*, deprecated, message: "Use `Rect3D.max.y`.")
  public var maxY: Swift.Double {
      return _spBoxHi(origin.vector, size.vector).y
  }
  @available(*, deprecated, message: "Use `Rect3D.max.z`.")
  public var maxZ: Swift.Double {
      return _spBoxHi(origin.vector, size.vector).z
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat : @unchecked Swift.Sendable {
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rect3DFloat {
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3DFloat) -> Spatial.Rect3DFloat {
      // Bounding box of the transformed corners, only exact for axis-permuting transforms; otherwise the null rect.
      guard transform.isRectilinear else { let n = _spRectNullVectorsF(); return _spRectF(n.0, n.1) }
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).unapplying(transform).vector }))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3DFloat) -> Spatial.Rect3DFloat {
      // Bounding box of the transformed corners, only exact for axis-permuting transforms; otherwise the null rect.
      guard transform.isRectilinear else { let n = _spRectNullVectorsF(); return _spRectF(n.0, n.1) }
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).unapplying(transform).vector }))
  }
  public func applying(_ pose: Spatial.Pose3DFloat) -> Spatial.Rect3DFloat {
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).applying(pose).vector }))
  }
  public func unapplying(_ pose: Spatial.Pose3DFloat) -> Spatial.Rect3DFloat {
      // Bounding box of the transformed corners, only exact when the rotation is the identity; otherwise the null rect.
      guard abs(_spQAngleF(pose.rotation.quaternion.vector)) <= Float.ulpOfOne.squareRoot() else { let n = _spRectNullVectorsF(); return _spRectF(n.0, n.1) }
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).unapplying(pose).vector }))
  }
  public func applying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Rect3DFloat {
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).applying(scaledPose).vector }))
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3DFloat) -> Spatial.Rect3DFloat {
      // Bounding box of the transformed corners, only exact when the rotation is the identity; otherwise the null rect.
      guard abs(_spQAngleF(scaledPose.rotation.quaternion.vector)) <= Float.ulpOfOne.squareRoot() else { let n = _spRectNullVectorsF(); return _spRectF(n.0, n.1) }
      return _spRectSpanningF(_spBoundsF(_spCornersF(origin.vector, size.vector).map { _spPointF($0).unapplying(scaledPose).vector }))
  }
  @inlinable public func scaledBy(x: Swift.Float = 1, y: Swift.Float = 1, z: Swift.Float = 1) -> Spatial.Rect3DFloat {
      let s = simd_float3(x, y, z)
      return _spRectF(origin.vector * s, size.vector * s)
  }
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Rect3DFloat {
      let p = __spShear(shear)
      return _spRectF(_spShearF(origin.vector, p.0, Float(p.1), Float(p.2)), _spShearF(size.vector, p.0, Float(p.1), Float(p.2)))
  }
  @usableFromInline
  internal func _shear(shearFunc: (Spatial.Rect3DFloat, Spatial.Axis3D, Swift.Float, Swift.Float) -> Spatial.Rect3DFloat, shear: Spatial.AxisWithFactors) -> Spatial.Rect3DFloat {
      let p = __spShear(shear)
      return shearFunc(self, Axis3D(rawValue: p.0), Float(p.1), Float(p.2))
  }
  @inlinable public func contains(anyOf points: [Spatial.Point3DFloat]) -> Swift.Bool {
      let lo = _spBoxLoF(origin.vector, size.vector), hi = _spBoxHiF(origin.vector, size.vector)
      return points.contains { _spInBoxF($0.vector, lo, hi) }
  }
  @inlinable public mutating func formInset(by dXYZ: Spatial.Size3DFloat) {
      self = inset(by: dXYZ)
  }
  @inlinable public func intersection(_ other: Spatial.Rect3DFloat) -> Spatial.Rect3DFloat? {
      let lo = pointwiseMax(_spBoxLoF(origin.vector, size.vector), _spBoxLoF(other.origin.vector, other.size.vector))
      let hi = pointwiseMin(_spBoxHiF(origin.vector, size.vector), _spBoxHiF(other.origin.vector, other.size.vector))
      guard hi.x >= lo.x, hi.y >= lo.y, hi.z >= lo.z else { return nil }
      return _spRectF(lo, hi - lo)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D : @unchecked Swift.Sendable {
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public func unapplying(_ transform: Spatial.AffineTransform3D) -> Spatial.Rect3D {
      // Bounding box of the transformed corners, only exact for axis-permuting transforms; otherwise the null rect.
      guard transform.isRectilinear else { let n = _spRectNullVectors(); return _spRect(n.0, n.1) }
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).unapplying(transform).vector }))
  }
  @inlinable public func unapplying(_ transform: Spatial.ProjectiveTransform3D) -> Spatial.Rect3D {
      // Bounding box of the transformed corners, only exact for axis-permuting transforms; otherwise the null rect.
      guard transform.isRectilinear else { let n = _spRectNullVectors(); return _spRect(n.0, n.1) }
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).unapplying(transform).vector }))
  }
  public func applying(_ pose: Spatial.Pose3D) -> Spatial.Rect3D {
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).applying(pose).vector }))
  }
  public func unapplying(_ pose: Spatial.Pose3D) -> Spatial.Rect3D {
      // Bounding box of the transformed corners, only exact when the rotation is the identity; otherwise the null rect.
      guard abs(_spQAngle(pose.rotation.quaternion.vector)) <= Double.ulpOfOne.squareRoot() else { let n = _spRectNullVectors(); return _spRect(n.0, n.1) }
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).unapplying(pose).vector }))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rect3D {
  public func applying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Rect3D {
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).applying(scaledPose).vector }))
  }
  public func unapplying(_ scaledPose: Spatial.ScaledPose3D) -> Spatial.Rect3D {
      // Bounding box of the transformed corners, only exact when the rotation is the identity; otherwise the null rect.
      guard abs(_spQAngle(scaledPose.rotation.quaternion.vector)) <= Double.ulpOfOne.squareRoot() else { let n = _spRectNullVectors(); return _spRect(n.0, n.1) }
      return _spRectSpanning(_spBounds(_spCorners(origin.vector, size.vector).map { _spPoint($0).unapplying(scaledPose).vector }))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public func scaledBy(x: Swift.Double = 1, y: Swift.Double = 1, z: Swift.Double = 1) -> Spatial.Rect3D {
      let s = simd_double3(x, y, z)
      return _spRect(origin.vector * s, size.vector * s)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rect3D {
  @inlinable public func sheared(_ shear: Spatial.AxisWithFactors) -> Spatial.Rect3D {
      let p = __spShear(shear)
      return _spRect(_spShear(origin.vector, p.0, Double(p.1), Double(p.2)), _spShear(size.vector, p.0, Double(p.1), Double(p.2)))
  }
}
