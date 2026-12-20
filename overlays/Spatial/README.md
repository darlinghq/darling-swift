# libswiftSpatial (clean-room overlay)

The Swift overlay of the Spatial framework: Angle2D, Point3D, Vector3D, Size3D, Rotation3D, Rect3D, Ray3D,
Pose3D, ScaledPose3D, SphericalCoordinates3D, AffineTransform3D, ProjectiveTransform3D, their Float twins, the
protocols and the coordinate spaces.

Sources: a body-free specification (every declaration with its attributes and signature, plus a behavioural
description), black-box Mac probes X123, X124 and X127, and Apple's public documentation. The SDK swiftinterface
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

## Behaviour no source settles

Each item below is marked UNSPECIFIED in the specification; the overlay implements the plain mathematical answer.

1. `Axis3D` Codable: the raw value as a single integer.
2. Unknown `AxisWithFactors` cases trap with "Unsupported shear".
3. `Angle2D.normalized` of a non-finite angle: NaN.
4. Hash feeding order (every type): the stored components in declaration order; `-0.0` and `0.0` hash equal.
5. `customMirror` children (every type except the probed `Point3D` and `Rotation3D`): the stored fields
   (`radians`; `x, y, z`; `width, height, depth`; `origin, size`; `origin, direction`; `position, rotation`
   (`, scale`); `radius, inclination, azimuth`; `matrix`).
6. `Vector3D.normalized` / `normalize()` of the zero vector: NaN components.
7. `Vector3D.projected(_:)` onto the zero vector: NaN.
8. `Vector3D.reflected(_:)`: the normal is used as given.
9. `Vector3D.rotation(to:)`: identity for parallel vectors, a half turn about an axis perpendicular to self for
   antiparallel ones, NaN for a zero vector.
10. `Vector3D.smoothstep` with equal edges: the formula as written (NaN or a clamped infinity).
11. Projective transforms act on vectors (and sizes) through their upper-left 3x3; the perspective row is ignored.
12. `unapplying` a singular transform from a vector or size: adjugate over determinant (NaN/inf, no trap).
13. `Point3D.unapplying` a singular transform other than the probed shape: `.infinity`.
14. `Size3D` applying/unapplying poses, scaled poses and transforms: the size is treated as a vector.
15. `contains(anyOf:)`, `contains(point:)`, `contains(_:)` on sizes and rects: boundaries are inside.
16. `Size3D.intersection(_:)` is nil when any component of the minimum is negative or NaN.
17. `isApproximatelyEqual`: absolute per-component test; rotations also accept the negated quaternion.
18. Float description and JSON shapes mirror the Double ones.
19. `RotationAxis3D` is stored as given (not normalized); `.xy`, `.yz`, `.xz`, `.xyz` are the normalized sums.
20. `init(_ source: simd_packed_double4)` (RotationAxis3D, Rotation3D, SphericalCoordinates3D): lanes 0..2
    (Rotation3D: all four lanes as x, y, z, w); w ignored elsewhere.
21. `RotationAxis3D` and `SphericalCoordinates3D` Hashable/Codable/description follow Vector3D's pattern
    (`{"x":..}`; `(radius: R, inclination: <Angle2D>, azimuth: <Angle2D>)`, keys `radius`, `inclination`,
    `azimuth`).
22. `Rotation3D` initializers store the quaternion as given (no normalization).
23. `Rotation3D.angle` is in [0, 2pi]; the identity's axis is (0, 0, 1).
24. `Rotation3D.slerp(along: .automatic)`: the quaternions are interpolated as given.
25. `Rotation3D.spline`: standard squad with s_i = q_i exp(-(log(q_i^-1 q_i+1) + log(q_i^-1 q_i-1)) / 4).
26. `Rotation3D.swingTwist`: twist = normalize(projection of the imaginary part onto the axis, w); swing =
    self * twist^-1.
27. `Rotation3D` (and Pose3D, ScaledPose3D) `==` compares quaternion lanes exactly (q and -q differ).
28. `EulerAngles.Order.description` for other raw values: `EulerAngles.Order(rawValue: N)`.
29. `Rect3D(points: [])` is `Rect3D.zero`.
30. `Rect3D.cornerPoints`: from the min corner, x varying fastest, then y, then z.
31. Negative rect sizes: min/max are the componentwise min/max of origin and origin + size.
32. `Rect3D.inset(by:)`: origin + d, size - 2d.
33. Rect applying/unapplying poses, scaled poses and transforms (and `rotated(by:)`): the axis-aligned bounding
    box of the 8 transformed corners.
34. `Rect3D.scaledBy` scales origin and size (about the world origin).
35. `Rect3D.infinity`: origin -inf, size +inf.
36. `Ray3D` with a zero direction: NaN direction.
37. `Ray3D.intersects(_:)`: touching the box counts.
38. Ray transforms re-normalize the direction.
39. `Ray3D.isZero`: origin and direction both zero.
40. `Pose3D(forward:up:)` and `ScaledPose3D(forward:scale:up:)` put the position at the origin.
41. `Pose3D` / `ScaledPose3D` matrix initializers reject a bottom row other than (0, 0, 0, 1), non-finite
    entries, a non-orthogonal linear part (after removing a uniform scale), a non-uniform scale (ScaledPose3D)
    or a scale other than 1 (Pose3D), with tolerance 16 sqrt(ulpOfOne), relative for the scale.
42. `Pose3D.isIdentity` / `ScaledPose3D.isIdentity`: exact.
43. `ScaledPose3D.inverse` with scale 0: inf/NaN, no trap.
44. `ScaledPose3D.rotated(by:)` keeps position and scale.
45. `Pose3D` / `ScaledPose3D` `flipped(along:)`: negate the position component of each axis in the set and the
    quaternion's imaginary components on the other two axes.
46. `ScaledPose3D.description`: the Pose3D text with `, scale: S` before the closing parenthesis.
47. `SphericalCoordinates3D(_ source: simd_packed_double4)`: radius, inclination, azimuth from lanes 0, 1, 2.
48. Transform initializers `init(scale:rotation:translation:)` compose T * R * S.
49. `AffineTransform3D.init?(_ matrix: simd_double4x4)` and friends: nil unless row 3 is (0, 0, 0, 1) and every
    entry is finite.
50. `ProjectiveTransform3D.translation` reads and writes xyz of column 3 without dividing by w.
51. `scaleComponent`: column lengths of the upper 3x3, x negated for a negative determinant; the deprecated
    `scale` is nil when any factor is non-finite.
52. `rotation` of a transform: columns divided by their lengths; nil if singular, non-finite, or not orthonormal
    within 16 sqrt(ulpOfOne).
53. Transform `flipped(along:)`: self * diag(-1 on each axis in the set).
54. `isUniform(overDimensions:)` compares `scaleComponent` entries exactly and is false for a sheared linear part.
55. `ProjectiveTransform3D.description`: `(matrix: simd_double4x4(...))`.
56. `isRectilinear`: every linear column has exactly one nonzero entry, in distinct rows.
57. `SIMD4(_:)` from Point/Vector/Size/SphericalCoordinates/RotationAxis: lane 3 is 0.
58. Coordinate spaces whose chains reach different roots, or whose root transform is singular, throw an internal
    error (`__SPSpaceError.unrelatedSpaces`); the root's own transform is not applied.
