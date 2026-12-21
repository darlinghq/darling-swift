import Darwin
import simd

// MARK: value construction from raw fields

@usableFromInline @_alwaysEmitIntoClient
internal func _spPoint(_ v: simd_double3) -> Point3D {
    var r = Point3D.zero
    r.vector = v
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spVector(_ v: simd_double3) -> Vector3D {
    var r = Vector3D.zero
    r.vector = v
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spSize(_ v: simd_double3) -> Size3D {
    var r = Size3D.zero
    r.vector = v
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRot(_ q: simd_double4) -> Rotation3D {
    var r = Rotation3D.zero
    r.quaternion = simd_quatd(vector: q)
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spPose(_ p: simd_double3, _ q: simd_double4) -> Pose3D {
    var r = Pose3D()
    r.position.vector = p
    r.rotation = _spRot(q)
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spScaledPose(_ p: simd_double3, _ q: simd_double4, _ s: Double) -> ScaledPose3D {
    var r = ScaledPose3D()
    r.position.vector = p
    r.rotation = _spRot(q)
    r.scale = s
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRect(_ origin: simd_double3, _ size: simd_double3) -> Rect3D {
    var r = Rect3D.zero
    r.origin.vector = origin
    r.size.vector = size
    return r
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRectSpanning(_ lohi: (simd_double3, simd_double3)) -> Rect3D { _spRect(lohi.0, lohi.1 - lohi.0) }

@usableFromInline @_alwaysEmitIntoClient
internal func _spRay(_ origin: simd_double3, _ direction: simd_double3) -> Ray3D {
    var r = Ray3D.zero
    r.origin.vector = origin
    r.direction.vector = direction
    return r
}
