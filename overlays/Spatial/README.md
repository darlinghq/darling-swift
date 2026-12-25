# libswiftSpatial (clean-room overlay)

The Swift overlay of the Spatial framework: Angle2D, Point3D, Vector3D, Size3D, Rotation3D, Rect3D, Ray3D,
Pose3D, ScaledPose3D, SphericalCoordinates3D, AffineTransform3D, ProjectiveTransform3D, their Float twins, the
protocols and the coordinate spaces.

Sources: a body-free specification (every declaration with its attributes and signature, plus a behavioural
description), black-box Mac probes X123, X124, X127, X131 and X132, Apple's public documentation, and the documented
semantics of the SDK's public C headers (`usr/include/Spatial/*.h`, cited as file:line; no inline body was copied). The SDK swiftinterface
was not read, and no Apple binary or private source was read.

## Layout

- `shims/` declares the C value types (and the members the SDK headers give Swift as C inline functions:
  `zero`, `infinity`, `isZero`, `isFinite`, `isNaN`, `Rotation3D.identity`, `Rect3DFloat.isNull`,
  `Angle2D.degrees`, `Rotation3D(angle:axis:)`) in a clang module named `Spatial`, re-exported by the overlay.
- `SpatialSupport.swift`: coding keys, shear decomposition, matrix scalar conversion.
- `SpatialHelpers*.swift`: geometry kernels on simd values; `SpatialHelpersFloat*.swift` is their Float twin.
- One group of files per type (`SpatialPoint*`, `SpatialRotation*`, ...), then `SpatialProtocols*` and
  `SpatialConformances*`. Members the SDK provides as C imports but the overlay needs as Swift declarations
  (`translated(by:)`, `concatenating(_:)`, `union(_:)`, ...) are `@_alwaysEmitIntoClient`, so they add no
  exported symbol.

## Behaviour the specification left open

The specification marks each item below UNSPECIFIED. Where a public C header or a Mac probe settles it, the entry
cites it and the overlay follows it; the rest keep the plain mathematical answer and are listed at the end.
Header paths are relative to `usr/include/Spatial/`; Float twins follow the Double headers.

1. `Axis3D` Codable: the raw value as a single integer. Mac probe X132 P1.
2. `AxisWithFactors` has exactly the three cases; each shears the other two coordinates by the factors times the
   named one (sizes as vectors, rects by origin and size, transforms as columns). Mac probe X132 P17.
3. `Angle2D.normalized` of a non-finite angle: NaN. header: SPAngle.h:360.
4. Hash (every type) agrees with `==`, including q and -q. Mac probe X132 P6.
5. `customMirror` children: the stored fields (`x, y, z`; `width, height, depth`; `origin, size`; `position,
   rotation` (`, scale`); `matrix`; `origin, direction`; EulerAngles `angles, order`). Mac probe X132 P7.
6. `Vector3D.normalized` / `normalize()` of the zero vector: NaN components. Mac probe X132 P2.
7. `Vector3D.projected(_:)` onto the zero vector: NaN. Mac probe X132 P3.
8. `Vector3D.reflected(_:)`: the normal is used as given. header: SPVector3D.h:430.
9. `Vector3D.rotation(to:)`: identity for parallel vectors, 180 degrees about +z for (1,0,0) to (-1,0,0), NaN for a
   zero vector. Mac probe X132 P4.
10. `Vector3D.smoothstep` with equal edges: 0 at and below the edge, 1 above it. Mac probe X132 P5.
11. Projective transforms act on vectors and sizes through M * (v, 0), no divide. header: SPVector3D.h:148,
    SPSize3D.h:343.
12. `unapplying` a singular transform from a vector or size: every lane NaN (the inverse is all +inf).
    header: SPVector3D.h:175, SPAffineTransform3D.h:854.
13. `Point3D.unapplying` a singular affine transform: every lane inf*x + inf*y + inf*z + inf (+inf when all
    components are positive, else NaN). header: SPPoint3D.h:326.
