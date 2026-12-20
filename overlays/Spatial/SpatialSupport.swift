import Darwin
import simd

// Helpers shared by the Spatial types: coding keys, and the coordinate-space transform chain.

struct __SPCodingKey: CodingKey, ExpressibleByStringLiteral {
    var stringValue: String
    var intValue: Int? { nil }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
    init(stringLiteral value: String) { self.stringValue = value }
}

struct __SPSpaceError: Error, CustomStringConvertible {
    var description: String { "the coordinate space transform is not invertible" }
}

/// The transform from `s` into the root of its ancestry.
func __SPRootFromSpace<S: CoordinateSpace3D>(_ s: S) throws -> ProjectiveTransform3D {
    var t = try s.ancestorFromSpaceTransform()
    if let a = s.ancestorSpace { t = t.concatenating(try __SPRootFromSpace(a)) }
    return t
}

/// The transform taking coordinates in `from` to coordinates in `to`.
func __SPCoordinateSpaceTransform<A: CoordinateSpace3D, B: CoordinateSpace3D>(from: A, to: B) throws -> ProjectiveTransform3D {
    let rootFromFrom = try __SPRootFromSpace(from)
    guard let toFromRoot = try __SPRootFromSpace(to).inverse else { throw __SPSpaceError() }
    return rootFromFrom.concatenating(toFromRoot)
}

struct __SPTransformedCoordinateSpace<Base: CoordinateSpace3D>: CoordinateSpace3D {
    typealias AncestorCoordinateSpace = Base
    let base: Base
    let baseFromMapTransform: (Base) -> ProjectiveTransform3D
    var ancestorSpace: Base? { base }
    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D { baseFromMapTransform(base) }
}

func __SPRootFromSpaceFloat<S: CoordinateSpace3DFloat>(_ s: S) throws -> ProjectiveTransform3DFloat {
    var t = try s.ancestorFromSpaceTransformFloat()
    if let a = s.ancestorSpace { t = t.concatenating(try __SPRootFromSpaceFloat(a)) }
    return t
}

func __SPCoordinateSpaceTransformFloat<A: CoordinateSpace3DFloat, B: CoordinateSpace3DFloat>(from: A, to: B) throws -> ProjectiveTransform3DFloat {
    let rootFromFrom = try __SPRootFromSpaceFloat(from)
    guard let toFromRoot = try __SPRootFromSpaceFloat(to).inverse else { throw __SPSpaceError() }
    return rootFromFrom.concatenating(toFromRoot)
}

struct __SPTransformedCoordinateSpaceFloat<Base: CoordinateSpace3DFloat>: CoordinateSpace3DFloat {
    typealias AncestorCoordinateSpace = Base
    let base: Base
    let baseFromMapTransform: (Base) -> ProjectiveTransform3DFloat
    var ancestorSpace: Base? { base }
    func ancestorFromSpaceTransformFloat() throws -> ProjectiveTransform3DFloat { baseFromMapTransform(base) }
}

extension CoordinateSpace3D {
    public var coordinateSpaceID: String? { nil }
}
extension WorldReferenceCoordinateSpace {
    public var coordinateSpaceID: String? { nil }
}
