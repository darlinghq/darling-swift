import Darwin
import simd

// MARK: 3x3 linear parts

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spDet3F(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> Float { _spDotF(c0, _spCrossF(c1, c2)) }

/// Rows of the inverse (adjugate over determinant, no singularity check).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spInvRows3F(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> (simd_float3, simd_float3, simd_float3) {
    let d = _spDet3F(c0, c1, c2)
    return (_spCrossF(c1, c2) / d, _spCrossF(c2, c0) / d, _spCrossF(c0, c1) / d)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spInvApply3F(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3, _ v: simd_float3) -> simd_float3 {
    if _spDet3F(c0, c1, c2) == 0 { return simd_float3(repeating: .nan) }
    let r = _spInvRows3F(c0, c1, c2)
    return simd_float3(_spDotF(r.0, v), _spDotF(r.1, v), _spDotF(r.2, v))
}

/// Scale extraction as column norms of the linear part (polar-decomposition stretch for an unsheared matrix),
/// all negated unless the determinant is >= 0 (SPAffineTransform3D.h:931).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spScaleComponentF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> simd_float3 {
    let s = simd_float3(_spLengthF(c0), _spLengthF(c1), _spLengthF(c2))
    return _spDet3F(c0, c1, c2) >= 0 ? s : -s
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsUniformF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3, _ mask: UInt32) -> Bool {
    if !_spIsRectilinearF(c0, c1, c2) { return false }
    let s = _spScaleComponentF(c0, c1, c2)
    var picked: [Float] = []
    if mask & 1 != 0 { picked.append(s.x) }
    if mask & 2 != 0 { picked.append(s.y) }
    if mask & 4 != 0 { picked.append(s.z) }
    return picked.allSatisfy { $0 == picked[0] }
}

/// The rotation angle of the linear part is a multiple of 90 degrees. The angle comes from the trace of the
/// orthonormalised rotation matrix, cos(theta) = (trace - 1) / 2 clamped to [-1, 1]. Tolerance 16 sqrt(ulpOfOne)
/// radians of the scalar type (2.4e-7 in Float, 5.5e-3 in Float): acos is ill-conditioned near 0 and pi, where a
/// few ulps of trace rounding move theta by about sqrt(ulp), so the bound sits above that and below any real tilt.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsRectilinearF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> Bool {
    guard let r = _spOrthonormalF(c0, c1, c2) else { return false }
    let c = Swift.min(Swift.max((r.0.x + r.1.y + r.2.z - 1) / 2, -1), 1)
    return abs(remainder(acos(c), Float.pi / 2)) < Float.ulpOfOne.squareRoot() * 16
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsIdentity3F(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> Bool {
    c0 == simd_float3(1, 0, 0) && c1 == simd_float3(0, 1, 0) && c2 == simd_float3(0, 0, 1)
}

/// Classical Gram-Schmidt on the columns in x, y, z order (each column minus its projections on the earlier
/// basis vectors, then normalised), negated when the input has a negative determinant so the result is a proper
/// rotation. Nil for a singular or non-finite linear part.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spOrthonormalF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> (simd_float3, simd_float3, simd_float3)? {
    let det = _spDet3F(c0, c1, c2)
    guard det.isFinite, det != 0 else { return nil }
    let e0 = _spNormalizeF(c0)
    let e1 = _spNormalizeF(c1 - e0 * _spDotF(c1, e0))
    let e2 = _spNormalizeF(c2 - e0 * _spDotF(c2, e0) - e1 * _spDotF(c2, e1))
    return det < 0 ? (-e0, -e1, -e2) : (e0, e1, e2)
}

/// The rotation of a linear part: Gram-Schmidt orthonormalisation (_spOrthonormalF), then Shepperd's trace-based
/// matrix-to-quaternion conversion (_spQFromColumnsF). Nil for a singular or non-finite linear part.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationOfF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3) -> simd_float4? {
    guard let r = _spOrthonormalF(c0, c1, c2) else { return nil }
    let q = _spQFromColumnsF(r.0, r.1, r.2)
    guard q.x.isFinite, q.y.isFinite, q.z.isFinite, q.w.isFinite else { return nil }
    return q / (q * q).sum().squareRoot()
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spRotationColumnsF(_ q: simd_float4) -> (simd_float3, simd_float3, simd_float3) {
    (_spQActF(q, simd_float3(1, 0, 0)), _spQActF(q, simd_float3(0, 1, 0)), _spQActF(q, simd_float3(0, 0, 1)))
}

