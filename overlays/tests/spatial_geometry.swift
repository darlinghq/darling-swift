// Spatial's value types through the libswiftSpatial overlay: known-answer checks of rotations, poses, transforms,
// rects and angles. Marker: SWIFTOVL-SPATIAL-CR-9F4D.
// SPI import: this test builds against the overlay's own .swiftmodule, which carries the SPI requirement
// CoordinateSpace3D.coordinateSpaceID; clients of the SDK interface never see it.
@_spi(SpatialInternal) import Spatial
import simd
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func near(_ a: Double, _ b: Double, _ tol: Double = 1e-12) -> Bool { abs(a - b) <= tol }
func near(_ a: Vector3D, _ b: Vector3D, _ tol: Double = 1e-12) -> Bool { near(a.x, b.x, tol) && near(a.y, b.y, tol) && near(a.z, b.z, tol) }

// angles
check(near(Angle2D(degrees: 180).radians, Double.pi), "Angle2D(degrees: 180) is pi radians")
check(near(Angle2D(radians: Double.pi / 2).degrees, 90), "Angle2D degrees getter")
check(near(Angle2D(radians: 3 * Double.pi).normalized.radians, Double.pi), "3 pi normalises to pi")
check(Angle2D(degrees: 10) < Angle2D(degrees: 20), "angles compare")

// rotations
let quarterZ = Rotation3D(axis: RotationAxis3D(x: 0, y: 0, z: 1), angle: Angle2D(degrees: 90))
check(near(Vector3D(x: 1, y: 0, z: 0).rotated(by: quarterZ), Vector3D(x: 0, y: 1, z: 0)), "90 degrees about z takes (1,0,0) to (0,1,0)")
check(near(quarterZ.angle.degrees, 90), "rotation angle round-trips")
check(near(quarterZ.rotated(by: quarterZ).angle.degrees, 180), "two quarter turns are a half turn")
let slerped = Rotation3D.slerp(from: Rotation3D(), to: quarterZ, t: 0.5)
check(near(slerped.angle.degrees, 45), "slerp halfway is 45 degrees")

// vectors
let v = Vector3D(x: 3, y: 4, z: 0)
check(near(v.length, 5), "length of (3,4,0)")
check(near(v.normalized.length, 1), "normalised length")
check(near(Vector3D(x: 1, y: 0, z: 0).cross(Vector3D(x: 0, y: 1, z: 0)), Vector3D(x: 0, y: 0, z: 1)), "x cross y is z")
check(near(v.dot(Vector3D(x: 1, y: 1, z: 1)), 7), "dot product")

// poses
let pose = Pose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: quarterZ)
let moved = Point3D(x: 1, y: 0, z: 0).applying(pose)
check(near(moved.x, 1) && near(moved.y, 3) && near(moved.z, 3), "pose maps (1,0,0) to (1,3,3)")
let back = moved.unapplying(pose)
check(near(back.x, 1) && near(back.y, 0) && near(back.z, 0), "unapplying the pose restores the point")
check(pose.concatenating(pose.inverse).isApproximatelyEqual(to: .identity, tolerance: 1e-12), "pose times its inverse is the identity")
check(Pose3D.identity.isIdentity, "identity pose is the identity")

// transforms
let scale = AffineTransform3D(scale: Size3D(width: 2, height: 3, depth: 4), rotation: .zero, translation: Vector3D(x: 1, y: 1, z: 1))
let scaled = scale * Point3D(x: 1, y: 1, z: 1)
check(near(scaled.x, 3) && near(scaled.y, 4) && near(scaled.z, 5), "affine scale then translate")
if let inv = scale.inverse {
    let r = inv * scaled
    check(near(r.x, 1) && near(r.y, 1) && near(r.z, 1), "affine inverse restores the point")
} else { check(false, "affine transform inverts") }
check(AffineTransform3D(scale: Size3D(width: 0, height: 1, depth: 1), rotation: .zero, translation: Vector3D.zero).inverse == nil, "a degenerate affine transform has no inverse")

