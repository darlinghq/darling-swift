import Darwin
import simd

// Geometry kernels shared by the overlay's members, written for Float; the Float twin is derived textually.
// Quaternions travel as simd_float4 (x, y, z, w) = (imag, real); matrices are column-major.

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spDotF(_ a: simd_float3, _ b: simd_float3) -> Float { a.x * b.x + a.y * b.y + a.z * b.z }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spCrossF(_ a: simd_float3, _ b: simd_float3) -> simd_float3 {
    simd_float3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spLengthF(_ v: simd_float3) -> Float { _spDotF(v, v).squareRoot() }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spNormalizeF(_ v: simd_float3) -> simd_float3 { v / _spLengthF(v) }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spNear3F(_ a: simd_float3, _ b: simd_float3, _ t: Float) -> Bool {
    abs(a.x - b.x) < t && abs(a.y - b.y) < t && abs(a.z - b.z) < t
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spNear4F(_ a: simd_float4, _ b: simd_float4, _ t: Float) -> Bool {
    abs(a.x - b.x) < t && abs(a.y - b.y) < t && abs(a.z - b.z) < t && abs(a.w - b.w) < t
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spImagF(_ q: simd_float4) -> simd_float3 { simd_float3(q.x, q.y, q.z) }

/// Hamilton product a * b.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQMulF(_ a: simd_float4, _ b: simd_float4) -> simd_float4 {
    let av = _spImagF(a), bv = _spImagF(b)
    let v = a.w * bv + b.w * av + _spCrossF(av, bv)
    return simd_float4(v.x, v.y, v.z, a.w * b.w - _spDotF(av, bv))
}

/// q and -q are the same rotation: the representative whose last nonzero lane (w, then z, y, x) is positive.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQCanonF(_ q: simd_float4) -> simd_float4 {
    let s = q.w != 0 ? q.w : q.z != 0 ? q.z : q.y != 0 ? q.y : q.x
    return s < 0 ? -q : q
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQInvF(_ q: simd_float4) -> simd_float4 {
    simd_float4(-q.x, -q.y, -q.z, q.w) / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w)
}

/// q v q^-1.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQActF(_ q: simd_float4, _ v: simd_float3) -> simd_float3 {
    _spImagF(_spQMulF(_spQMulF(q, simd_float4(v.x, v.y, v.z, 0)), _spQInvF(q)))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQAxisAngleF(_ axis: simd_float3, _ angle: Float) -> simd_float4 {
    let n = _spNormalizeF(axis) * sin(angle / 2)
    return simd_float4(n.x, n.y, n.z, cos(angle / 2))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQAngleF(_ q: simd_float4) -> Float { 2 * acos(Swift.min(Swift.max(q.w, -1), 1)) }

/// The unit rotation axis: the quaternion's vector part normalised (axis-angle extraction); zero when that is
/// not finite, as for the identity (SPRotation3D.h:413).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQAxisF(_ q: simd_float4) -> simd_float3 {
    let a = _spImagF(q) / _spLengthF(_spImagF(q))
    return a.x.isFinite && a.y.isFinite && a.z.isFinite ? a : simd_float3(0, 0, 0)
}

/// The fraction s of a rotation: same axis, s times the stored angle.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQPowF(_ q: simd_float4, _ s: Float) -> simd_float4 {
    _spQAxisAngleF(_spQAxisF(q), _spQAngleF(q) * s)
}

/// Quaternion of the rotation matrix with columns c0, c1, c2 (largest-pivot method).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQFromColumnsF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> simd_float4 {
    let m00 = c0.x, m11 = c1.y, m22 = c2.z
    let tr = m00 + m11 + m22
    if tr >= m00 && tr >= m11 && tr >= m22 {
        let w = (1 + tr).squareRoot() / 2, k = 1 / (4 * w)
        return simd_float4((c1.z - c2.y) * k, (c2.x - c0.z) * k, (c0.y - c1.x) * k, w)
    } else if m00 >= m11 && m00 >= m22 {
        let x = (1 + m00 - m11 - m22).squareRoot() / 2, k = 1 / (4 * x)
        return simd_float4(x, (c0.y + c1.x) * k, (c2.x + c0.z) * k, (c1.z - c2.y) * k)
    } else if m11 >= m22 {
        let y = (1 - m00 + m11 - m22).squareRoot() / 2, k = 1 / (4 * y)
        return simd_float4((c0.y + c1.x) * k, y, (c1.z + c2.y) * k, (c2.x - c0.z) * k)
    } else {
        let z = (1 - m00 - m11 + m22).squareRoot() / 2, k = 1 / (4 * z)
        return simd_float4((c2.x + c0.z) * k, (c1.z + c2.y) * k, z, (c0.y - c1.x) * k)
    }
}

