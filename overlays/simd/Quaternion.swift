// simd overlay: the Equatable and Hashable conformances of simd_quatf and simd_quatd, following the
// SDK's simd.swiftinterface. A quaternion hashes and compares by its four-lane vector. The rest of the SDK's quaternion
// API (initialisers, arithmetic) is not here: no surveyed binary binds it from this library.

@_exported import simd // Clang module

extension simd_quatf: Equatable {
    @_transparent public static func == (lhs: simd_quatf, rhs: simd_quatf) -> Bool {
        return lhs.vector == rhs.vector
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension simd_quatf: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(vector)
    }
    public var hashValue: Int {
        var hasher = Hasher()
        hash(into: &hasher)
        return hasher.finalize()
    }
}

extension simd_quatd: Equatable {
    @_transparent public static func == (lhs: simd_quatd, rhs: simd_quatd) -> Bool {
        return lhs.vector == rhs.vector
    }
}

@available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
extension simd_quatd: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(vector)
    }
    public var hashValue: Int {
        var hasher = Hasher()
        hash(into: &hasher)
        return hasher.finalize()
    }
}