// rects
let a = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
let b = Rect3D(origin: Point3D(x: 1, y: 1, z: 1), size: Size3D(width: 2, height: 2, depth: 2))
if let both = a.intersection(b) {
    check(near(both.origin.x, 1) && near(both.size.width, 1), "rect intersection")
} else { check(false, "overlapping rects intersect") }
check(a.intersection(Rect3D(origin: Point3D(x: 5, y: 5, z: 5), size: Size3D(width: 1, height: 1, depth: 1))) == nil, "disjoint rects do not intersect")

// Float flavour, Hashable and Codable
let f = Vector3DFloat(x: 1, y: 2, z: 3)
// Float length*length is 14.000001 (sqrt rounds in Float), so compare with a tolerance.
check(abs(f.length * f.length - 14) < 1e-4, "Float vector length squared")
check(Set([Point3D(x: 1, y: 2, z: 3), Point3D(x: 1, y: 2, z: 3)]).count == 1, "points hash by value")
do {
    let data = try JSONEncoder().encode(pose)
    let decoded = try JSONDecoder().decode(Pose3D.self, from: data)
    check(decoded == pose, "Pose3D round-trips through JSON")
} catch { check(false, "Codable round trip: \(error)") }

// Values measured on a Mac (probe X123)
check(Vector3D.forward == Vector3D(x: 0, y: 0, z: 1), "forward is +z")
let qx = Rotation3D(angle: Angle2D(degrees: 90), axis: RotationAxis3D(x: 1, y: 0, z: 0))
let qxz = quarterZ.rotated(by: qx).quaternion.vector
check(near(qxz.x, 0.5, 1e-9) && near(qxz.y, -0.5, 1e-9) && near(qxz.z, 0.5, 1e-9) && near(qxz.w, 0.5, 1e-9), "a.rotated(by: b) is b * a")
let prod = (quarterZ * qx).quaternion.vector
check(near(prod.y, 0.5, 1e-9), "a * b is a * b")
let sph = SphericalCoordinates3D(Vector3D(x: 1, y: 1, z: 1))
check(near(sph.inclination.radians, 0.6154797086703875, 1e-9) && near(sph.azimuth.radians, Double.pi / 4, 1e-9), "spherical convention")
check(near(Angle2D(radians: -Double.pi).normalized.radians, Double.pi), "-pi normalises to pi")
let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
check(String(data: try! enc.encode(Rotation3D()), encoding: .utf8) == "{\"vector\":[0,0,0,1]}", "Rotation3D encodes as {vector: [x,y,z,w]}")
check("\(Point3D(x: 1, y: 2, z: 3))" == "(x: 1.0, y: 2.0, z: 3.0)", "Point3D description")
check(EulerAngles.Order.xyz.rawValue == 1 && EulerAngles.Order.zxy.rawValue == 2 && Axis3D.z.rawValue == 4, "raw values")
let sing = AffineTransform3D(scale: Size3D(width: 0, height: 1, depth: 1), rotation: .zero, translation: Vector3D.zero)
check(sing.inverse == nil, "singular inverse is nil")

