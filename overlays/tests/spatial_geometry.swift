// Spatial's value types through the libswiftSpatial overlay: known-answer checks of rotations, poses, transforms,
// rects and angles. Marker: SWIFTOVL-SPATIAL-CR-7E2B.
import Spatial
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
check(f.length * f.length == 14, "Float vector length squared")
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
check(near(Vector3D(x: 1, y: 1, z: 1).applying(tr * sc2), Vector3D(x: 3, y: 4, z: 5)), "t * s applies s first")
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

print("SWIFTOVL-SPATIAL-CR-7E2B", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
