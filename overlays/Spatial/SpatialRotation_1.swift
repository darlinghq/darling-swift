import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
    @_alwaysEmitIntoClient public init(eulerAngles: EulerAngles) {
        self = _spRot(_spQEuler(eulerAngles.angles, eulerAngles.order.rawValue))
    }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Rotation3DFloat {
    @_alwaysEmitIntoClient public init(eulerAngles: EulerAnglesFloat) {
        self = _spRotF(_spQEulerF(eulerAngles.angles, eulerAngles.order.rawValue))
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Rotation3D {
    @_alwaysEmitIntoClient public init(forward: Vector3D, up: Vector3D) { self = _spRot(_spLookAt(forward.vector, up.vector)) }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D {
  @available(*, deprecated, renamed: "Rotation3D.init(angle:axis:)")
  public init(axis: Spatial.RotationAxis3D, angle: Spatial.Angle2D) {
      self = _spRot(_spQAxisAngle(axis.vector, angle.radians))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatf) {
      self = _spRot(simd_double4(quaternion.vector))
  }
  @available(*, deprecated, renamed: "Rotation3D.init()")
  public init(quaternion: simd.simd_quatd) {
      self = _spRot(quaternion.vector)
  }
  @available(*, deprecated, renamed: "Rotation3D.init(position:target:up:)")
  public init(eye: Spatial.Point3D, target: Spatial.Point3D, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self.init(position: eye, target: target, up: up)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.EulerAngles {
  @available(*, deprecated, renamed: "init(x:y:z:order:)")
  public init(_ x: Spatial.Angle2D, _ y: Spatial.Angle2D, _ z: Spatial.Angle2D, order: Spatial.EulerAngles.Order) {
      self.init(x: x, y: y, z: z, order: order)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat {
  public init(_ source: simd.simd_packed_float4) {
      self = _spRotF(source)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3D {
  public init(_ source: simd.simd_packed_double4) {
      self = _spRot(source)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat {
  @inlinable public init(_ quaternion: simd.simd_quatd) {
      self = _spRotF(simd_float4(quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D {
  @inlinable public init(_ quaternion: simd.simd_quatf) {
      self = _spRot(simd_double4(quaternion.vector))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D : @unchecked Swift.Sendable {
  public init(_ quaternion: simd.simd_quatd) {
      self = _spRot(quaternion.vector)
  }
  public var angle: Spatial.Angle2D {
    get {
        return Angle2D(radians: _spQAngle(quaternion.vector))
    }
    set {
        self = _spRot(_spQAxisAngle(_spQAxis(quaternion.vector), newValue.radians))
    }
  }
  public var axis: Spatial.RotationAxis3D {
    get {
        return RotationAxis3D(_spQAxis(quaternion.vector))
    }
    set {
        self = _spRot(_spQAxisAngle(newValue.vector, _spQAngle(quaternion.vector)))
    }
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.Rotation3D {
  public init(position: Spatial.Point3D = Point3D(x: 0, y: 0, z: 0), target: Spatial.Point3D, up: Spatial.Vector3D = Vector3D(x: 0, y: 1, z: 0)) {
      self = _spRot(_spLookAt(target.vector - position.vector, up.vector))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rotation3D {
  public init(forward: Spatial.Vector3D) {
      self = _spRot(_spLookAt(forward.vector, simd_double3(0, 1, 0)))
  }
}

extension Spatial.Rotation3D {
  @available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
  @backDeployed(before: macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0)
  public init() {
      self = .identity
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.EulerAngles {
  public typealias Order = Spatial.__SPEulerAngleOrder
  public init(angles: simd.simd_float3, order: Spatial.EulerAngles.Order) {
      self.init(angles: simd_double3(angles), order: order)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.EulerAngles {
  public init(x: Spatial.Angle2D, y: Spatial.Angle2D, z: Spatial.Angle2D, order: Spatial.EulerAngles.Order) {
      self.init(angles: simd_double3(x.radians, y.radians, z.radians), order: order)
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3D {
  public init(_ rotation: Spatial.Rotation3DFloat) {
      self = _spRot(simd_double4(rotation.quaternion.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat {
  public init(_ rotation: Spatial.Rotation3D) {
      self = _spRotF(simd_float4(rotation.quaternion.vector))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat : @unchecked Swift.Sendable {
  public init(angle: Spatial.Angle2DFloat, axis: Spatial.RotationAxis3DFloat) {
      self = _spRotF(_spQAxisAngleF(axis.vector, angle.radians))
  }
  public init(forward: Spatial.Vector3DFloat, up: Spatial.Vector3DFloat) {
      self = _spRotF(_spLookAtF(forward.vector, up.vector))
  }
  public init(_ quaternion: simd.simd_quatf) {
      self = _spRotF(quaternion.vector)
  }
  public var angle: Spatial.Angle2DFloat {
    get {
        return Angle2DFloat(radians: _spQAngleF(quaternion.vector))
    }
    set {
        self = _spRotF(_spQAxisAngleF(_spQAxisF(quaternion.vector), newValue.radians))
    }
  }
  public var axis: Spatial.RotationAxis3DFloat {
    get {
        return RotationAxis3DFloat(_spQAxisF(quaternion.vector))
    }
    set {
        self = _spRotF(_spQAxisAngleF(newValue.vector, _spQAngleF(quaternion.vector)))
    }
  }
  public init(position: Spatial.Point3DFloat = Point3DFloat(x: 0, y: 0, z: 0), target: Spatial.Point3DFloat, up: Spatial.Vector3DFloat = Vector3DFloat(x: 0, y: 1, z: 0)) {
      self = _spRotF(_spLookAtF(target.vector - position.vector, up.vector))
  }
  public init(forward: Spatial.Vector3DFloat) {
      self = _spRotF(_spLookAtF(forward.vector, simd_float3(0, 1, 0)))
  }
  public init() {
      self = .identity
  }
  public func rotated(by rotation: Spatial.Rotation3DFloat) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQMulF(rotation.quaternion.vector, quaternion.vector))
  }
  public func rotated(by quaternion: simd.simd_quatf) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQMulF(quaternion.vector, self.quaternion.vector))
  }
  public static func slerp(from: Spatial.Rotation3DFloat, to: Spatial.Rotation3DFloat, t: Swift.Float, along path: Spatial.Rotation3D.SlerpPath = .shortest) -> Spatial.Rotation3DFloat {
      let mode: Int
      switch path {
      case .shortest: mode = 0
      case .longest: mode = 1
      case .automatic: mode = 2
      }
      return _spRotF(_spSlerpF(from.quaternion.vector, to.quaternion.vector, t, mode))
  }
  public static func spline(leftEndpoint r0: Spatial.Rotation3DFloat, from r1: Spatial.Rotation3DFloat, to r2: Spatial.Rotation3DFloat, rightEndpoint r3: Spatial.Rotation3DFloat, t: Swift.Float) -> Spatial.Rotation3DFloat {
      return _spRotF(_spSquadF(r0.quaternion.vector, r1.quaternion.vector, r2.quaternion.vector, r3.quaternion.vector, t))
  }
  public func swingTwist(twistAxis: Spatial.RotationAxis3DFloat) -> (swing: Spatial.Rotation3DFloat, twist: Spatial.Rotation3DFloat) {
      let p = _spSwingTwistF(quaternion.vector, twistAxis.vector)
      return (swing: _spRotF(p.0), twist: _spRotF(p.1))
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.EulerAnglesFloat {
  public init(x: Spatial.Angle2DFloat, y: Spatial.Angle2DFloat, z: Spatial.Angle2DFloat, order: Spatial.EulerAngles.Order) {
      self.init(angles: simd_float3(x.radians, y.radians, z.radians), order: order)
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rotation3D.SlerpPath : @unchecked Swift.Sendable {
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rotation3D {
  public static func spline(leftEndpoint r0: Spatial.Rotation3D, from r1: Spatial.Rotation3D, to r2: Spatial.Rotation3D, rightEndpoint r3: Spatial.Rotation3D, t: Swift.Double) -> Spatial.Rotation3D {
      return _spRot(_spSquad(r0.quaternion.vector, r1.quaternion.vector, r2.quaternion.vector, r3.quaternion.vector, t))
  }
}

@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension Spatial.Rotation3D {
  @inlinable public func isApproximatelyEqual(to other: Spatial.Rotation3D, tolerance: Swift.Double = sqrt(.ulpOfOne)) -> Swift.Bool {
      let a = quaternion.vector, b = other.quaternion.vector
      return _spNear4(a, b, tolerance) || _spNear4(a, -b, tolerance)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rotation3D {
  public func swingTwist(twistAxis: Spatial.RotationAxis3D) -> (swing: Spatial.Rotation3D, twist: Spatial.Rotation3D) {
      let p = _spSwingTwist(quaternion.vector, twistAxis.vector)
      return (swing: _spRot(p.0), twist: _spRot(p.1))
  }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Spatial.__SPEulerAngleOrder {
  @available(*, deprecated, renamed: "EulerAngles.Order.xyz")
  public static var pitchYawRoll: Spatial.__SPEulerAngleOrder {
      return __SPEulerAngleOrder(rawValue: 1)
  }
  @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
  public static var xyz: Spatial.__SPEulerAngleOrder {
      return __SPEulerAngleOrder(rawValue: 1)
  }
  @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
  public static var zxy: Spatial.__SPEulerAngleOrder {
      return __SPEulerAngleOrder(rawValue: 2)
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rotation3D {
  @inlinable public static func * (lhs: Spatial.Rotation3D, rhs: Swift.Double) -> Spatial.Rotation3D {
      return _spRot(_spQPow(lhs.quaternion.vector, rhs))
  }
  @inlinable public static func * (lhs: Swift.Double, rhs: Spatial.Rotation3D) -> Spatial.Rotation3D {
      return _spRot(_spQPow(rhs.quaternion.vector, lhs))
  }
  @inlinable public static func * (lhs: Spatial.Rotation3D, rhs: Spatial.Rotation3D) -> Spatial.Rotation3D {
      return _spRot(_spQMul(lhs.quaternion.vector, rhs.quaternion.vector))
  }
  @inlinable public static func *= (lhs: inout Spatial.Rotation3D, rhs: Spatial.Rotation3D) {
      lhs = lhs * rhs
  }
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension Spatial.Rotation3DFloat {
  @inlinable public static func * (lhs: Spatial.Rotation3DFloat, rhs: Swift.Float) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQPowF(lhs.quaternion.vector, rhs))
  }
  @inlinable public static func * (lhs: Swift.Float, rhs: Spatial.Rotation3DFloat) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQPowF(rhs.quaternion.vector, lhs))
  }
  @inlinable public static func * (lhs: Spatial.Rotation3DFloat, rhs: Spatial.Rotation3DFloat) -> Spatial.Rotation3DFloat {
      return _spRotF(_spQMulF(lhs.quaternion.vector, rhs.quaternion.vector))
  }
  @inlinable public static func *= (lhs: inout Spatial.Rotation3DFloat, rhs: Spatial.Rotation3DFloat) {
      lhs = lhs * rhs
  }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Spatial.Rotation3D {
  public func rotated(by rotation: Spatial.Rotation3D) -> Spatial.Rotation3D {
      return _spRot(_spQMul(rotation.quaternion.vector, quaternion.vector))
  }
  public func rotated(by quaternion: simd.simd_quatd) -> Spatial.Rotation3D {
      return _spRot(_spQMul(quaternion.vector, self.quaternion.vector))
  }
  public enum SlerpPath {
    case shortest
    case longest
    case automatic
    public static func == (a: Spatial.Rotation3D.SlerpPath, b: Spatial.Rotation3D.SlerpPath) -> Swift.Bool {
      switch (a, b) {
      case (.shortest, .shortest), (.longest, .longest), (.automatic, .automatic): return true
      default: return false
      }
    }
    public func hash(into hasher: inout Swift.Hasher) {
      switch self {
      case .shortest: hasher.combine(0)
      case .longest: hasher.combine(1)
      case .automatic: hasher.combine(2)
      }
    }
    public var hashValue: Swift.Int {
      return _hashValue(for: self)
    }
  }
  public static func slerp(from: Spatial.Rotation3D, to: Spatial.Rotation3D, t: Swift.Double, along path: Spatial.Rotation3D.SlerpPath = .shortest) -> Spatial.Rotation3D {
      let mode: Int
      switch path {
      case .shortest: mode = 0
      case .longest: mode = 1
      case .automatic: mode = 2
      }
      return _spRot(_spSlerp(from.quaternion.vector, to.quaternion.vector, t, mode))
  }
}