// Values measured on a Mac (probe X124)
let tr = AffineTransform3D(scale: Size3D(width: 1, height: 1, depth: 1), rotation: .zero, translation: Vector3D(x: 1, y: 2, z: 3))
let sc2 = AffineTransform3D(scale: Size3D(width: 2, height: 2, depth: 2), rotation: .zero, translation: Vector3D.zero)
// Probe X124 applied (t * s) to the point (1,1,1), giving (3,4,5); a Vector3D takes only the linear part.
let tp = Point3D(x: 1, y: 1, z: 1).applying(tr * sc2)
check(near(tp.x, 3) && near(tp.y, 4) && near(tp.z, 5), "t * s applies s first")
check((tr * sc2).matrix.columns.3 == simd_double3(1, 2, 3) && (sc2 * tr).matrix.columns.3 == simd_double3(2, 4, 6), "affine * is matrix order")
let sh = Vector3D(x: 1, y: 2, z: 3).sheared(.xAxis(yShearFactor: 0.5, zShearFactor: 0.25))
check(near(sh, Vector3D(x: 1, y: 2.5, z: 3.25)), "shear along x drives y and z")
check(near(Vector3D(x: 1, y: 2, z: 3).sheared(.zAxis(xShearFactor: 0.5, yShearFactor: 0.25)), Vector3D(x: 2.5, y: 2.75, z: 3)), "shear along z drives x and y")
check(AffineTransform3D().sheared(.xAxis(yShearFactor: 0.5, zShearFactor: 0.25)).matrix.columns.0 == simd_double3(1, 0.5, 0.25), "affine shear column")
let basis = tr.changeBasis(from: AffineTransform3D(), to: sc2)
check(basis != nil && basis!.matrix.columns.3 == simd_double3(0.5, 1, 1.5), "changeBasis(to: scale 2)")
check(tr.changeBasis(from: AffineTransform3D(), to: AffineTransform3D(scale: Size3D(width: 0, height: 1, depth: 1), rotation: .zero, translation: Vector3D.zero)) == nil, "singular changeBasis is nil")
let ra = Rect3D(origin: Point3D(x: 0, y: 0, z: 0), size: Size3D(width: 2, height: 2, depth: 2))
let touching = ra.intersection(Rect3D(origin: Point3D(x: 2, y: 0, z: 0), size: Size3D(width: 1, height: 1, depth: 1)))
check(touching != nil && touching!.size.width == 0, "face-touching intersection is empty but not nil")
var rb = ra; rb.formIntersection(Rect3D(origin: Point3D(x: 10, y: 10, z: 10), size: Size3D(width: 1, height: 1, depth: 1)))
check(rb == ra, "formIntersection with a disjoint rect leaves self")
let sphBack = Vector3D(SphericalCoordinates3D(Vector3D(x: 1, y: 0, z: -1)))
check(near(sphBack, Vector3D(x: -1, y: 0, z: 1)), "spherical z<0 round trip gives (-x, y, -z)")

check(String(data: try! enc.encode(Angle2D(radians: 1.5)), encoding: .utf8) == "1.5", "Angle2D encodes as a bare number")
check("\(EulerAngles.Order.xyz)".hasPrefix("Pitch Yaw Roll\n1. Pitch (the x component) is the rotation about the node's x-axis.") && "\(EulerAngles.Order.zxy)".hasPrefix("Roll Pitch Yaw\n1. Roll (the z component)"), "EulerAngles.Order description is the multi-line text (X127)")

// look-at (X127): +z basis is mapped onto the forward direction
func qv(_ r: Rotation3D) -> [Double] { let v = r.quaternion.vector; return [v.x, v.y, v.z, v.w] }
func qnear(_ r: Rotation3D, _ e: [Double]) -> Bool { zip(qv(r), e).allSatisfy { abs($0 - $1) < 1e-9 } }
let s2 = 0.7071067811865476
check(qnear(Rotation3D(forward: Vector3D(x: 1, y: 0, z: 0)), [0, s2, 0, s2]), "look forward +x is 90 degrees about +y")
check(qnear(Rotation3D(forward: Vector3D(x: 0, y: 0, z: -1)), [0, 1, 0, 0]), "look forward -z is 180 degrees about +y")
check(qnear(Rotation3D(forward: Vector3D(x: 0, y: 0, z: 1)), [0, 0, 0, 1]), "look forward +z is the identity")
check(near(Vector3D.right.rotated(by: Rotation3D(forward: Vector3D(x: 1, y: 0, z: 0))), Vector3D(x: 0, y: 0, z: -1)), "look forward +x sends right to -z")
check(Rotation3D(forward: Vector3D(x: 0, y: 1, z: 0)).quaternion.vector.x.isNaN, "forward parallel to up is NaN")
check(Angle2DFloat(radians: 0.5) + Angle2DFloat(radians: 0.25) == Angle2DFloat(radians: 0.75), "Float angles add")

