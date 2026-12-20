import Darwin
import simd

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Axis3D {
  public static var z: Axis3D {
    get {
        return spAxisZ
    }
  }
}
@available(macOS 26.0, iOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
extension Axis3D : Swift.Hashable, Swift.Codable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(rawValue)
  }
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.singleValueContainer()
try container.encode(rawValue)
  }
  public init(from decoder: any Swift.Decoder) throws {
self.init(rawValue: try decoder.singleValueContainer().decode(UInt32.self))
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D {
  public static var x: RotationAxis3D { spRotationAxis3D_make(1, 0, 0) }
  public static var y: RotationAxis3D { spRotationAxis3D_make(0, 1, 0) }
  public static var z: RotationAxis3D { spRotationAxis3D_make(0, 0, 1) }
  public static var xy: RotationAxis3D { spRotationAxis3D_make(1, 1, 0) }
  public static var yz: RotationAxis3D { spRotationAxis3D_make(0, 1, 1) }
  public static var xz: RotationAxis3D { spRotationAxis3D_make(1, 0, 1) }
  public static var xyz: RotationAxis3D { spRotationAxis3D_make(1, 1, 1) }
  public init(x: Swift.Double = 0, y: Swift.Double = 0, z: Swift.Double = 0) {
        self = spRotationAxis3D_make(x, y, z)
    }
  public var x: Swift.Double {
    get {
            return self.__x
        }
    set {
            self.__x = newValue
        }
  }
  public var y: Swift.Double {
    get {
            return self.__y
        }
    set {
            self.__y = newValue
        }
  }
  public var z: Swift.Double {
    get {
            return self.__z
        }
    set {
            self.__z = newValue
        }
  }
  public init(_ xyz: simd.simd_double3) {
        self = spRotationAxis3D_makeWithVector(xyz)
    }
  public init(_ xyz: Vector3D) {
        self = spRotationAxis3D_makeWithVector(xyz)
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D : Swift.Equatable {
  public static func == (lhs: RotationAxis3D, rhs: RotationAxis3D) -> Swift.Bool {
        return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
    }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D : Swift.Hashable {
  public func hash(into hasher: inout Swift.Hasher) {
hasher.combine(x)
hasher.combine(y)
hasher.combine(z)
  }
  public var hashValue: Swift.Int {
    get {
var hasher = Hasher()
hash(into: &hasher)
return hasher.finalize()
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D : Swift.Codable {
  public func encode(to encoder: any Swift.Encoder) throws {
var container = encoder.container(keyedBy: spCodingKey.self)
try container.encode(x, forKey: "x")
try container.encode(y, forKey: "y")
try container.encode(z, forKey: "z")
  }
  public init(from decoder: any Swift.Decoder) throws {
let container = try decoder.container(keyedBy: spCodingKey.self)
self.init()
self.x = try container.decode(Double.self, forKey: "x")
self.y = try container.decode(Double.self, forKey: "y")
self.z = try container.decode(Double.self, forKey: "z")
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension RotationAxis3D : Swift.CustomStringConvertible {
  public var description: Swift.String {
    get {
return "(x: \(x), y: \(y), z: \(z))"
    }
  }
}
@available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *)
extension RotationAxis3D : Swift.CustomReflectable {
  public var customMirror: Swift.Mirror {
    get {
return Mirror(self, children: [(label: "x", value: x as Any), (label: "y", value: y as Any), (label: "z", value: z as Any)], displayStyle: .struct)
    }
  }
}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Shearable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Scalable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Rotatable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension AffineTransform3D : Translatable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Shearable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Scalable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Rotatable3D {}
@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension ProjectiveTransform3D : Translatable3D {}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rotation3D.SlerpPath : Swift.Equatable {}
@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension Rotation3D.SlerpPath : Swift.Hashable {}
