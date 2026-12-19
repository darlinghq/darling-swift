// SCNGeometrySource(vertices:), (normals:), (textureCoordinates:) and SCNGeometryElement(indices:primitiveType:), under Darling.
// Expected values follow the public SceneKit documentation: sources hold tightly packed CGFloat vectors, elements hold the
// indices at their own width with the primitive count implied by the primitive type.
// Marker: SCN-GEOMETRY-OVERLAY.
import Foundation
import CoreGraphics
import SceneKit
import _DarlingSceneKitShims

var failures = 0
// Stock Darling lacks the factories: report FAIL instead of crashing in an unrecognized selector.
guard SCNGeometrySource.responds(to: NSSelectorFromString("geometrySourceWithVertices:count:")),
      SCNGeometrySource.responds(to: NSSelectorFromString("geometrySourceWithNormals:count:")),
      SCNGeometrySource.responds(to: NSSelectorFromString("geometrySourceWithTextureCoordinates:count:")) else {
    print("FAIL: SceneKit lacks the SCNGeometrySource buffer factories")
    print("SCN-GEOMETRY-OVERLAY FAIL (missing factories)")
    exit(1)
}
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let vertices = [SCNVector3(0, 0, 0), SCNVector3(1, 0, 0), SCNVector3(0, 1, 0)]
let v = SCNGeometrySource(vertices: vertices)
check(v.vectorCount == 3 && v.componentsPerVector == 3 && v.floatComponents, "vertices layout")
check(v.bytesPerComponent == 4 && v.dataStride == 12 && v.dataOffset == 0, "vertices strides")
check(v.data.count == 36, "vertices data length")
check(v.semantic == "kGeometrySourceSemanticVertex", "vertices semantic")
let vf = v.data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
check(vf.count == 9 && vf[3] == 1 && vf[7] == 1, "vertices float values")

let n = SCNGeometrySource(normals: [SCNVector3(0, 0, 1)])
check(n.vectorCount == 1 && n.semantic == "kGeometrySourceSemanticNormal" && n.dataStride == 12 && n.data.count == 12, "normals")

let t = SCNGeometrySource(textureCoordinates: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 1)])
check(t.vectorCount == 2 && t.componentsPerVector == 2 && t.semantic == "kGeometrySourceSemanticTexcoord" && t.bytesPerComponent == 4 && t.dataStride == 8 && t.data.count == 16, "texture coordinates")

let tri = SCNGeometryElement(indices: [UInt16](arrayLiteral: 0, 1, 2, 2, 1, 3), primitiveType: .triangles)
check(tri.primitiveCount == 2 && tri.bytesPerIndex == 2 && tri.data.count == 12, "triangles, UInt16")
let strip = SCNGeometryElement(indices: [UInt32](arrayLiteral: 0, 1, 2, 3), primitiveType: .triangleStrip)
check(strip.primitiveCount == 2 && strip.bytesPerIndex == 4, "triangle strip, UInt32")
let lines = SCNGeometryElement(indices: [Int32](arrayLiteral: 0, 1, 1, 2), primitiveType: .line)
check(lines.primitiveCount == 2, "lines")
let points = SCNGeometryElement(indices: [UInt8](arrayLiteral: 0, 1, 2), primitiveType: .point)
check(points.primitiveCount == 3 && points.bytesPerIndex == 1, "points")

print("SCN-GEOMETRY-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