14. `Size3D` applying/unapplying poses and scaled poses: the size is treated as a vector. header: SPSize3D.h:459.
15. `contains` on sizes and rects: boundaries are inside. header: SPRect3D.h:653, SPSize3D.h:388.
16. `Size3D.intersection(_:)`: the intersection of the two standardised boxes at the origin; nil only for NaN.
    header: SPSize3D.h:397.
17. `isApproximatelyEqual`: absolute per-component test with a strict `<`; rotations do not accept the negated
    quaternion. header: Base.h:8, SPRotation3D.h:650.
18. Float description and JSON shapes mirror the Double ones. Mac probe X132 P8.
19. `RotationAxis3D` is stored as given; `.xy`, `.yz`, `.xz`, `.xyz` are the normalized sums. header (storage):
    SPRotationAxis3D.h:64.
20. `init(_ source: simd_packed_double4)`: Rotation3D takes x, y, z, w; the axis takes lanes 0..2.
    header: StructuresPackedDouble.h:176,217.
21. `RotationAxis3D` and `SphericalCoordinates3D` description and JSON follow Vector3D's pattern; spherical JSON keys
    `radius`, `inclination`, `azimuth` with plain radians. Mac probe X132 P9.
22. `Rotation3D` initializers store the quaternion as given. header: SPRotation3D.h:72.
23. `Rotation3D.axis`: zero when the unit axis is not finite (the identity). header: SPRotation3D.h:413. `angle` is in
    [0, 2pi] (270 degrees reads as 270). Mac probe X132 P10.
24. `Rotation3D.slerp(along: .automatic)`: the quaternions are interpolated as given, so a negated endpoint goes the
    long way. Mac probe X132 P11.
25. `Rotation3D.spline`: standard squad. Mac probe X132 P12 has three samples; its inputs are not in the output, so
    they are not yet a test.
26. `Rotation3D.swingTwist`: twist = normalize((projection of the imaginary part onto the axis, w)); swing =
    normalize(self * twist^-1). header: SPRotation3D.h:598-633.
27. `Rotation3D` (and Pose3D, ScaledPose3D) `==`: q and -q are equal; the hash uses a sign-canonical quaternion.
    header: SPRotation3D.h:106-110.
28. `EulerAngles.Order(rawValue:)` is not failable; any value other than 1 and 2 describes as "Unsupported order.".
    Mac probe X132 P13.
29. `Rect3D(points: [])` is `Rect3D.zero`. header: SPRect3D.h:664.
30. `Rect3D.cornerPoints`: from the origin (not standardised): origin, +y, +x+y, +x, then the same with +z.
    header: SPRect3D.h:680-714.
31. Negative rect sizes: min = origin + min(0, size), max = origin + max(0, size). header: SPRect3D.h:753,764.
32. `Rect3D.inset(by:)`: standardise, then origin + d and size - 2d. header: SPRect3D.h:795.
33. Rect applying poses, scaled poses and transforms: the bounding box of the 8 transformed corners. Unapplying
    gives the null rect (origin +inf, size 0) unless the transform is rectilinear, or the pose's rotation angle
    is within sqrt(ulpOfOne) of 0. header: SPRect3D.h:943,977-998,1087,1157; Structures.h:540.
34. `Rect3D.scaledBy` scales origin and size. header: SPRect3D.h:862.
35. `Rect3D.infinity`: origin +inf and size +inf. header: Structures.h:518; Mac probe X131 (min, max, center
    +inf; contains no point; union with the unit rect is origin 0, size inf; intersection is nil).
36. `Ray3D` with a zero direction keeps it zero. header: SPRay3D.h:28.
37. `Ray3D.intersects(_:)`: touching the box counts. header: SPRay3D.h:361.
38. Ray transforms re-normalize the direction. header: SPRay3D.h:154.
39. `Ray3D.isZero`: origin and direction both zero. header: SPRay3D.h:525.
40. `Pose3D(forward:up:)` and `ScaledPose3D(forward:scale:up:)` put the position at the origin.
    header: SPPose3D.h:267, SPScaledPose3D.h:303.
