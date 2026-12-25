// Copyright (C) 2026 Lubos Dolezel
//
// DeviceSpecSupport builds and loads a device specification: the initialisers take the documented labels of
// the names the CoreDevice frameworks bind, and DeviceSpec.load(from:) reads a JSON file. (Stub framework: the
// JSON keys are the Swift property names; the real schema's keys are not established.)
import DeviceSpecSupport
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

typealias S = Components.Schemas
let spec = S.DeviceSpec(
    version: .v2_0_0,
    identity: S.IdentityProperties(deviceName: "d", hardwareModels: ["m"], marketingName: "n", platform: "p", productType: "t", reality: nil, ecid: "e", udid: "u"),
    setup: S.SetupProperties(osTrain: "t", osVersion: "v", osVariant: "x", roots: [], prkit: nil, setupCompleted: true),
    attributes: S.AttributeProperties(hardwareModel: "h", marketingName: "m", productType: "t", reality: nil, virtualProduct: nil),
    identifiers: S.IdentifierProperties(deviceName: "d", ecid: "e", udid: "u"),
    providers: S.ProviderProperties(),
    software: S.SoftwareProperties(darwinupRoots: nil, featureFlags: nil, nvram: S.NVRAM(), operatingSystem: S.OperatingSystem(train: "a", update: "b", variant: "c", platform: "d")))
check(spec.identity?.udid == "u" && spec.setup?.setupCompleted == true, "properties are kept")

let path = NSTemporaryDirectory() + "devicespec-\(getpid()).json"
try JSONEncoder().encode(spec).write(to: URL(fileURLWithPath: path))
let loaded = try S.DeviceSpec.load(from: URL(fileURLWithPath: path))
check(loaded == spec, "load(from:) reads back what was encoded")
try FileManager.default.removeItem(atPath: path)
var threw = false
do { _ = try S.DeviceSpec.load(from: URL(fileURLWithPath: "/nonexistent/devicespec.json")) } catch { threw = true }
check(threw, "load(from:) throws for a missing file")

if failures == 0 { print("PASS: deviceSpecSupport") }
exit(failures == 0 ? 0 : 1)
