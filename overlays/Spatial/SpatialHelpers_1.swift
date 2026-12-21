import Darwin
import simd

// Geometry kernels shared by the overlay's members, written for Double; the Float twin is derived textually.
// Quaternions travel as simd_double4 (x, y, z, w) = (imag, real); matrices are column-major.

@usableFromInline @_alwaysEmitIntoClient
internal func _spDot(_ a: simd_double3, _ b: simd_double3) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }

@usableFromInline @_alwaysEmitIntoClient
internal func _spCross(_ a: simd_double3, _ b: simd_double3) -> simd_double3 {
    simd_double3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spLength(_ v: simd_double3) -> Double { _spDot(v, v).squareRoot() }

@usableFromInline @_alwaysEmitIntoClient
internal func _spNormalize(_ v: simd_double3) -> simd_double3 { v / _spLength(v) }

@usableFromInline @_alwaysEmitIntoClient
internal func _spNear3(_ a: simd_double3, _ b: simd_double3, _ t: Double) -> Bool {
    abs(a.x - b.x) < t && abs(a.y - b.y) < t && abs(a.z - b.z) < t
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spNear4(_ a: simd_double4, _ b: simd_double4, _ t: Double) -> Bool {
    abs(a.x - b.x) < t && abs(a.y - b.y) < t && abs(a.z - b.z) < t && abs(a.w - b.w) < t
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spImag(_ q: simd_double4) -> simd_double3 { simd_double3(q.x, q.y, q.z) }

/// Hamilton product a * b.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQMul(_ a: simd_double4, _ b: simd_double4) -> simd_double4 {
    let av = _spImag(a), bv = _spImag(b)
    let v = a.w * bv + b.w * av + _spCross(av, bv)
    return simd_double4(v.x, v.y, v.z, a.w * b.w - _spDot(av, bv))
}

/// q and -q are the same rotation: the representative whose last nonzero lane (w, then z, y, x) is positive.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQCanon(_ q: simd_double4) -> simd_double4 {
    let s = q.w != 0 ? q.w : q.z != 0 ? q.z : q.y != 0 ? q.y : q.x
    return s < 0 ? -q : q
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spQInv(_ q: simd_double4) -> simd_double4 {
    simd_double4(-q.x, -q.y, -q.z, q.w) / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w)
}

/// q v q^-1.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQAct(_ q: simd_double4, _ v: simd_double3) -> simd_double3 {
    _spImag(_spQMul(_spQMul(q, simd_double4(v.x, v.y, v.z, 0)), _spQInv(q)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spQAxisAngle(_ axis: simd_double3, _ angle: Double) -> simd_double4 {
    let n = _spNormalize(axis) * sin(angle / 2)
    return simd_double4(n.x, n.y, n.z, cos(angle / 2))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spQAngle(_ q: simd_double4) -> Double { 2 * acos(Swift.min(Swift.max(q.w, -1), 1)) }

/// The unit rotation axis; zero when it is not finite, as for the identity (SPRotation3D.h:413).
@usableFromInline @_alwaysEmitIntoClient
internal func _spQAxis(_ q: simd_double4) -> simd_double3 {
    let a = _spImag(q) / _spLength(_spImag(q))
    return a.x.isFinite && a.y.isFinite && a.z.isFinite ? a : simd_double3(0, 0, 0)
}

/// The fraction s of a rotation: same axis, s times the stored angle.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQPow(_ q: simd_double4, _ s: Double) -> simd_double4 {
    _spQAxisAngle(_spQAxis(q), _spQAngle(q) * s)
}

/// Quaternion of the rotation matrix with columns c0, c1, c2 (largest-pivot method).
@usableFromInline @_alwaysEmitIntoClient
internal func _spQFromColumns(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> simd_double4 {
    let m00 = c0.x, m11 = c1.y, m22 = c2.z
    let tr = m00 + m11 + m22
    if tr >= m00 && tr >= m11 && tr >= m22 {
        let w = (1 + tr).squareRoot() / 2, k = 1 / (4 * w)
        return simd_double4((c1.z - c2.y) * k, (c2.x - c0.z) * k, (c0.y - c1.x) * k, w)
    } else if m00 >= m11 && m00 >= m22 {
        let x = (1 + m00 - m11 - m22).squareRoot() / 2, k = 1 / (4 * x)
        return simd_double4(x, (c0.y + c1.x) * k, (c2.x + c0.z) * k, (c1.z - c2.y) * k)
    } else if m11 >= m22 {
        let y = (1 - m00 + m11 - m22).squareRoot() / 2, k = 1 / (4 * y)
        return simd_double4((c0.y + c1.x) * k, y, (c1.z + c2.y) * k, (c2.x - c0.z) * k)
    } else {
        let z = (1 - m00 - m11 + m22).squareRoot() / 2, k = 1 / (4 * z)
        return simd_double4((c2.x + c0.z) * k, (c1.z + c2.y) * k, z, (c0.y - c1.x) * k)
    }
}

/// The rotation taking +z to forward with up as the up hint: matrix columns (right, up, forward).
@usableFromInline @_alwaysEmitIntoClient
internal func _spLookAt(_ forward: simd_double3, _ up: simd_double3) -> simd_double4 {
    let f = _spNormalize(forward)
    let r = _spNormalize(_spCross(up, f))
    return _spQFromColumns(r, _spCross(f, r), f)
}

/// Shortest-arc rotation from the direction of a to the direction of b.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQBetween(_ a: simd_double3, _ b: simd_double3) -> simd_double4 {
    let na = _spNormalize(a), nb = _spNormalize(b)
    let w = 1 + _spDot(na, nb)
    if w < Double.ulpOfOne.squareRoot() {
        let other = abs(na.x) < 0.9 ? simd_double3(1, 0, 0) : simd_double3(0, 1, 0)
        let p = _spNormalize(_spCross(na, other))
        return simd_double4(p.x, p.y, p.z, 0)
    }
    let c = _spCross(na, nb)
    let q = simd_double4(c.x, c.y, c.z, w)
    return q / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w).squareRoot()
}

/// Euler angles applied about x, y, z; order 1 (xyz) is x first, 2 (zxy) is z first.
@usableFromInline @_alwaysEmitIntoClient
internal func _spQEuler(_ a: simd_double3, _ order: Int32) -> simd_double4 {
    let qx = _spQAxisAngle(simd_double3(1, 0, 0), a.x)
    let qy = _spQAxisAngle(simd_double3(0, 1, 0), a.y)
    let qz = _spQAxisAngle(simd_double3(0, 0, 1), a.z)
    return order == 2 ? _spQMul(_spQMul(qy, qx), qz) : _spQMul(_spQMul(qz, qy), qx)
}

/// mode 0: shortest arc, 1: longest arc, 2: the quaternions as given.
@usableFromInline @_alwaysEmitIntoClient
internal func _spSlerp(_ a: simd_double4, _ b: simd_double4, _ t: Double, _ mode: Int) -> simd_double4 {
    var b = b
    var d = (a * b).sum()
    if (mode == 0 && d < 0) || (mode == 1 && d > 0) { b = -b; d = -d }
    let theta = acos(Swift.min(Swift.max(d, -1), 1))
    let s = sin(theta)
    if abs(s) < Double.ulpOfOne.squareRoot() {
        let q = a + (b - a) * t
        return q / (q * q).sum().squareRoot()
    }
    return a * (sin((1 - t) * theta) / s) + b * (sin(t * theta) / s)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spQLog(_ q: simd_double4) -> simd_double3 {
    let v = _spImag(q), s = _spLength(v)
    return s == 0 ? simd_double3(0, 0, 0) : v * (atan2(s, q.w) / s)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spQExp(_ v: simd_double3) -> simd_double4 {
    let a = _spLength(v)
    if a == 0 { return simd_double4(0, 0, 0, 1) }
    let s = v * (sin(a) / a)
    return simd_double4(s.x, s.y, s.z, cos(a))
}

/// Squad between q1 (t = 0) and q2 (t = 1) with neighbours q0 and q3.
@usableFromInline @_alwaysEmitIntoClient
internal func _spSquad(_ q0: simd_double4, _ q1: simd_double4, _ q2: simd_double4, _ q3: simd_double4, _ t: Double) -> simd_double4 {
    func inner(_ prev: simd_double4, _ q: simd_double4, _ next: simd_double4) -> simd_double4 {
        let qi = _spQInv(q)
        let l = _spQLog(_spQMul(qi, next)) + _spQLog(_spQMul(qi, prev))
        return _spQMul(q, _spQExp(l * -0.25))
    }
    let s1 = inner(q0, q1, q2), s2 = inner(q1, q2, q3)
    return _spSlerp(_spSlerp(q1, q2, t, 2), _spSlerp(s1, s2, t, 2), 2 * t * (1 - t), 2)
}

/// self = swing * twist, twist about the axis.
@usableFromInline @_alwaysEmitIntoClient
internal func _spSwingTwist(_ q: simd_double4, _ axis: simd_double3) -> (simd_double4, simd_double4) {
    let n = _spNormalize(axis)
    let p = n * _spDot(_spImag(q), n)
    var twist = simd_double4(p.x, p.y, p.z, q.w)
    twist = twist / (twist * twist).sum().squareRoot()
    let swing = _spQMul(q, _spQInv(twist))
    return (swing / (swing * swing).sum().squareRoot(), twist)
}

/// Mirror a pose across the planes perpendicular to the axes in mask (x = 1, y = 2, z = 4).
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlipPose(_ p: simd_double3, _ q: simd_double4, _ mask: UInt32) -> (simd_double3, simd_double4) {
    guard mask == 1 || mask == 2 || mask == 4 else { return (p, q) }
    var p = p, q = q
    if mask & 1 != 0 { p.x = -p.x; q.y = -q.y; q.z = -q.z }
    if mask & 2 != 0 { p.y = -p.y; q.x = -q.x; q.z = -q.z }
    if mask & 4 != 0 { p.z = -p.z; q.x = -q.x; q.y = -q.y }
    return (p, q)
}

/// The diagonal of the reflection F of one axis (x = 1, y = 2, z = 4); nil for any other mask (SPAffineTransform3D.h:1098).
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlipScale(_ mask: UInt32) -> simd_double3? {
    guard mask == 1 || mask == 2 || mask == 4 else { return nil }
    return simd_double3(mask == 1 ? -1 : 1, mask == 2 ? -1 : 1, mask == 4 ? -1 : 1)
}

/// F * m * F for an affine matrix.
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlip43(_ m: simd_double4x3, _ mask: UInt32) -> simd_double4x3 {
    guard let f = _spFlipScale(mask) else { return m }
    let c0: simd_double3 = m.columns.0 * f * f.x, c1: simd_double3 = m.columns.1 * f * f.y
    let c2: simd_double3 = m.columns.2 * f * f.z, c3: simd_double3 = m.columns.3 * f
    return simd_double4x3(columns: (c0, c1, c2, c3))
}

/// F * m * F for a projective matrix, F leaving w alone.
@usableFromInline @_alwaysEmitIntoClient
internal func _spFlip44(_ m: simd_double4x4, _ mask: UInt32) -> simd_double4x4 {
    guard let f3 = _spFlipScale(mask) else { return m }
    let f = simd_double4(f3, 1)
    let c0: simd_double4 = m.columns.0 * f * f.x, c1: simd_double4 = m.columns.1 * f * f.y
    let c2: simd_double4 = m.columns.2 * f * f.z, c3: simd_double4 = m.columns.3 * f
    return simd_double4x4(columns: (c0, c1, c2, c3))
}

/// Shear with the named axis (raw 1, 2, 4) driving the other two coordinates.
@usableFromInline @_alwaysEmitIntoClient
internal func _spShear(_ v: simd_double3, _ axis: UInt32, _ f1: Double, _ f2: Double) -> simd_double3 {
    switch axis {
    case 1: return simd_double3(v.x, v.y + f1 * v.x, v.z + f2 * v.x)
    case 2: return simd_double3(v.x + f1 * v.y, v.y, v.z + f2 * v.y)
    default: return simd_double3(v.x + f1 * v.z, v.y + f2 * v.z, v.z)
    }
}

/// The shear matrix's linear columns.
@usableFromInline @_alwaysEmitIntoClient
internal func _spShearColumns(_ axis: UInt32, _ f1: Double, _ f2: Double) -> (simd_double3, simd_double3, simd_double3) {
    (_spShear(simd_double3(1, 0, 0), axis, f1, f2), _spShear(simd_double3(0, 1, 0), axis, f1, f2),
     _spShear(simd_double3(0, 0, 1), axis, f1, f2))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spWrapAngle(_ r: Double) -> Double {
    var r = r.truncatingRemainder(dividingBy: 2 * Double.pi)
    if r > Double.pi { r -= 2 * Double.pi } else if r <= -Double.pi { r += 2 * Double.pi }
    return r
}

/// (radius, inclination, azimuth): inclination is the elevation asin(y / r), azimuth is atan(x / z).
@usableFromInline @_alwaysEmitIntoClient
internal func _spToSpherical(_ v: simd_double3) -> simd_double3 {
    let r = _spLength(v)
    let inclination = r == 0 ? 0 : asin(v.y / r)
    let azimuth = (v.x == 0 && v.z == 0) ? 0 : atan(v.x / v.z)
    return simd_double3(r, inclination, azimuth)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spFromSpherical(_ r: Double, _ inclination: Double, _ azimuth: Double) -> simd_double3 {
    simd_double3(r * cos(inclination) * sin(azimuth), r * sin(inclination), r * cos(inclination) * cos(azimuth))
}

// MARK: 3x3 linear parts

@usableFromInline @_alwaysEmitIntoClient
internal func _spDet3(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> Double { _spDot(c0, _spCross(c1, c2)) }

/// Rows of the inverse (adjugate over determinant, no singularity check).
@usableFromInline @_alwaysEmitIntoClient
internal func _spInvRows3(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> (simd_double3, simd_double3, simd_double3) {
    let d = _spDet3(c0, c1, c2)
    return (_spCross(c1, c2) / d, _spCross(c2, c0) / d, _spCross(c0, c1) / d)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spInvApply3(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3, _ v: simd_double3) -> simd_double3 {
    if _spDet3(c0, c1, c2) == 0 { return simd_double3(repeating: .nan) }
    let r = _spInvRows3(c0, c1, c2)
    return simd_double3(_spDot(r.0, v), _spDot(r.1, v), _spDot(r.2, v))
}

/// Column lengths, all negated unless the determinant is >= 0 (SPAffineTransform3D.h:931).
@usableFromInline @_alwaysEmitIntoClient
internal func _spScaleComponent(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> simd_double3 {
    let s = simd_double3(_spLength(c0), _spLength(c1), _spLength(c2))
    return _spDet3(c0, c1, c2) >= 0 ? s : -s
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spIsUniform(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3, _ mask: UInt32) -> Bool {
    if !_spIsRectilinear(c0, c1, c2) { return false }
    let s = _spScaleComponent(c0, c1, c2)
    var picked: [Double] = []
    if mask & 1 != 0 { picked.append(s.x) }
    if mask & 2 != 0 { picked.append(s.y) }
    if mask & 4 != 0 { picked.append(s.z) }
    return picked.allSatisfy { $0 == picked[0] }
}

/// The rotation angle of the linear part is a multiple of 90 degrees (SPAffineTransform3D.h:841).
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsRectilinear(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> Bool {
    let q = _spQFromColumns(c0, c1, c2)
    let angle = 2 * atan2(_spLength(_spImag(q)), q.w)
    return abs(remainder(angle, Double.pi / 2)) < Double.ulpOfOne.squareRoot()
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spIsIdentity3(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> Bool {
    c0 == simd_double3(1, 0, 0) && c1 == simd_double3(0, 1, 0) && c2 == simd_double3(0, 0, 1)
}

/// The rotation of a linear part: columns over the signed scale, Gram-Schmidt orthonormalised; nil when the
/// quaternion is NaN (SPAffineTransform3D.h:945).
@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationOf(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> simd_double4? {
    let s = _spScaleComponent(c0, c1, c2)
    let a = c0 / s.x, b = c1 / s.y, c = c2 / s.z
    func along(_ v: simd_double3, _ u: simd_double3) -> simd_double3 { u * (_spDot(v, u) / _spDot(u, u)) }
    let b1 = b - along(b, a), c1 = c - along(c, a) - along(c, b1)
    let q = _spQFromColumns(_spNormalize(a), _spNormalize(b1), _spNormalize(c1))
    if q.x.isNaN || q.y.isNaN || q.z.isNaN || q.w.isNaN { return nil }
    return q / (q * q).sum().squareRoot()
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationColumns(_ q: simd_double4) -> (simd_double3, simd_double3, simd_double3) {
    (_spQAct(q, simd_double3(1, 0, 0)), _spQAct(q, simd_double3(0, 1, 0)), _spQAct(q, simd_double3(0, 0, 1)))
}