41. `Pose3D` / `ScaledPose3D` from a matrix or transform: the rotation is extracted as in item 52 (nil only when
    it is NaN); Pose3D ignores scale; ScaledPose3D needs the three scale components equal within sqrt(ulpOfOne);
    the bottom row is not checked. header: SPPose3D.h:288, SPScaledPose3D.h:330.
42. `Pose3D.isIdentity` / `ScaledPose3D.isIdentity`: approximately equal to the identity within sqrt(ulpOfOne).
    header: SPPose3D.h:195, SPScaledPose3D.h:220.
43. `ScaledPose3D.inverse` with scale 0: every field +inf. header: SPScaledPose3D.h:508; Structures.h:438.
44. `ScaledPose3D.rotated(by:)` keeps position and scale. header: SPScaledPose3D.h:396.
45. `Pose3D` / `ScaledPose3D` `flipped(along:)`: for one axis, the mirror F * pose * F; any other value returns
    the pose unchanged. header: SPPose3D.h:511, SPScaledPose3D.h:537.
46. `ScaledPose3D.description`: the Pose3D text with `, scale: S` and no closing parenthesis. Mac probe X132 P14.
47. `SphericalCoordinates3D(_ source: simd_packed_double4)`: radius, inclination, azimuth from lanes 0, 1, 2.
    header: StructuresPackedDouble.h:130.
48. Transform `init(scale:rotation:translation:)` composes T * R * S. header: SPAffineTransform3D.h:721.
49. `AffineTransform3D.init?(_ matrix: simd_double4x4)`: nil unless row 3 is (0, 0, 0, 1) within sqrt(ulpOfOne);
    finiteness is not checked. header: SPAffineTransform3D.h:612.
50. `ProjectiveTransform3D.translation` reads and writes xyz of column 3 without dividing by w.
    header: SPProjectiveTransform3D.h:1097.
51. `scaleComponent`: column lengths, all negated when the determinant is negative. header:
    SPAffineTransform3D.h:931. Mac probe X132 P15: (-1, 2, 3) reads as (-1, -2, -3) with a half turn about x.
52. `rotation` of a transform: the linear columns orthonormalised by classical Gram-Schmidt in x, y, z order
    (negated for a negative determinant), then Shepperd's trace-based matrix-to-quaternion conversion; nil for
    a singular or non-finite linear part, so a sheared transform still has a rotation.
53. Transform `flipped(along:)`: F * self * F for one axis; any other value returns self.
    header: SPAffineTransform3D.h:1098-1127.
54. `isUniform(overDimensions:)`: rectilinear first, then exact equality of the scale components.
    header: SPAffineTransform3D.h:808.
55. `ProjectiveTransform3D.description`: `(matrix: simd_double4x4(...))`. Mac probe X132 P14.
56. `isRectilinear`: the rotation angle of the linear part is a multiple of 90 degrees (Apple's documented rule).
    The angle comes from the orthonormalised matrix's trace, cos(theta) = (trace - 1) / 2, within 16
    sqrt(ulpOfOne) radians (2.4e-7 in Double; in Float about 5.5e-3 radians, roughly 0.3 degrees,
    so a Float transform within 0.3 degrees of a quarter turn counts as rectilinear).
57. `SIMD4(_:)`: lane 3 is 1 for Point3D and SphericalCoordinates3D, 0 for Vector3D, Size3D and RotationAxis3D. Mac
    probe X132 P16.
58. Coordinate-space conversion throws the internal `SpatialCoordinateConversionError`: `.noSharedAncestor` when the
    chains reach different roots, `.nonInvertibleTransform` when either root transform is singular. The type has
    no exported symbol in the SDK dylib. Mac probe X132 P18.

Still open: none; item 25's X132 samples need their inputs before they become a test.
