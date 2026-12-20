import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D {
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  public init?(projectiveTransform transform: ProjectiveTransform3D) {
        
        let affine = __SPAffineTransform3DMakeWithProjective(transform)
        
        if __SPAffineTransform3DIsValid(affine) {
            self = affine
        } else {
            return nil
        }
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  public init?(_ matrix: simd.simd_double4x4) {

        let affine = __SPAffineTransform3DMakeWith4x4Matrix(matrix)

        if __SPAffineTransform3DIsValid(affine) {
            self = affine
        } else {
            return nil
        }
    }
  #endif
  @available(*, deprecated, renamed: "init(offset:)", message: "Use `Vector3D` variant.")
  public init(translation: Size3D) {
        self.init(translation: Vector3D(translation))
    }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> AffineTransform3D {
        return self.translated(by: Vector3D(size))
    }
  @available(*, deprecated, renamed: "translation")
  public var offset: Vector3D {
    get {
            return __SPAffineTransform3DGetTranslation(self)
        }
    set {
            __SPAffineTransform3DSetTranslation(&self, newValue)
        }
  }
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, message: "Use `AffineTransform3D.getter:inverse` instead.")
  public func inverted() -> AffineTransform3D? {
        
        return inverse
    }
  #endif
  @available(*, deprecated, renamed: "init(_:)")
  public init(matrix: simd.simd_float4x3) {
        self.init(matrix)
    }
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_float4x4) {
        self.init(matrix)
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, renamed: "init(_:)")
  public init?(matrix: simd.simd_double4x4) {
        
        self.init(matrix)
    }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, message: "Use `AffineTransform3D.init(truncating:)` instead.")
  public init?(_ matrix: simd.simd_float4x4) {

        let column0 = matrix.columns.0
        let column1 = matrix.columns.1
        let column2 = matrix.columns.2
        let column3 = matrix.columns.3
        
        let m = simd_double4x4([
            simd_double4(Double(column0.x), Double(column0.y),
                         Double(column0.z), Double(column0.w)),
            simd_double4(Double(column1.x), Double(column1.y),
                         Double(column1.z), Double(column1.w)),
            simd_double4(Double(column2.x), Double(column2.y),
                         Double(column2.z), Double(column2.w)),
            simd_double4(Double(column3.x), Double(column3.y),
                         Double(column3.z), Double(column3.w))
        ])
        
        let affine = __SPAffineTransform3DMakeWith4x4Matrix(m)

        if __SPAffineTransform3DIsValid(affine) {
            self = affine
        } else {
            return nil
        }
    }
  #endif
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D {
  @available(*, deprecated, renamed: "init(offset:)", message: "Use `Vector3D` variant.")
  public init(translation: Size3D) {
        self.init(translation: Vector3D(translation))
    }
  @available(*, deprecated, message: "Use `Vector3D` variant.")
  public func translated(by size: Size3D) -> ProjectiveTransform3D {
        return self.translated(by: Vector3D(size))
    }
  @available(*, deprecated, renamed: "translation")
  public var offset: Vector3D {
    get {
            return __SPProjectiveTransform3DGetTranslation(self)
        }
    set {
            __SPProjectiveTransform3DSetTranslation(&self, newValue)
        }
  }
  #if compiler(>=5.3) && $NonescapableTypes
  @available(*, deprecated, message: "Use `ProjectiveTransform3D.getter:inverse` instead.")
  public func inverted() -> ProjectiveTransform3D? {
        
        return inverse
    }
  #endif
  @available(*, deprecated, renamed: "init(_:)")
  public init(matrix: simd.simd_float4x4) {
        self.init(matrix)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Swift.SIMD3 where Scalar == Swift.Float {
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  public init(rotationAxis: RotationAxis3D) {
        self.init(rotationAxis)
    }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  public init(point: Point3D) {
        self.init(x: Float(point.x),
                  y: Float(point.y),
                  z: Float(point.z))
    }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  public init(vector: Vector3D) {
        self.init(x: Float(vector.x),
                  y: Float(vector.y),
                  z: Float(vector.z))
    }
  @available(*, deprecated, renamed: "SIMD3.init(_:)")
  public init(size: Size3D) {
        self.init(x: Float(size.width),
                  y: Float(size.height),
                  z: Float(size.depth))
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_quatf {
  @available(*, deprecated, renamed: "simd_quatf.init(_:)")
  public init(rotation: Rotation3D) {
        
        self.init(vector: simd_float(rotation.quaternion.vector))
        
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x3 {
  @available(*, deprecated, renamed: "simd_float4x3.init(_:)")
  public init(affineTransform: AffineTransform3D) {
        
        self.init(affineTransform)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension simd.simd_float4x4 {
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  public init(projectiveTransform: ProjectiveTransform3D) {
        
        self.init(projectiveTransform)
    }
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  public init(affineTransform: AffineTransform3D) {
        
        self.init(affineTransform)
    }
  @available(*, deprecated, renamed: "simd_float4x4.init(_:)")
  public init(pose: Pose3D) {
        
        self.init(pose)
    }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension EulerAngles {
  @available(*, deprecated, renamed: "init(x:y:z:order:)")
  public init(_ x: Angle2D, _ y: Angle2D, _ z: Angle2D, order: EulerAngles.Order) {
self.init(x: x, y: y, z: z, order: order)
  }
}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rect3D {
  @available(*, deprecated, message: "Use `Rect3D.min.x`.")
  public var minX: Swift.Double {
    get {
return origin.x
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.min.y`.")
  public var minY: Swift.Double {
    get {
return origin.y
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.min.z`.")
  public var minZ: Swift.Double {
    get {
return origin.z
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.center.x`.")
  public var midX: Swift.Double {
    get {
return origin.x + size.width / 2
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.center.y`.")
  public var midY: Swift.Double {
    get {
return origin.y + size.height / 2
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.center.z`.")
  public var midZ: Swift.Double {
    get {
return origin.z + size.depth / 2
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.max.x`.")
  public var maxX: Swift.Double {
    get {
return origin.x + size.width
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.max.y`.")
  public var maxY: Swift.Double {
    get {
return origin.y + size.height
    }
  }
  @available(*, deprecated, message: "Use `Rect3D.max.z`.")
  public var maxZ: Swift.Double {
    get {
return origin.z + size.depth
    }
  }
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat : @unchecked Swift.Sendable {
}
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
extension ProjectiveTransform3DFloat {
  public var translation: Vector3DFloat {
    get {
            return __SPProjectiveTransform3DFloatGetTranslation(self)
        }
    set {
            __SPProjectiveTransform3DFloatSetTranslation(&self, newValue)
        }
  }
  public init() {
         self.init(scale: Size3DFloat(width: 1, height: 1, depth: 1))
     }
  public init(scale: Size3DFloat = Size3DFloat(width: 1.0, height: 1, depth: 1), rotation: Rotation3DFloat = .identity, translation: Vector3DFloat = .zero) {
        
        
        self = __SPProjectiveTransform3DFloatMake(scale,
                                             rotation,
                                             translation)
    }
  public init(pose: Pose3DFloat) {
        
        self = __SPProjectiveTransform3DFloatMakeWithPose(pose)
    }
  public init(scaledPose: ScaledPose3DFloat) {
        
        self = __SPProjectiveTransform3DFloatMakeWithScaledPose(scaledPose)
    }
  public func isApproximatelyEqual(to other: ProjectiveTransform3DFloat, tolerance: Swift.Float = sqrt(.ulpOfOne)) -> Swift.Bool {
        
        return __SPProjectiveTransform3DFloatAlmostEqualToTransform(self, other, tolerance)
    }
  public func flipped(along axis: Axis3D) -> ProjectiveTransform3DFloat {
return __SPProjectiveTransform3DFloatFlip(self, axis)
  }
  public mutating func flip(along axis: Axis3D) {
self = flipped(along: axis)
  }
  public func scaledBy(x: Swift.Float, y: Swift.Float, z: Swift.Float) -> ProjectiveTransform3DFloat {
        return __SPProjectiveTransform3DFloatScaleBy(self, x, y, z)
    }
  public func isUniform(overDimensions: Dimension3DSet) -> Swift.Bool {
        
        let axes = Axis3D(rawValue: UInt32(overDimensions.rawValue))
        
        return __SPProjectiveTransform3DFloatIsUniformOverDimensions(self,
                                                                axes)
    }
  public init(shear: AxisWithFactorsFloat) {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                self = __SPProjectiveTransform3DFloatMakeShear(.x, yShearFactor, zShearFactor)
            case .yAxis(let xShearFactor, let zShearFactor):
                self = __SPProjectiveTransform3DFloatMakeShear(.y, xShearFactor, zShearFactor)
            case .zAxis(let xShearFactor, let yShearFactor):
                self = __SPProjectiveTransform3DFloatMakeShear(.z, xShearFactor, yShearFactor)
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  public func sheared(_ shear: AxisWithFactorsFloat) -> ProjectiveTransform3DFloat {
        switch shear {
            case .xAxis(let yShearFactor, let zShearFactor):
                return __SPProjectiveTransform3DFloatShear(self, .x, Float(yShearFactor), Float(zShearFactor))
            case .yAxis(let xShearFactor, let zShearFactor):
                return __SPProjectiveTransform3DFloatShear(self, .y, Float(xShearFactor), Float(zShearFactor))
            case .zAxis(let xShearFactor, let yShearFactor):
                return __SPProjectiveTransform3DFloatShear(self, .z, Float(xShearFactor), Float(yShearFactor))
            @unknown default:
                fatalError("Unsupported shear")
        }
    }
  #if compiler(>=5.3) && $NonescapableTypes
  public var rotation: Rotation3DFloat? {
    get {
        
        let r = __SPProjectiveTransform3DFloatGetRotation(self)
        
        if __SPRotation3DFloatIsValid(r) {
            return r
        } else {
            return nil
        }
    }
  }
  #endif
  #if compiler(>=5.3) && $NonescapableTypes
  public var inverse: ProjectiveTransform3DFloat? {
    get {
        
        let t = __SPProjectiveTransform3DFloatInverted(self)
        
        if __SPProjectiveTransform3DFloatIsValid(t) {
            return t
        } else {
            return nil
        }
    }
  }
  #endif
}