// MARK: 4x3 affine matrices

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spLinF(_ m: simd_float4x3, _ v: simd_float3) -> simd_float3 {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffinePointF(_ m: simd_float4x3, _ p: simd_float3) -> simd_float3 { _spLinF(m, p) + m.columns.3 }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineMulF(_ a: simd_float4x3, _ b: simd_float4x3) -> simd_float4x3 {
    simd_float4x3(columns: (_spLinF(a, b.columns.0), _spLinF(a, b.columns.1), _spLinF(a, b.columns.2), _spAffinePointF(a, b.columns.3)))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineMakeF(_ c0: simd_float3, _ c1: simd_float3, _ c2: simd_float3, _ t: simd_float3) -> simd_float4x3 {
    simd_float4x3(columns: (c0, c1, c2, t))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineIdentityF() -> simd_float4x3 {
    _spAffineMakeF(simd_float3(1, 0, 0), simd_float3(0, 1, 0), simd_float3(0, 0, 1), simd_float3(0, 0, 0))
}

/// Translation * rotation * scale.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineTRSF(_ s: simd_float3, _ q: simd_float4, _ t: simd_float3) -> simd_float4x3 {
    let r = _spRotationColumnsF(q)
    return _spAffineMakeF(r.0 * s.x, r.1 * s.y, r.2 * s.z, t)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineScaleColumnsF(_ m: simd_float4x3, _ s: simd_float3) -> simd_float4x3 {
    _spAffineMakeF(m.columns.0 * s.x, m.columns.1 * s.y, m.columns.2 * s.z, m.columns.3)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineDetF(_ m: simd_float4x3) -> Float { _spDet3F(m.columns.0, m.columns.1, m.columns.2) }

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineInverseF(_ m: simd_float4x3) -> simd_float4x3? {
    let d = _spAffineDetF(m)
    guard d != 0, d.isFinite else { return nil }
    let r = _spInvRows3F(m.columns.0, m.columns.1, m.columns.2)
    let c0 = simd_float3(r.0.x, r.1.x, r.2.x), c1 = simd_float3(r.0.y, r.1.y, r.2.y), c2 = simd_float3(r.0.z, r.1.z, r.2.z)
    let t = -(c0 * m.columns.3.x + c1 * m.columns.3.y + c2 * m.columns.3.z)
    return _spAffineMakeF(c0, c1, c2, t)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spNear43F(_ a: simd_float4x3, _ b: simd_float4x3, _ t: Float) -> Bool {
    _spNear3F(a.columns.0, b.columns.0, t) && _spNear3F(a.columns.1, b.columns.1, t)
        && _spNear3F(a.columns.2, b.columns.2, t) && _spNear3F(a.columns.3, b.columns.3, t)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spEq43F(_ a: simd_float4x3, _ b: simd_float4x3) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2 && a.columns.3 == b.columns.3
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spAffineTo44F(_ m: simd_float4x3) -> simd_float4x4 {
    let c = m.columns
    return simd_float4x4(columns: (simd_float4(c.0.x, c.0.y, c.0.z, 0), simd_float4(c.1.x, c.1.y, c.1.z, 0),
                                    simd_float4(c.2.x, c.2.y, c.2.z, 0), simd_float4(c.3.x, c.3.y, c.3.z, 1)))
}

/// The top three rows of each column.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spTruncateF(_ m: simd_float4x4) -> simd_float4x3 {
    let c = m.columns
    return _spAffineMakeF(simd_float3(c.0.x, c.0.y, c.0.z), simd_float3(c.1.x, c.1.y, c.1.z),
                         simd_float3(c.2.x, c.2.y, c.2.z), simd_float3(c.3.x, c.3.y, c.3.z))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spIsFinite44F(_ m: simd_float4x4) -> Bool {
    let c = m.columns
    return [c.0, c.1, c.2, c.3].allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.z.isFinite && $0.w.isFinite }
}

/// The truncation of an affine 4x4 whose last row is (0, 0, 0, 1) within sqrt(ulpOfOne); nil otherwise
/// (SPAffineTransform3D.h:612).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spTruncateCheckedF(_ m: simd_float4x4) -> simd_float4x3? {
    let c = m.columns, t = Float.ulpOfOne.squareRoot()
    guard abs(c.0.w) < t, abs(c.1.w) < t, abs(c.2.w) < t, abs(c.3.w - 1) < t else { return nil }
    return _spTruncateF(m)
}

// MARK: 4x4 projective matrices

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spMul4F(_ m: simd_float4x4, _ v: simd_float4) -> simd_float4 {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z + m.columns.3 * v.w
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spMul44F(_ a: simd_float4x4, _ b: simd_float4x4) -> simd_float4x4 {
    simd_float4x4(columns: (_spMul4F(a, b.columns.0), _spMul4F(a, b.columns.1), _spMul4F(a, b.columns.2), _spMul4F(a, b.columns.3)))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spIdentity44F() -> simd_float4x4 { _spAffineTo44F(_spAffineIdentityF()) }

/// M * (p, 1), divided by the resulting w.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spProjPointF(_ m: simd_float4x4, _ p: simd_float3) -> simd_float3 {
    let r = _spMul4F(m, simd_float4(p.x, p.y, p.z, 1))
    return simd_float3(r.x, r.y, r.z) / r.w
}

/// xyz of M * (v, 0).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spProjVectorF(_ m: simd_float4x4, _ v: simd_float3) -> simd_float3 {
    _spImagF(_spMul4F(m, simd_float4(v.x, v.y, v.z, 0)))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spUpperF(_ m: simd_float4x4) -> (simd_float3, simd_float3, simd_float3) {
    (_spImagF(m.columns.0), _spImagF(m.columns.1), _spImagF(m.columns.2))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spScaleColumns44F(_ m: simd_float4x4, _ s: simd_float3) -> simd_float4x4 {
    simd_float4x4(columns: (m.columns.0 * s.x, m.columns.1 * s.y, m.columns.2 * s.z, m.columns.3))
}

/// Determinant and adjugate-over-determinant inverse (no singularity check).
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spInverse44UncheckedF(_ m: simd_float4x4) -> (Float, simd_float4x4) {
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
    let col0 = simd_float4(m11 * k5 - m12 * k4 + m13 * k3, -m10 * k5 + m12 * k2 - m13 * k1,
                            m10 * k4 - m11 * k2 + m13 * k0, -m10 * k3 + m11 * k1 - m12 * k0)
    let col1 = simd_float4(-m01 * k5 + m02 * k4 - m03 * k3, m00 * k5 - m02 * k2 + m03 * k1,
                            -m00 * k4 + m01 * k2 - m03 * k0, m00 * k3 - m01 * k1 + m02 * k0)
    let col2 = simd_float4(m31 * s5 - m32 * s4 + m33 * s3, -m30 * s5 + m32 * s2 - m33 * s1,
                            m30 * s4 - m31 * s2 + m33 * s0, -m30 * s3 + m31 * s1 - m32 * s0)
    let col3 = simd_float4(-m21 * s5 + m22 * s4 - m23 * s3, m20 * s5 - m22 * s2 + m23 * s1,
                            -m20 * s4 + m21 * s2 - m23 * s0, m20 * s3 - m21 * s1 + m22 * s0)
    return (det, simd_float4x4(columns: (col0 / det, col1 / det, col2 / det, col3 / det)))
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spInverse44F(_ m: simd_float4x4) -> simd_float4x4? {
    let (d, inv) = _spInverse44UncheckedF(m)
    guard d != 0, d.isFinite else { return nil }
    return inv
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spNear44F(_ a: simd_float4x4, _ b: simd_float4x4, _ t: Float) -> Bool {
    _spNear4F(a.columns.0, b.columns.0, t) && _spNear4F(a.columns.1, b.columns.1, t)
        && _spNear4F(a.columns.2, b.columns.2, t) && _spNear4F(a.columns.3, b.columns.3, t)
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spEq44F(_ a: simd_float4x4, _ b: simd_float4x4) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2 && a.columns.3 == b.columns.3
}

@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spPoseMatrixF(_ p: simd_float3, _ q: simd_float4, _ s: Float) -> simd_float4x4 {
    _spAffineTo44F(_spAffineTRSF(simd_float3(s, s, s), q, p))
}

/// TRS decomposition (translation column, rotation and scale of the linear part).
/// Position, rotation and (with allowScale) the uniform scale of a 4x4 read as a projective transform: nil when
/// no rotation can be extracted or the scale is not uniform within sqrt(ulpOfOne) (SPPose3D.h:288,
/// SPScaledPose3D.h:330). The bottom row is not checked.
@available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *)
@usableFromInline @_alwaysEmitIntoClient
internal func _spDecomposeF(_ m: simd_float4x4, _ allowScale: Bool) -> (simd_float3, simd_float4, Float)? {
    let c0 = simd_float3(m.columns.0.x, m.columns.0.y, m.columns.0.z)
    let c1 = simd_float3(m.columns.1.x, m.columns.1.y, m.columns.1.z)
    let c2 = simd_float3(m.columns.2.x, m.columns.2.y, m.columns.2.z)
    guard let q = _spRotationOfF(c0, c1, c2) else { return nil }
    let p = simd_float3(m.columns.3.x, m.columns.3.y, m.columns.3.z)
    if !allowScale { return (p, q, 1) }
    let s = _spScaleComponentF(c0, c1, c2), t = Float.ulpOfOne.squareRoot()
    guard abs(s.x - s.y) < t, abs(s.z - s.y) < t else { return nil }
    return (p, q, s.x)
}