// More probe known answers (X123, X124, X127)
check(Angle2D(radians: 2 * Double.pi).normalized.radians == 0 && near(Angle2D(radians: -Double.pi / 2).normalized.radians, -Double.pi / 2), "normalized 2 pi and -pi/2")
let sphNeg = SphericalCoordinates3D(Vector3D(x: 0, y: 0, z: -2))
check(sphNeg.radius == 2 && sphNeg.inclination.radians == 0 && sphNeg.azimuth.radians == 0 && sphNeg.azimuth.radians.sign == .minus, "spherical (0,0,-2) has azimuth -0.0")
let sphUp = SphericalCoordinates3D(Vector3D(x: 0, y: 1, z: 0))
check(near(sphUp.inclination.radians, Double.pi / 2) && sphUp.azimuth.radians == 0, "spherical +y")
check(near(Vector3D(SphericalCoordinates3D(radius: 2, inclination: Angle2D(radians: 0.5), azimuth: Angle2D(radians: 2.0))), Vector3D(x: 1.595967130708011, y: 0.958851077208406, z: -0.7304064138792309)), "spherical to cartesian")
let ray = Ray3D(origin: Point3D(x: 1, y: 2, z: 3), direction: Vector3D(x: 1, y: 2, z: 3))
check(near(ray.direction, Vector3D(x: 0.2672612419124244, y: 0.5345224838248488, z: 0.8017837257372732)), "ray direction is normalized")
check(Point3D(simd_packed_double4(2, 4, 6, 2)) == Point3D(x: 2, y: 4, z: 6), "packed init ignores w")
check(Size3D(width: 2, height: 2, depth: 2).intersection(Size3D(width: 1, height: 3, depth: 1)) == Size3D(width: 1, height: 2, depth: 1), "size intersection is the minimum")
let eul = Rotation3D(eulerAngles: EulerAngles(x: Angle2D(radians: 0.1), y: Angle2D(radians: 0.2), z: Angle2D(radians: 0.3), order: .xyz))
check(qnear(eul, [0.03427079855048208, 0.10602051106179564, 0.1435721750273919, 0.9833474432563557]), "euler xyz")
let eulZ = Rotation3D(eulerAngles: EulerAngles(x: Angle2D(radians: 0.1), y: Angle2D(radians: 0.2), z: Angle2D(radians: 0.3), order: .zxy))
check(qnear(eulZ, [0.06407134770607115, 0.09115754934299071, 0.1435721750273919, 0.9833474432563556]), "euler zxy")
check(qnear(Rotation3D(forward: Vector3D(x: 1, y: 0, z: 0), up: Vector3D(x: 0, y: 0, z: 1)), [0.5, 0.5, 0.5, 0.5]), "look forward +x with up +z")
check(qnear(Rotation3D(position: Point3D(x: 0, y: 0, z: 5), target: Point3D(x: 0, y: 0, z: 0)), [0, 1, 0, 0]), "look from (0,0,5) at the origin")
let singular = AffineTransform3D(scale: Size3D(width: 0, height: 1, depth: 1), rotation: .zero, translation: Vector3D.zero)
let up1 = Point3D(x: 1, y: 2, z: 3).unapplying(singular)
check(up1.x == .infinity && up1.y == .infinity && up1.z == .infinity, "point unapplying a singular transform is infinity")
let uv1 = Vector3D(x: 1, y: 2, z: 3).unapplying(singular)
check(uv1.x.isNaN && uv1.y.isNaN && uv1.z.isNaN, "vector unapplying a singular transform is NaN")
let rz = AffineTransform3D(rotation: Rotation3D(angle: Angle2D(degrees: 90), axis: RotationAxis3D(x: 0, y: 0, z: 1)))
let rzt = rz.translated(by: Vector3D(x: 1, y: 2, z: 3)).translation
check(near(rzt, Vector3D(x: -2, y: 1, z: 3), 1e-9), "translated(by:) is self * translation")
let cb = sc2.changeBasis(from: AffineTransform3D(translation: Vector3D(x: 1, y: 0, z: 0)), to: AffineTransform3D(translation: Vector3D(x: 0, y: 1, z: 0)))
check(cb != nil && near(cb!.translation, Vector3D(x: -1, y: 1, z: 0)) && cb!.matrix.columns.0.x == 2, "changeBasis(from:to:) between translations")
let poseA = Pose3D(position: Point3D(x: 1, y: 0, z: 0), rotation: quarterZ)
let poseB = Pose3D(position: Point3D(x: 0, y: 1, z: 0), rotation: qx)
let poseAB = poseA * poseB
check(near(poseAB.position.x, 0, 1e-9) && near(poseAB.position.y, 0, 1e-9) && qnear(poseAB.rotation, [0.5, 0.5, 0.5, 0.5]), "pose product applies b first")
let poseR = Pose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: quarterZ).rotated(by: qx)
check(poseR.position == Point3D(x: 1, y: 2, z: 3) && qnear(poseR.rotation, [0.5, -0.5, 0.5, 0.5]), "pose rotated keeps the position")
check(String(data: try! enc.encode(Size3D(width: 1, height: 2, depth: 3)), encoding: .utf8) == "{\"depth\":3,\"height\":2,\"width\":1}", "Size3D JSON")
check("\(Size3D(width: 1, height: 2, depth: 3))" == "(width: 1.0, height: 2.0, depth: 3.0)", "Size3D description")
check("\(Angle2D(radians: 1.5))" == "(radians: 1.5)", "Angle2D description")
let trJSON = String(data: try! enc.encode(tr), encoding: .utf8)
check(trJSON == "{\"column0\":[1,0,0],\"column1\":[0,1,0],\"column2\":[0,0,1],\"column3\":[1,2,3]}", "AffineTransform3D JSON")
check("\(tr)" == "(matrix: simd_double4x3([[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [1.0, 2.0, 3.0]]))", "AffineTransform3D description")
check(Mirror(reflecting: Point3D(x: 1, y: 2, z: 3)).children.map { $0.label ?? "" } == ["x", "y", "z"], "Point3D mirror labels")
check("\(EulerAngles.Order.zxy)" == "Roll Pitch Yaw\n1. Roll (the z component) is the rotation about the node's z-axis.\n2. Pitch (the x component) is the rotation about the node's x-axis.\n3. Yaw (the y component) is the rotation about the node's y-axis.", "zxy description text")

