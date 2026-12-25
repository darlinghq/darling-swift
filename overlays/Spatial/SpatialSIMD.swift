import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd_double4x4 {
    @_alwaysEmitIntoClient public init(_ pose: Pose3D) { self = pose.matrix }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd_float4x4 {
    @_alwaysEmitIntoClient public init(_ pose: Pose3DFloat) { self = pose.matrix }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  @inlinable public init(rotationAxis: Spatial.RotationAxis3D) {
      self.init(Float(rotationAxis.x), Float(rotationAxis.y), Float(rotationAxis.z))
  }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  @inlinable public init(point: Spatial.Point3D) {
      self.init(Float(point.x), Float(point.y), Float(point.z))
  }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  @inlinable public init(vector: Spatial.Vector3D) {
      self.init(Float(vector.x), Float(vector.y), Float(vector.z))
  }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  @inlinable public init(size: Spatial.Size3D) {
      self.init(Float(size.width), Float(size.height), Float(size.depth))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_quatf {
  @available(*, deprecated, renamed: "simd_quatf.init(_:)")
  @inlinable public init(rotation: Spatial.Rotation3D) {
      self.init(vector: SIMD4<Float>(rotation.quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x3 {
  @available(*, deprecated, renamed: "simd_float4x3.init(_:)")
  @inlinable public init(affineTransform: Spatial.AffineTransform3D) {
      self = __spConv43(affineTransform.matrix)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x4 {
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  @inlinable public init(projectiveTransform: Spatial.ProjectiveTransform3D) {
      self = __spConv44(projectiveTransform.matrix)
  }
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  @inlinable public init(affineTransform: Spatial.AffineTransform3D) {
      self = __spConv44(_spAffineTo44(affineTransform.matrix))
  }
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  @inlinable public init(pose: Spatial.Pose3D) {
      self = __spConv44(pose.matrix)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD4 where Scalar == Swift.Float {
  public init(_ point: Spatial.Point3DFloat) {
      self.init(point.x, point.y, point.z, 1)
  }
  public init(_ vector: Spatial.Vector3DFloat) {
      self.init(vector.x, vector.y, vector.z, 0)
  }
  public init(_ size: Spatial.Size3DFloat) {
      self.init(size.width, size.height, size.depth, 0)
  }
  public init(_ point: Spatial.SphericalCoordinates3DFloat) {
      self.init(point.radius, point.inclination.radians, point.azimuth.radians, 1)
  }
  public init(_ point: Spatial.Rotation3DFloat) {
      self = point.quaternion.vector
  }
  public init(_ point: Spatial.RotationAxis3DFloat) {
      self.init(point.x, point.y, point.z, 0)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD4 where Scalar == Swift.Double {
  public init(_ point: Spatial.Point3D) {
      self.init(point.x, point.y, point.z, 1)
  }
  public init(_ vector: Spatial.Vector3D) {
      self.init(vector.x, vector.y, vector.z, 0)
  }
  public init(_ size: Spatial.Size3D) {
      self.init(size.width, size.height, size.depth, 0)
  }
  public init(_ point: Spatial.SphericalCoordinates3D) {
      self.init(point.radius, point.inclination.radians, point.azimuth.radians, 1)
  }
  public init(_ point: Spatial.Rotation3D) {
      self = point.quaternion.vector
  }
  public init(_ point: Spatial.RotationAxis3D) {
      self.init(point.x, point.y, point.z, 0)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  @inlinable public init(_ rotationAxis: Spatial.RotationAxis3DFloat) {
      self.init(Double(rotationAxis.x), Double(rotationAxis.y), Double(rotationAxis.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_quatd {
  @inlinable public init(_ rotation: Spatial.Rotation3DFloat) {
      self.init(vector: SIMD4<Double>(rotation.quaternion.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  @inlinable public init(_ point: Spatial.Point3DFloat) {
      self.init(Double(point.x), Double(point.y), Double(point.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  @inlinable public init(_ vector: Spatial.Vector3DFloat) {
      self.init(Double(vector.x), Double(vector.y), Double(vector.z))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Swift.SIMD3 where Scalar == Swift.Double {
  @inlinable public init(_ size: Spatial.Size3DFloat) {
      self.init(Double(size.width), Double(size.height), Double(size.depth))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_double4x3 {
  @inlinable public init(_ affineTransform: Spatial.AffineTransform3DFloat) {
      self = __spConv43(affineTransform.matrix)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension simd.simd_double4x4 {
  @inlinable public init(_ projectiveTransform: Spatial.ProjectiveTransform3DFloat) {
      self = __spConv44(projectiveTransform.matrix)
  }
  @inlinable public init(_ affineTransform: Spatial.AffineTransform3DFloat) {
      self = __spConv44(_spAffineTo44F(affineTransform.matrix))
  }
  @inlinable public init(_ pose: Spatial.Pose3DFloat) {
      self = __spConv44(pose.matrix)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @inlinable public init(_ rotationAxis: Spatial.RotationAxis3D) {
      self.init(Float(rotationAxis.x), Float(rotationAxis.y), Float(rotationAxis.z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_quatf {
  @inlinable public init(_ rotation: Spatial.Rotation3D) {
      self.init(vector: SIMD4<Float>(rotation.quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @inlinable public init(_ point: Spatial.Point3D) {
      self.init(Float(point.x), Float(point.y), Float(point.z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @inlinable public init(_ vector: Spatial.Vector3D) {
      self.init(Float(vector.x), Float(vector.y), Float(vector.z))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @inlinable public init(_ size: Spatial.Size3D) {
      self.init(Float(size.width), Float(size.height), Float(size.depth))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x3 {
  @inlinable public init(_ affineTransform: Spatial.AffineTransform3D) {
      self = __spConv43(affineTransform.matrix)
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x4 {
  @inlinable public init(_ projectiveTransform: Spatial.ProjectiveTransform3D) {
      self = __spConv44(projectiveTransform.matrix)
  }
  @inlinable public init(_ affineTransform: Spatial.AffineTransform3D) {
      self = __spConv44(_spAffineTo44(affineTransform.matrix))
  }
  @inlinable public init(_ pose: Spatial.Pose3D) {
      self = __spConv44(pose.matrix)
  }
}