/// The rotation taking +z to forward with up as the up hint: matrix columns (right, up, forward).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spLookAtF(_ forward: simd_float3, _ up: simd_float3) -> simd_float4 {
    let f = _spNormalizeF(forward)
    let r = _spNormalizeF(_spCrossF(up, f))
    return _spQFromColumnsF(r, _spCrossF(f, r), f)
}

/// Shortest-arc rotation from the direction of a to the direction of b.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQBetweenF(_ a: simd_float3, _ b: simd_float3) -> simd_float4 {
    let na = _spNormalizeF(a), nb = _spNormalizeF(b)
    let w = 1 + _spDotF(na, nb)
    if w < Float.ulpOfOne.squareRoot() {
        let other = abs(na.x) < 0.9 ? simd_float3(1, 0, 0) : simd_float3(0, 1, 0)
        let p = _spNormalizeF(_spCrossF(na, other))
        return simd_float4(p.x, p.y, p.z, 0)
    }
    let c = _spCrossF(na, nb)
    let q = simd_float4(c.x, c.y, c.z, w)
    return q / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w).squareRoot()
}

/// Euler angles applied about x, y, z; order 1 (xyz) is x first, 2 (zxy) is z first.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQEulerF(_ a: simd_float3, _ order: Int32) -> simd_float4 {
    let qx = _spQAxisAngleF(simd_float3(1, 0, 0), a.x)
    let qy = _spQAxisAngleF(simd_float3(0, 1, 0), a.y)
    let qz = _spQAxisAngleF(simd_float3(0, 0, 1), a.z)
    return order == 2 ? _spQMulF(_spQMulF(qy, qx), qz) : _spQMulF(_spQMulF(qz, qy), qx)
}

/// mode 0: shortest arc, 1: longest arc, 2: the quaternions as given.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spSlerpF(_ a: simd_float4, _ b: simd_float4, _ t: Float, _ mode: Int) -> simd_float4 {
    var b = b
    var d = (a * b).sum()
    if (mode == 0 && d < 0) || (mode == 1 && d > 0) { b = -b; d = -d }
    let theta = acos(Swift.min(Swift.max(d, -1), 1))
    let s = sin(theta)
    if abs(s) < Float.ulpOfOne.squareRoot() {
        let q = a + (b - a) * t
        return q / (q * q).sum().squareRoot()
    }
    return a * (sin((1 - t) * theta) / s) + b * (sin(t * theta) / s)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQLogF(_ q: simd_float4) -> simd_float3 {
    let v = _spImagF(q), s = _spLengthF(v)
    return s == 0 ? simd_float3(0, 0, 0) : v * (atan2(s, q.w) / s)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spQExpF(_ v: simd_float3) -> simd_float4 {
    let a = _spLengthF(v)
    if a == 0 { return simd_float4(0, 0, 0, 1) }
    let s = v * (sin(a) / a)
    return simd_float4(s.x, s.y, s.z, cos(a))
}

/// Squad between q1 (t = 0) and q2 (t = 1) with neighbours q0 and q3.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spSquadF(_ q0: simd_float4, _ q1: simd_float4, _ q2: simd_float4, _ q3: simd_float4, _ t: Float) -> simd_float4 {
    func inner(_ prev: simd_float4, _ q: simd_float4, _ next: simd_float4) -> simd_float4 {
        let qi = _spQInvF(q)
        let l = _spQLogF(_spQMulF(qi, next)) + _spQLogF(_spQMulF(qi, prev))
        return _spQMulF(q, _spQExpF(l * -0.25))
    }
    let s1 = inner(q0, q1, q2), s2 = inner(q1, q2, q3)
    return _spSlerpF(_spSlerpF(q1, q2, t, 2), _spSlerpF(s1, s2, t, 2), 2 * t * (1 - t), 2)
}