// review round 2: header-documented semantics, X131, and hand-derived known answers
func pnear(_ a: Point3D, _ b: Point3D, _ tol: Double = 1e-9) -> Bool { near(a.x, b.x, tol) && near(a.y, b.y, tol) && near(a.z, b.z, tol) }
let negZ = Rotation3D(quaternion: simd_quatd(vector: -quarterZ.quaternion.vector))
check(negZ == quarterZ, "q and -q are the same rotation (SPRotation3D.h:106)")
check(negZ.hashValue == quarterZ.hashValue, "q and -q hash equally")
check(Set([quarterZ, negZ]).count == 1, "a Set keeps one of q and -q")
let poseQ = Pose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: quarterZ), poseNegQ = Pose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: negZ)
check(poseQ == poseNegQ && Set([poseQ, poseNegQ]).count == 1, "Pose3D inherits rotation equality and hashing")
check(ScaledPose3D(position: .zero, rotation: quarterZ, scale: 2) == ScaledPose3D(position: .zero, rotation: negZ, scale: 2), "ScaledPose3D inherits rotation equality")
let unitRect = Rect3D(origin: .zero, size: Size3D(width: 1, height: 1, depth: 1))
let flippedRect = Rect3D(origin: Point3D(x: 2, y: 2, z: 2), size: Size3D(width: -2, height: -2, depth: -2))
let insetR = flippedRect.inset(by: Size3D(width: 0.5, height: 0.5, depth: 0.5))
check(insetR.origin == Point3D(x: 0.5, y: 0.5, z: 0.5) && insetR.size == Size3D(width: 1, height: 1, depth: 1), "inset standardises first (SPRect3D.h:795)")
let unionR = unitRect.union(Rect3D(origin: Point3D(x: 2, y: 0, z: 0), size: Size3D(width: 1, height: 1, depth: 1)))
check(unionR.origin == .zero && unionR.size == Size3D(width: 3, height: 1, depth: 1), "union spans both rects")
check(unitRect.contains(point: Point3D(x: 0.5, y: 0.5, z: 0.5)) && !unitRect.contains(point: Point3D(x: 1.5, y: 0.5, z: 0.5)), "contains(point:)")
let rot45 = AffineTransform3D(rotation: Rotation3D(angle: Angle2D(degrees: 45), axis: RotationAxis3D(x: 0, y: 0, z: 1)))
let aabb = unitRect.applying(rot45), h = 0.5.squareRoot()
check(pnear(aabb.origin, Point3D(x: -h, y: 0, z: 0)) && near(aabb.size.width, 2 * h, 1e-9) && near(aabb.size.height, 2 * h, 1e-9) && near(aabb.size.depth, 1, 1e-9), "AABB of a unit cube turned 45 degrees about z")
var persp = matrix_identity_double4x4; persp.columns.2.w = 1; persp.columns.3.w = 0
check(pnear(Point3D(x: 2, y: 4, z: 2).applying(ProjectiveTransform3D(persp)), Point3D(x: 1, y: 2, z: 1)), "projective point divides by w")
let sp = ScaledPose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: quarterZ, scale: 2)
check(pnear(Point3D(x: 1, y: 0, z: 0).applying(sp), Point3D(x: 1, y: 4, z: 3)), "ScaledPose3D scales, rotates, then translates")
check(pnear(Point3D(x: 1, y: 4, z: 3).applying(sp.inverse), Point3D(x: 1, y: 0, z: 0)), "ScaledPose3D inverse undoes it")
let decomposed = Pose3D(transform: AffineTransform3D(rotation: quarterZ, translation: Vector3D(x: 1, y: 2, z: 3)))
check(decomposed != nil && pnear(decomposed!.position, Point3D(x: 1, y: 2, z: 3)) && decomposed!.rotation.isApproximatelyEqual(to: quarterZ, tolerance: 1e-9), "Pose3D from a rotation-translation matrix")
let scaledOnly = Pose3D(transform: AffineTransform3D(scale: Size3D(width: 2, height: 1, depth: 1)))
check(scaledOnly != nil && scaledOnly!.rotation.isApproximatelyEqual(to: Rotation3D(), tolerance: 1e-12), "Pose3D ignores scale (SPPose3D.h:288)")
let longHalf = Rotation3D.slerp(from: Rotation3D(), to: quarterZ, t: 0.5, along: .longest)
check(near(Vector3D(x: 1, y: 0, z: 0).rotated(by: longHalf), Vector3D(x: -h, y: -h, z: 0), 1e-9), "slerp along the longest path halfway is -135 degrees about z")
func rz(_ d: Double) -> Rotation3D { Rotation3D(angle: Angle2D(degrees: d), axis: RotationAxis3D(x: 0, y: 0, z: 1)) }
let spl = Rotation3D.spline(leftEndpoint: rz(0), from: rz(90), to: rz(180), rightEndpoint: rz(270), t: 0.5)
check(spl.isApproximatelyEqual(to: rz(135), tolerance: 1e-9), "spline of evenly spaced turns about one axis is uniform")
// Squad over different axes, so the inner tangent terms matter: q0 = identity, q1 = 90 degrees about x, q2 = 90
// degrees about y, q3 = 120 degrees about (1,1,1). Reference from the squad definition evaluated independently;
// plain slerp(q1, q2, 0.5) would give z = 0.
func aa(_ d: Double, _ x: Double, _ y: Double, _ z: Double) -> Rotation3D { Rotation3D(angle: Angle2D(degrees: d), axis: RotationAxis3D(x: x, y: y, z: z)) }
let spl3 = Rotation3D.spline(leftEndpoint: Rotation3D(), from: aa(90, 1, 0, 0), to: aa(90, 0, 1, 0), rightEndpoint: aa(120, 1, 1, 1), t: 0.5)
check(qnear(spl3, [0.42568979226950043, 0.4256897922695004, -0.05477686243946706, 0.7966027220995338]), "spline across three axes uses the squad tangents")
let (swing, twist) = quarterZ.rotated(by: qx).swingTwist(twistAxis: RotationAxis3D(x: 0, y: 0, z: 1))
check(swing.isApproximatelyEqual(to: qx, tolerance: 1e-9) && twist.isApproximatelyEqual(to: quarterZ, tolerance: 1e-9), "swingTwist of qx * qz about z")
var shift = matrix_identity_double4x4; shift.columns.3 = SIMD4(1, 0, 0, 1)
struct ShiftedSpace: CoordinateSpace3D {
    var ancestorSpace: WorldReferenceCoordinateSpace? { .worldReference }
    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D { ProjectiveTransform3D(shift) }
}
struct OtherRoot: CoordinateSpace3D {
    var ancestorSpace: Never? { nil }
    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D { ProjectiveTransform3D() }
}
let inWorld = try? WorldReferenceCoordinateSpace.worldReference.convert(value: Point3D.zero, from: ShiftedSpace())
check(inWorld != nil && pnear(inWorld!, Point3D(x: 1, y: 0, z: 0)), "convert from a child space applies its ancestor transform")
check((try? ShiftedSpace().transform(from: OtherRoot())) == nil, "spaces with different roots throw")
let inf = Rect3D.infinity
check([inf.origin.x, inf.origin.y, inf.origin.z, inf.size.width, inf.size.height, inf.size.depth].allSatisfy { $0 == .infinity }, "X131: Rect3D.infinity is +inf origin and size")
check([inf.min.x, inf.max.y, inf.center.z, inf.min.z, inf.max.x, inf.center.x].allSatisfy { $0 == .infinity }, "X131: infinity min, max, center are +inf")
check(!inf.contains(point: .zero) && !inf.contains(point: Point3D(x: 1e300, y: -1e300, z: 0)), "X131: infinity contains no point")
let iu = inf.union(unitRect), ui = unitRect.union(inf)
check(iu.origin == .zero && ui.origin == .zero && iu.size == Size3D.infinity && ui.size == Size3D.infinity, "X131: union with infinity")
check(inf.intersection(unitRect) == nil && unitRect.intersection(inf) == nil, "X131: intersection with infinity is nil")

