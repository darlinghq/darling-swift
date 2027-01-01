// The SceneKit overlay's SCNBoundingVolume.boundingBox (get and set), boundingSphere and SCNSceneSource.entryWithIdentifier,
// through fake Objective-C receivers that implement the refined methods and record their arguments, so the test checks
// what the overlay passes and returns and not what Darling's SceneKit computes (tests/src/scenekit_bounding_volume.m in
// darlinghq/darling covers that).
// Marker: SCN-BOUNDING-OVERLAY.
import Foundation
import CoreGraphics
import SceneKit

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
func same(_ v: SCNVector3, _ x: Double, _ y: Double, _ z: Double) -> Bool {
    return Double(v.x) == x && Double(v.y) == y && Double(v.z) == z
}

final class FakeVolume: NSObject, SCNBoundingVolume {
    var boxMin = SCNVector3(x: 1, y: 2, z: 3)
    var boxMax = SCNVector3(x: 4, y: 5, z: 6)
    var hasBox = true
    var sphereCentre = SCNVector3(x: 7, y: 8, z: 9)
    var sphereRadius: CGFloat = 2.5
    var hasSphere = true
    var setMin: SCNVector3?
    var setMax: SCNVector3?

    @objc(getBoundingBoxMin:max:)
    func __getBoundingBoxMin(_ min: UnsafeMutablePointer<SCNVector3>?, max: UnsafeMutablePointer<SCNVector3>?) -> Bool {
        guard hasBox else { return false }
        min?.pointee = boxMin
        max?.pointee = boxMax
        return true
    }

    @objc(getBoundingSphereCenter:radius:)
    func __getBoundingSphereCenter(_ center: UnsafeMutablePointer<SCNVector3>?, radius: UnsafeMutablePointer<CGFloat>?) -> Bool {
        guard hasSphere else { return false }
        center?.pointee = sphereCentre
        radius?.pointee = sphereRadius
        return true
    }

    @objc(setBoundingBoxMin:max:)
    func __setBoundingBoxMin(_ min: UnsafeMutablePointer<SCNVector3>?, max: UnsafeMutablePointer<SCNVector3>?) {
        setMin = min?.pointee
        setMax = max?.pointee
    }
}

let volume = FakeVolume()
let box = volume.boundingBox
check(same(box.min, 1, 2, 3), "boundingBox.min is the receiver's minimum")
check(same(box.max, 4, 5, 6), "boundingBox.max is the receiver's maximum")

volume.boundingBox = (min: SCNVector3(x: -1, y: -2, z: -3), max: SCNVector3(x: 10, y: 20, z: 30))
check(volume.setMin.map { same($0, -1, -2, -3) } ?? false, "setting boundingBox passes min as the first argument")
check(volume.setMax.map { same($0, 10, 20, 30) } ?? false, "setting boundingBox passes max as the second argument")

volume.hasBox = false
let none = volume.boundingBox
check(same(none.min, 0, 0, 0) && same(none.max, 0, 0, 0), "boundingBox without a box reads as two zero vectors")

let sphere = volume.boundingSphere
check(same(sphere.center, 7, 8, 9), "boundingSphere.center is the receiver's centre")
check(sphere.radius == 2.5, "boundingSphere.radius is the receiver's radius")
volume.sphereRadius = 0.1
check(volume.boundingSphere.radius == Float(0.1 as CGFloat), "boundingSphere.radius is narrowed to Float")
volume.hasSphere = false
let noSphere = volume.boundingSphere
check(same(noSphere.center, 0, 0, 0) && noSphere.radius == 0, "boundingSphere without a sphere reads as zero")

final class Entry: NSObject {}
final class OtherEntry: NSObject {}

final class FakeSource: SCNSceneSource {
    var identifier: String?
    var entryClass: AnyClass?
    var result: AnyObject?

    @objc(entryWithIdentifier:withClass:)
    override func __entry(withIdentifier uid: String, with entryClass: AnyClass) -> Any? {
        identifier = uid
        self.entryClass = entryClass
        return result
    }
}

let source = FakeSource()
let entry = Entry()
source.result = entry
let found = source.entryWithIdentifier("node-1", withClass: Entry.self)
check(found === entry, "entryWithIdentifier returns the receiver's entry typed as the class")
check(source.identifier == "node-1", "entryWithIdentifier passes the identifier")
check(source.entryClass == Entry.self, "entryWithIdentifier passes the class")
source.result = nil
check(source.entryWithIdentifier("missing", withClass: Entry.self) == nil, "entryWithIdentifier returns nil for no entry")

print(failures == 0 ? "SCN-BOUNDING-OVERLAY PASS" : "SCN-BOUNDING-OVERLAY FAIL")
exit(failures == 0 ? 0 : 1)
