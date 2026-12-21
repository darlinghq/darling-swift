// GeoToolbox: only what the interface and Apple's documentation state about PlaceDescriptor.
// Marker: SWIFTOVL-GEOTOOLBOX-9D2E.
import Darwin
import Foundation
import GeoToolbox

let marker = "SWIFTOVL-GEOTOOLBOX-9D2E"
var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

// Which GeoToolbox this process uses, for the guest verdict.
var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s10GeoToolbox15PlaceDescriptorVMa"),
    dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
}

let point = CLLocationCoordinate2D(latitude: 53.34, longitude: -6.28)
let place = PlaceDescriptor(representations: [.address("1 Example St"), .coordinate(point)], commonName: "Fountain",
    supportingRepresentations: [.serviceIdentifiers(["a": "1"])])

check(place.commonName == "Fountain" && place.representations.count == 2, "stored properties")
check(place.address == "1 Example St", "address")
check(place.coordinate?.latitude == 53.34 && place.coordinate?.longitude == -6.28, "coordinate")
check(place.serviceIdentifier(for: "a") == "1", "service identifier")
check(place.serviceIdentifier(for: "c") == nil, "unknown provider")

let unnamed = PlaceDescriptor(representations: [.coordinate(point)], commonName: nil)
check(unnamed.commonName == nil && unnamed.address == nil, "no name and no address")
check(unnamed.supportingRepresentations.isEmpty, "default supporting representations")

// Whether commonName or supportingRepresentations alone make two values unequal is not documented (XM2-11),
// so these two differ in every property.
check(place == place && place != unnamed, "descriptor equality")
check(PlaceDescriptor.PlaceRepresentation.address("a") != .coordinate(point), "case inequality")

print(failures == 0 ? "PASS: \(marker)" : "FAIL: \(marker): \(failures) checks")
exit(failures == 0 ? 0 : 1)