let corners = Rect3D(origin: .zero, size: Size3D(width: 1, height: 2, depth: 3)).cornerPoints
check(corners.count == 8 && corners[1] == Point3D(x: 0, y: 2, z: 0) && corners[2] == Point3D(x: 1, y: 2, z: 0) && corners[7] == Point3D(x: 1, y: 0, z: 3), "corner order (SPRect3D.h:680)")
check(Ray3D(origin: .zero, direction: Vector3D.zero).direction == Vector3D.zero, "a zero ray direction stays zero (SPRay3D.h:28)")
check(Rotation3D().axis.vector == simd_double3(0, 0, 0), "the identity's axis is zero (SPRotation3D.h:413)")
check(!quarterZ.isApproximatelyEqual(to: negZ), "isApproximatelyEqual does not fold the sign (SPRotation3D.h:650)")
let flipX = AffineTransform3D(translation: Vector3D(x: 1, y: 2, z: 3)).flipped(along: .x)
check(flipX.translation == Vector3D(x: -1, y: 2, z: 3) && flipX.matrix.columns.0.x == 1, "flipped is F * M * F (SPAffineTransform3D.h:1098)")
check(ProjectiveTransform3D(scale: Size3D(width: -1, height: 2, depth: 3)).scaleComponent == Size3D(width: -1, height: -2, depth: -3), "a negative determinant negates every scale component")
check(AffineTransform3D(rotation: quarterZ).isRectilinear && !rot45.isRectilinear, "rectilinear means a multiple of 90 degrees")
let diag111 = RotationAxis3D(x: 1, y: 1, z: 1)
check(AffineTransform3D(rotation: Rotation3D(angle: Angle2D(degrees: 90), axis: diag111)).isRectilinear, "90 degrees about (1,1,1) is rectilinear")
check(!AffineTransform3D(rotation: Rotation3D(angle: Angle2D(degrees: 120), axis: diag111)).isRectilinear, "120 degrees about (1,1,1) is not rectilinear")
check(AffineTransform3D(rotation: Rotation3D(angle: Angle2D(degrees: 90), axis: RotationAxis3D(x: 1, y: 0, z: 0))).isRectilinear, "90 degrees about x is rectilinear")
// Sheared: columns (0,2,0), (-3,5,0), (0,0,1). Gram-Schmidt gives (0,1,0), (-1,0,0), (0,0,1): 90 degrees about z.
let sheared = AffineTransform3D(matrix: simd_double4x3(columns: (simd_double3(0, 2, 0), simd_double3(-3, 5, 0), simd_double3(0, 0, 1), simd_double3(0, 0, 0))))
check(sheared.rotation != nil && qnear(sheared.rotation!, [0, 0, 0.5.squareRoot(), 0.5.squareRoot()]), "rotation of a sheared matrix by Gram-Schmidt")
let unRot = unitRect.unapplying(rot45)
check(unRot.origin.x == .infinity && unRot.size == Size3D.zero, "unapplying a non-rectilinear transform from a rect is the null rect")
check(ScaledPose3D(position: .zero, rotation: Rotation3D(), scale: 0).inverse.scale == .infinity, "inverse of a zero-scale pose is invalid (SPScaledPose3D.h:508)")
check(Size3D(width: -2, height: 2, depth: 2).intersection(Size3D(width: 1, height: 1, depth: 1)) == Size3D(width: 0, height: 1, depth: 1), "size intersection works on standardised boxes (SPSize3D.h:397)")

