import Darwin
import simd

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

/// Scale extraction as column norms of the linear part (polar-decomposition stretch for an unsheared matrix),
/// all negated unless the determinant is >= 0 (SPAffineTransform3D.h:931).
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

/// The rotation angle of the linear part is a multiple of 90 degrees. The angle comes from the trace of the
/// orthonormalised rotation matrix, cos(theta) = (trace - 1) / 2 clamped to [-1, 1]. Tolerance 16 sqrt(ulpOfOne)
/// radians of the scalar type (2.4e-7 in Double, 5.5e-3 in Float): acos is ill-conditioned near 0 and pi, where a
/// few ulps of trace rounding move theta by about sqrt(ulp), so the bound sits above that and below any real tilt.
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsRectilinear(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> Bool {
    guard let r = _spOrthonormal(c0, c1, c2) else { return false }
    let c = Swift.min(Swift.max((r.0.x + r.1.y + r.2.z - 1) / 2, -1), 1)
    return abs(remainder(acos(c), Double.pi / 2)) < Double.ulpOfOne.squareRoot() * 16
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spIsIdentity3(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> Bool {
    c0 == simd_double3(1, 0, 0) && c1 == simd_double3(0, 1, 0) && c2 == simd_double3(0, 0, 1)
}

/// Classical Gram-Schmidt on the columns in x, y, z order (each column minus its projections on the earlier
/// basis vectors, then normalised), negated when the input has a negative determinant so the result is a proper
/// rotation. Nil for a singular or non-finite linear part.
@usableFromInline @_alwaysEmitIntoClient
internal func _spOrthonormal(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> (simd_double3, simd_double3, simd_double3)? {
    let det = _spDet3(c0, c1, c2)
    guard det.isFinite, det != 0 else { return nil }
    let e0 = _spNormalize(c0)
    let e1 = _spNormalize(c1 - e0 * _spDot(c1, e0))
    let e2 = _spNormalize(c2 - e0 * _spDot(c2, e0) - e1 * _spDot(c2, e1))
    return det < 0 ? (-e0, -e1, -e2) : (e0, e1, e2)
}

/// The rotation of a linear part: Gram-Schmidt orthonormalisation (_spOrthonormal), then Shepperd's trace-based
/// matrix-to-quaternion conversion (_spQFromColumns). Nil for a singular or non-finite linear part.
@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationOf(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) -> simd_double4? {
    guard let r = _spOrthonormal(c0, c1, c2) else { return nil }
    let q = _spQFromColumns(r.0, r.1, r.2)
    guard q.x.isFinite, q.y.isFinite, q.z.isFinite, q.w.isFinite else { return nil }
    return q / (q * q).sum().squareRoot()
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationColumns(_ q: simd_double4) -> (simd_double3, simd_double3, simd_double3) {
    (_spQAct(q, simd_double3(1, 0, 0)), _spQAct(q, simd_double3(0, 1, 0)), _spQAct(q, simd_double3(0, 0, 1)))
}

// MARK: 4x3 affine matrices

@usableFromInline @_alwaysEmitIntoClient
internal func _spLin(_ m: simd_double4x3, _ v: simd_double3) -> simd_double3 {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffinePoint(_ m: simd_double4x3, _ p: simd_double3) -> simd_double3 { _spLin(m, p) + m.columns.3 }

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineMul(_ a: simd_double4x3, _ b: simd_double4x3) -> simd_double4x3 {
    simd_double4x3(columns: (_spLin(a, b.columns.0), _spLin(a, b.columns.1), _spLin(a, b.columns.2), _spAffinePoint(a, b.columns.3)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineMake(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3, _ t: simd_double3) -> simd_double4x3 {
    simd_double4x3(columns: (c0, c1, c2, t))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineIdentity() -> simd_double4x3 {
    _spAffineMake(simd_double3(1, 0, 0), simd_double3(0, 1, 0), simd_double3(0, 0, 1), simd_double3(0, 0, 0))
}

/// Translation * rotation * scale.
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineTRS(_ s: simd_double3, _ q: simd_double4, _ t: simd_double3) -> simd_double4x3 {
    let r = _spRotationColumns(q)
    return _spAffineMake(r.0 * s.x, r.1 * s.y, r.2 * s.z, t)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineScaleColumns(_ m: simd_double4x3, _ s: simd_double3) -> simd_double4x3 {
    _spAffineMake(m.columns.0 * s.x, m.columns.1 * s.y, m.columns.2 * s.z, m.columns.3)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineDet(_ m: simd_double4x3) -> Double { _spDet3(m.columns.0, m.columns.1, m.columns.2) }

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineInverse(_ m: simd_double4x3) -> simd_double4x3? {
    let d = _spAffineDet(m)
    guard d != 0, d.isFinite else { return nil }
    let r = _spInvRows3(m.columns.0, m.columns.1, m.columns.2)
    let c0 = simd_double3(r.0.x, r.1.x, r.2.x), c1 = simd_double3(r.0.y, r.1.y, r.2.y), c2 = simd_double3(r.0.z, r.1.z, r.2.z)
    let t = -(c0 * m.columns.3.x + c1 * m.columns.3.y + c2 * m.columns.3.z)
    return _spAffineMake(c0, c1, c2, t)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spNear43(_ a: simd_double4x3, _ b: simd_double4x3, _ t: Double) -> Bool {
    _spNear3(a.columns.0, b.columns.0, t) && _spNear3(a.columns.1, b.columns.1, t)
        && _spNear3(a.columns.2, b.columns.2, t) && _spNear3(a.columns.3, b.columns.3, t)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spEq43(_ a: simd_double4x3, _ b: simd_double4x3) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2 && a.columns.3 == b.columns.3
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineTo44(_ m: simd_double4x3) -> simd_double4x4 {
    let c = m.columns
    return simd_double4x4(columns: (simd_double4(c.0.x, c.0.y, c.0.z, 0), simd_double4(c.1.x, c.1.y, c.1.z, 0),
                                    simd_double4(c.2.x, c.2.y, c.2.z, 0), simd_double4(c.3.x, c.3.y, c.3.z, 1)))
}

/// The top three rows of each column.
@usableFromInline @_alwaysEmitIntoClient
internal func _spTruncate(_ m: simd_double4x4) -> simd_double4x3 {
    let c = m.columns
    return _spAffineMake(simd_double3(c.0.x, c.0.y, c.0.z), simd_double3(c.1.x, c.1.y, c.1.z),
                         simd_double3(c.2.x, c.2.y, c.2.z), simd_double3(c.3.x, c.3.y, c.3.z))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spIsFinite44(_ m: simd_double4x4) -> Bool {
    let c = m.columns
    return [c.0, c.1, c.2, c.3].allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.z.isFinite && $0.w.isFinite }
}

/// The truncation of an affine 4x4 whose last row is (0, 0, 0, 1) within sqrt(ulpOfOne); nil otherwise
/// (SPAffineTransform3D.h:612).
@usableFromInline @_alwaysEmitIntoClient
internal func _spTruncateChecked(_ m: simd_double4x4) -> simd_double4x3? {
    let c = m.columns, t = Double.ulpOfOne.squareRoot()
    guard abs(c.0.w) < t, abs(c.1.w) < t, abs(c.2.w) < t, abs(c.3.w - 1) < t else { return nil }
    return _spTruncate(m)
}

// MARK: 4x4 projective matrices

@usableFromInline @_alwaysEmitIntoClient
internal func _spMul4(_ m: simd_double4x4, _ v: simd_double4) -> simd_double4 {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z + m.columns.3 * v.w
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spMul44(_ a: simd_double4x4, _ b: simd_double4x4) -> simd_double4x4 {
    simd_double4x4(columns: (_spMul4(a, b.columns.0), _spMul4(a, b.columns.1), _spMul4(a, b.columns.2), _spMul4(a, b.columns.3)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spIdentity44() -> simd_double4x4 { _spAffineTo44(_spAffineIdentity()) }

/// M * (p, 1), divided by the resulting w.
@usableFromInline @_alwaysEmitIntoClient
internal func _spProjPoint(_ m: simd_double4x4, _ p: simd_double3) -> simd_double3 {
    let r = _spMul4(m, simd_double4(p.x, p.y, p.z, 1))
    return simd_double3(r.x, r.y, r.z) / r.w
}

/// xyz of M * (v, 0).
@usableFromInline @_alwaysEmitIntoClient
internal func _spProjVector(_ m: simd_double4x4, _ v: simd_double3) -> simd_double3 {
    _spImag(_spMul4(m, simd_double4(v.x, v.y, v.z, 0)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spUpper(_ m: simd_double4x4) -> (simd_double3, simd_double3, simd_double3) {
    (_spImag(m.columns.0), _spImag(m.columns.1), _spImag(m.columns.2))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spScaleColumns44(_ m: simd_double4x4, _ s: simd_double3) -> simd_double4x4 {
    simd_double4x4(columns: (m.columns.0 * s.x, m.columns.1 * s.y, m.columns.2 * s.z, m.columns.3))
}

/// Determinant and adjugate-over-determinant inverse (no singularity check).
@usableFromInline @_alwaysEmitIntoClient
internal func _spInverse44Unchecked(_ m: simd_double4x4) -> (Double, simd_double4x4) {
    let c = m.columns
    let m00 = c.0.x, m10 = c.0.y, m20 = c.0.z, m30 = c.0.w
    let m01 = c.1.x, m11 = c.1.y, m21 = c.1.z, m31 = c.1.w
    let m02 = c.2.x, m12 = c.2.y, m22 = c.2.z, m32 = c.2.w
    let m03 = c.3.x, m13 = c.3.y, m23 = c.3.z, m33 = c.3.w
    let s0 = m00 * m11 - m10 * m01, s1 = m00 * m12 - m10 * m02, s2 = m00 * m13 - m10 * m03
    let s3 = m01 * m12 - m11 * m02, s4 = m01 * m13 - m11 * m03, s5 = m02 * m13 - m12 * m03
    let k5 = m22 * m33 - m32 * m23, k4 = m21 * m33 - m31 * m23, k3 = m21 * m32 - m31 * m22
    let k2 = m20 * m33 - m30 * m23, k1 = m20 * m32 - m30 * m22, k0 = m20 * m31 - m30 * m21
    let det = s0 * k5 - s1 * k4 + s2 * k3 + s3 * k2 - s4 * k1 + s5 * k0
    let col0 = simd_double4(m11 * k5 - m12 * k4 + m13 * k3, -m10 * k5 + m12 * k2 - m13 * k1,
                            m10 * k4 - m11 * k2 + m13 * k0, -m10 * k3 + m11 * k1 - m12 * k0)
    let col1 = simd_double4(-m01 * k5 + m02 * k4 - m03 * k3, m00 * k5 - m02 * k2 + m03 * k1,
                            -m00 * k4 + m01 * k2 - m03 * k0, m00 * k3 - m01 * k1 + m02 * k0)
    let col2 = simd_double4(m31 * s5 - m32 * s4 + m33 * s3, -m30 * s5 + m32 * s2 - m33 * s1,
                            m30 * s4 - m31 * s2 + m33 * s0, -m30 * s3 + m31 * s1 - m32 * s0)
    let col3 = simd_double4(-m21 * s5 + m22 * s4 - m23 * s3, m20 * s5 - m22 * s2 + m23 * s1,
                            -m20 * s4 + m21 * s2 - m23 * s0, m20 * s3 - m21 * s1 + m22 * s0)
    return (det, simd_double4x4(columns: (col0 / det, col1 / det, col2 / det, col3 / det)))
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spInverse44(_ m: simd_double4x4) -> simd_double4x4? {
    let (d, inv) = _spInverse44Unchecked(m)
    guard d != 0, d.isFinite else { return nil }
    return inv
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spNear44(_ a: simd_double4x4, _ b: simd_double4x4, _ t: Double) -> Bool {
    _spNear4(a.columns.0, b.columns.0, t) && _spNear4(a.columns.1, b.columns.1, t)
        && _spNear4(a.columns.2, b.columns.2, t) && _spNear4(a.columns.3, b.columns.3, t)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spEq44(_ a: simd_double4x4, _ b: simd_double4x4) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2 && a.columns.3 == b.columns.3
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spPoseMatrix(_ p: simd_double3, _ q: simd_double4, _ s: Double) -> simd_double4x4 {
    _spAffineTo44(_spAffineTRS(simd_double3(s, s, s), q, p))
}

/// TRS decomposition (translation column, rotation and scale of the linear part).
/// Position, rotation and (with allowScale) the uniform scale of a 4x4 read as a projective transform: nil when
/// no rotation can be extracted or the scale is not uniform within sqrt(ulpOfOne) (SPPose3D.h:288,
/// SPScaledPose3D.h:330). The bottom row is not checked.
@usableFromInline @_alwaysEmitIntoClient
internal func _spDecompose(_ m: simd_double4x4, _ allowScale: Bool) -> (simd_double3, simd_double4, Double)? {
    let c0 = simd_double3(m.columns.0.x, m.columns.0.y, m.columns.0.z)
    let c1 = simd_double3(m.columns.1.x, m.columns.1.y, m.columns.1.z)
    let c2 = simd_double3(m.columns.2.x, m.columns.2.y, m.columns.2.z)
    guard let q = _spRotationOf(c0, c1, c2) else { return nil }
    let p = simd_double3(m.columns.3.x, m.columns.3.y, m.columns.3.z)
    if !allowScale { return (p, q, 1) }
    let s = _spScaleComponent(c0, c1, c2), t = Double.ulpOfOne.squareRoot()
    guard abs(s.x - s.y) < t, abs(s.z - s.y) < t else { return nil }
    return (p, q, s.x)
}

// MARK: boxes and rays

@usableFromInline @_alwaysEmitIntoClient
internal func _spInBox(_ p: simd_double3, _ lo: simd_double3, _ hi: simd_double3) -> Bool {
    p.x >= lo.x && p.y >= lo.y && p.z >= lo.z && p.x <= hi.x && p.y <= hi.y && p.z <= hi.z
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spBoxLo(_ o: simd_double3, _ s: simd_double3) -> simd_double3 { pointwiseMin(o, o + s) }

@usableFromInline @_alwaysEmitIntoClient
internal func _spBoxHi(_ o: simd_double3, _ s: simd_double3) -> simd_double3 { pointwiseMax(o, o + s) }

/// The 8 corners from the origin: front face (z = 0) origin, +y, +x+y, +x, then the back face (+z) in the same
/// order (SPRect3D.h:680).
@usableFromInline @_alwaysEmitIntoClient
internal func _spCorners(_ o: simd_double3, _ s: simd_double3) -> [simd_double3] {
    let face: [simd_double3] = [simd_double3(0, 0, 0), simd_double3(0, 1, 0), simd_double3(1, 1, 0), simd_double3(1, 0, 0)]
    return (face + face.map { $0 + simd_double3(0, 0, 1) }).map { o + s * $0 }
}

/// A ray direction: normalised unless it is zero, which stays zero (SPRay3D.h:28).
@usableFromInline @_alwaysEmitIntoClient
internal func _spRayDir(_ v: simd_double3) -> simd_double3 { v == simd_double3(0, 0, 0) ? v : _spNormalize(v) }

/// The invalid rect: origin +inf, size 0 (Structures.h:540).
@usableFromInline @_alwaysEmitIntoClient
internal func _spRectNullVectors() -> (simd_double3, simd_double3) { (simd_double3(repeating: .infinity), simd_double3(0, 0, 0)) }

/// (lo, hi) of the points; zeros for no points.
@usableFromInline @_alwaysEmitIntoClient
internal func _spBounds(_ pts: [simd_double3]) -> (simd_double3, simd_double3) {
    guard var lo = pts.first else { return (simd_double3(0, 0, 0), simd_double3(0, 0, 0)) }
    var hi = lo
    for p in pts.dropFirst() { lo = pointwiseMin(lo, p); hi = pointwiseMax(hi, p) }
    return (lo, hi)
}

@usableFromInline @_alwaysEmitIntoClient
internal func _spRayHitsBox(_ o: simd_double3, _ d: simd_double3, _ lo: simd_double3, _ hi: simd_double3) -> Bool {
    var tmin: Double = 0, tmax = Double.infinity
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
