import Darwin
import simd

// MARK: boxes and rays

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spInBoxF(_ p: simd_float3, _ lo: simd_float3, _ hi: simd_float3) -> Bool {
    p.x >= lo.x && p.y >= lo.y && p.z >= lo.z && p.x <= hi.x && p.y <= hi.y && p.z <= hi.z
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spBoxLoF(_ o: simd_float3, _ s: simd_float3) -> simd_float3 { pointwiseMin(o, o + s) }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spBoxHiF(_ o: simd_float3, _ s: simd_float3) -> simd_float3 { pointwiseMax(o, o + s) }

/// The 8 corners from the origin: front face (z = 0) origin, +y, +x+y, +x, then the back face (+z) in the same
/// order (SPRect3D.h:680).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spCornersF(_ o: simd_float3, _ s: simd_float3) -> [simd_float3] {
    let face: [simd_float3] = [simd_float3(0, 0, 0), simd_float3(0, 1, 0), simd_float3(1, 1, 0), simd_float3(1, 0, 0)]
    return (face + face.map { $0 + simd_float3(0, 0, 1) }).map { o + s * $0 }
}

/// A ray direction: normalised unless it is zero, which stays zero (SPRay3D.h:28).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRayDirF(_ v: simd_float3) -> simd_float3 { v == simd_float3(0, 0, 0) ? v : _spNormalizeF(v) }

/// The invalid rect: origin +inf, size 0 (Structures.h:540).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRectNullVectorsF() -> (simd_float3, simd_float3) { (simd_float3(repeating: .infinity), simd_float3(0, 0, 0)) }

/// (lo, hi) of the points; zeros for no points.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spBoundsF(_ pts: [simd_float3]) -> (simd_float3, simd_float3) {
    guard var lo = pts.first else { return (simd_float3(0, 0, 0), simd_float3(0, 0, 0)) }
    var hi = lo
    for p in pts.dropFirst() { lo = pointwiseMin(lo, p); hi = pointwiseMax(hi, p) }
    return (lo, hi)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRayHitsBoxF(_ o: simd_float3, _ d: simd_float3, _ lo: simd_float3, _ hi: simd_float3) -> Bool {
    var tmin: Float = 0, tmax = Float.infinity
    for i in 0..<3 {
        if d[i] == 0 {
            if o[i] < lo[i] || o[i] > hi[i] { return false }
        } else {
            var t1 = (lo[i] - o[i]) / d[i], t2 = (hi[i] - o[i]) / d[i]
            if t1 > t2 { swap(&t1, &t2) }
            tmin = Swift.max(tmin, t1)
            tmax = Swift.min(tmax, t2)
            if tmin > tmax { return false }
        }
    }
    return true
}

// MARK: value construction from raw fields

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spPointF(_ v: simd_float3) -> Point3DFloat {
    var r = Point3DFloat.zero
    r.vector = v
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spVectorF(_ v: simd_float3) -> Vector3DFloat {
    var r = Vector3DFloat.zero
    r.vector = v
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spSizeF(_ v: simd_float3) -> Size3DFloat {
    var r = Size3DFloat.zero
    r.vector = v
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRotF(_ q: simd_float4) -> Rotation3DFloat {
    var r = Rotation3DFloat.zero
    r.quaternion = simd_quatf(vector: q)
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spPoseF(_ p: simd_float3, _ q: simd_float4) -> Pose3DFloat {
    var r = Pose3DFloat()
    r.position.vector = p
    r.rotation = _spRotF(q)
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spScaledPoseF(_ p: simd_float3, _ q: simd_float4, _ s: Float) -> ScaledPose3DFloat {
    var r = ScaledPose3DFloat()
    r.position.vector = p
    r.rotation = _spRotF(q)
    r.scale = s
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRectF(_ origin: simd_float3, _ size: simd_float3) -> Rect3DFloat {
    var r = Rect3DFloat.zero
    r.origin.vector = origin
    r.size.vector = size
    return r
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRectSpanningF(_ lohi: (simd_float3, simd_float3)) -> Rect3DFloat { _spRectF(lohi.0, lohi.1 - lohi.0) }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRayF(_ origin: simd_float3, _ direction: simd_float3) -> Ray3DFloat {
    var r = Ray3DFloat.zero
    r.origin.vector = origin
    r.direction.vector = direction
    return r
}