// Mac probe X132 (macOS 26.1)
check("\(EulerAngles.Order(rawValue: 99))" == "Unsupported order." && "\(EulerAngles.Order(rawValue: 0))" == "Unsupported order.", "X132 P13: unknown Euler order description")
check("\(ScaledPose3D(position: Point3D(x: 1, y: 2, z: 3), rotation: Rotation3D(), scale: 2))" == "(position: (x: 1.0, y: 2.0, z: 3.0), rotation: (quaternion: simd_quatd(real: 1.0, imag: SIMD3<Double>(0.0, 0.0, 0.0))), scale: 2.0", "X132 P14: ScaledPose3D description has no closing parenthesis")
check(SIMD4<Double>(Point3D(x: 1, y: 2, z: 3)) == SIMD4(1, 2, 3, 1) && SIMD4<Double>(Vector3D(x: 1, y: 2, z: 3)) == SIMD4(1, 2, 3, 0), "X132 P16: SIMD4 of a point has w 1, of a vector w 0")
let sph2 = SphericalCoordinates3D(radius: 2, inclination: Angle2D(radians: 0.5), azimuth: Angle2D(radians: 0.25))
check(SIMD4<Double>(sph2) == SIMD4(2, 0.5, 0.25, 1), "X132 P16: SIMD4 of spherical coordinates has w 1")
check(qnear(Vector3D(x: 1, y: 0, z: 0).rotation(to: Vector3D(x: -1, y: 0, z: 0)), [0, 0, 1, 0]), "X132 P4: antiparallel rotation is 180 degrees about +z")
let edge = Vector3D(x: 1, y: 1, z: 1)
check(Vector3D.smoothstep(edge0: edge, edge1: edge, x: Vector3D(x: 0, y: 1, z: 2)) == Vector3D(x: 0, y: 0, z: 1), "X132 P5: smoothstep with equal edges")
let negScale = AffineTransform3D(scale: Size3D(width: -1, height: -2, depth: 3))
check(negScale.rotation != nil && qnear(negScale.rotation!, [0, 0, 1, 0]), "X132 P15: two negative scales read as 180 degrees about z")
check(Vector3D(x: 1, y: 2, z: 3).sheared(.xAxis(yShearFactor: 1, zShearFactor: 2)) == Vector3D(x: 1, y: 3, z: 5) && Vector3D(x: 1, y: 2, z: 3).sheared(.zAxis(xShearFactor: 1, yShearFactor: 2)) == Vector3D(x: 4, y: 8, z: 3), "X132 P17: vector shear")
func conversionError(_ body: () throws -> Void) -> String {
    do { try body(); return "no error" } catch { return "\(type(of: error)).\(error)" }
}
struct ZeroSpace: CoordinateSpace3D {
    var ancestorSpace: WorldReferenceCoordinateSpace? { .worldReference }
    func ancestorFromSpaceTransform() throws -> ProjectiveTransform3D { ProjectiveTransform3D(scale: Size3D(width: 0, height: 0, depth: 0)) }
}
check(conversionError { _ = try ShiftedSpace().transform(from: OtherRoot()) } == "SpatialCoordinateConversionError.noSharedAncestor", "X132 P18: different roots")
check(conversionError { _ = try WorldReferenceCoordinateSpace.worldReference.convert(value: Point3D.zero, from: ZeroSpace()) } == "SpatialCoordinateConversionError.nonInvertibleTransform", "X132 P18: singular space to world")
check(conversionError { _ = try WorldReferenceCoordinateSpace.worldReference.convert(value: Point3D.zero, to: ZeroSpace()) } == "SpatialCoordinateConversionError.nonInvertibleTransform", "X132 P18: world to singular space")

print("SWIFTOVL-SPATIAL-CR-9F4D", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