/// Swing-twist decomposition by projecting the quaternion's vector part onto the axis: self = swing * twist.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spSwingTwistF(_ q: simd_float4, _ axis: simd_float3) -> (simd_float4, simd_float4) {
    let n = _spNormalizeF(axis)
    let p = n * _spDotF(_spImagF(q), n)
    var twist = simd_float4(p.x, p.y, p.z, q.w)
    twist = twist / (twist * twist).sum().squareRoot()
    let swing = _spQMulF(q, _spQInvF(twist))
    return (swing / (swing * swing).sum().squareRoot(), twist)
}

/// Mirror a pose across the planes perpendicular to the axes in mask (x = 1, y = 2, z = 4).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlipPoseF(_ p: simd_float3, _ q: simd_float4, _ mask: UInt32) -> (simd_float3, simd_float4) {
    guard mask == 1 || mask == 2 || mask == 4 else { return (p, q) }
    var p = p, q = q
    if mask & 1 != 0 { p.x = -p.x; q.y = -q.y; q.z = -q.z }
    if mask & 2 != 0 { p.y = -p.y; q.x = -q.x; q.z = -q.z }
    if mask & 4 != 0 { p.z = -p.z; q.x = -q.x; q.y = -q.y }
    return (p, q)
}

/// The diagonal of the reflection F of one axis (x = 1, y = 2, z = 4); nil for any other mask (SPAffineTransform3D.h:1098).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlipScaleF(_ mask: UInt32) -> simd_float3? {
    guard mask == 1 || mask == 2 || mask == 4 else { return nil }
    return simd_float3(mask == 1 ? -1 : 1, mask == 2 ? -1 : 1, mask == 4 ? -1 : 1)
}

/// F * m * F for an affine matrix.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlip43F(_ m: simd_float4x3, _ mask: UInt32) -> simd_float4x3 {
    guard let f = _spFlipScaleF(mask) else { return m }
    let c0: simd_float3 = m.columns.0 * f * f.x, c1: simd_float3 = m.columns.1 * f * f.y
    let c2: simd_float3 = m.columns.2 * f * f.z, c3: simd_float3 = m.columns.3 * f
    return simd_float4x3(columns: (c0, c1, c2, c3))
}

/// F * m * F for a projective matrix, F leaving w alone.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlip44F(_ m: simd_float4x4, _ mask: UInt32) -> simd_float4x4 {
    guard let f3 = _spFlipScaleF(mask) else { return m }
    let f = simd_float4(f3, 1)
    let c0: simd_float4 = m.columns.0 * f * f.x, c1: simd_float4 = m.columns.1 * f * f.y
    let c2: simd_float4 = m.columns.2 * f * f.z, c3: simd_float4 = m.columns.3 * f
    return simd_float4x4(columns: (c0, c1, c2, c3))
}

/// Shear with the named axis (raw 1, 2, 4) driving the other two coordinates.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spShearF(_ v: simd_float3, _ axis: UInt32, _ f1: Float, _ f2: Float) -> simd_float3 {
    switch axis {
    case 1: return simd_float3(v.x, v.y + f1 * v.x, v.z + f2 * v.x)
    case 2: return simd_float3(v.x + f1 * v.y, v.y, v.z + f2 * v.y)
    default: return simd_float3(v.x + f1 * v.z, v.y + f2 * v.z, v.z)
    }
}

/// The shear matrix's linear columns.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spShearColumnsF(_ axis: UInt32, _ f1: Float, _ f2: Float) -> (simd_float3, simd_float3, simd_float3) {
    (_spShearF(simd_float3(1, 0, 0), axis, f1, f2), _spShearF(simd_float3(0, 1, 0), axis, f1, f2),
     _spShearF(simd_float3(0, 0, 1), axis, f1, f2))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spWrapAngleF(_ r: Float) -> Float {
    var r = r.truncatingRemainder(dividingBy: 2 * Float.pi)
    if r > Float.pi { r -= 2 * Float.pi } else if r <= -Float.pi { r += 2 * Float.pi }
    return r
}

/// (radius, inclination, azimuth): inclination is the elevation asin(y / r), azimuth is atan(x / z).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spToSphericalF(_ v: simd_float3) -> simd_float3 {
    let r = _spLengthF(v)
    let inclination = r == 0 ? 0 : asin(v.y / r)
    let azimuth = (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)
    return simd_float3(r, inclination, azimuth)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spFromSphericalF(_ r: Float, _ inclination: Float, _ azimuth: Float) -> simd_float3 {
    simd_float3(r * cos(inclination) * sin(azimuth), r * sin(inclination), r * cos(inclination) * cos(azimuth))
}
