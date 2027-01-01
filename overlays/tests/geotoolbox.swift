// GeoToolbox: PlaceDescriptor, with the values of guest probes G-XM10 to G-XM15 of Apple's library.
// Needs a CoreLocation whose CLLocation has its accessors and NSSecureCoding. Marker: SWIFTOVL-GEOTOOLBOX-9D2E.
import Darwin
import Foundation
import GeoToolbox

typealias D = PlaceDescriptor
typealias R = PlaceDescriptor.PlaceRepresentation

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

let c = CLLocationCoordinate2D(latitude: 1.5, longitude: -2.25)
func location(_ altitude: Double = 3, _ accuracy: Double = 4, _ time: Double = 8) -> CLLocation {
    CLLocation(coordinate: c, altitude: altitude, horizontalAccuracy: accuracy, verticalAccuracy: 5,
        timestamp: Date(timeIntervalSinceReferenceDate: time))
}

// Equality (G-XM11, G-XM15 c2). How CLLocation compares values is CoreLocation's matter and is not asserted.
let a = location()
check(R.deviceLocation(a) == .deviceLocation(a), "same location object")
var calls = 0
final class AlwaysEqual: CLLocation, @unchecked Sendable {
    override func isEqual(_ object: Any?) -> Bool {
        calls += 1
        return true
    }
}
func subclass() -> AlwaysEqual {
    AlwaysEqual(coordinate: c, altitude: 100, horizontalAccuracy: 4, verticalAccuracy: 5,
        timestamp: Date(timeIntervalSinceReferenceDate: 8))
}
func compare(_ x: CLLocation, _ y: CLLocation, _ equal: Bool, _ asked: Int, _ label: String) {
    calls = 0
    let result = R.deviceLocation(x) == .deviceLocation(y)
    check(result == equal && calls == asked, label)
}
let s = subclass(), s2 = subclass()
compare(s, s2, true, 1, "c2 sub,sub asks isEqual:")
compare(s2, s, true, 1, "c2 sub,sub reversed")
compare(s, a, true, 1, "c2 left operand decides: sub,plain")
compare(a, s, false, 0, "c2 left operand decides: plain,sub")
compare(s, s, true, 1, "c2 same object still asks")
check(R.deviceLocation(a) != .deviceLocation(location(9)), "altitude differs")
check(R.coordinate(.init(latitude: 0, longitude: 0)) == .coordinate(.init(latitude: -0.0, longitude: 0)), "zero sign")
func near(_ latitude: Double, _ longitude: Double) -> Bool {
    R.coordinate(.init(latitude: 0, longitude: 0)) == .coordinate(.init(latitude: latitude, longitude: longitude))
}
check(near(9e-7, -9e-7), "less than a millionth apart")
check(!near(1e-6, 0) && !near(0, -1e-6), "a millionth apart")
let infinite = CLLocationCoordinate2D(latitude: .infinity, longitude: 0)
check(R.coordinate(infinite) != .coordinate(infinite), "infinity")
let nan = CLLocationCoordinate2D(latitude: .nan, longitude: 0)
check(R.coordinate(nan) != .coordinate(nan), "nan")
check(R.coordinate(.init(latitude: 0, longitude: 180)) != .coordinate(.init(latitude: 0, longitude: -180)), "180/-180")
check(R.address("a") != .coordinate(c), "case differs")
let x = D(representations: [.address("a"), .coordinate(c)], commonName: "n")
check(x == D(representations: [.address("a"), .coordinate(c)], commonName: "n"), "same descriptor")
check(x != D(representations: [.coordinate(c), .address("a")], commonName: "n"), "order matters")
check(x != D(representations: [.address("a"), .coordinate(c)], commonName: "m"), "name differs")
check(x != D(representations: [.address("a"), .coordinate(c)], commonName: "n",
    supportingRepresentations: [.serviceIdentifiers(["p": "i"])]), "supporting representations differ")
func service(_ identifiers: [String: String]) -> D {
    D(representations: [.address("a")], commonName: "n", supportingRepresentations: [.serviceIdentifiers(identifiers)])
}
check(service(["p": "i", "q": "j"]) == service(["q": "j", "p": "i"]), "identifier order")
check(service(["p": "i"]) != service(["p": "k"]), "identifier value differs")
check(service(["p": "i"]) != service(["p": "i", "q": "j"]), "extra identifier")

// Accessors (G-XM12).
let c1 = CLLocationCoordinate2D(latitude: 1, longitude: 2), c2 = CLLocationCoordinate2D(latitude: 3, longitude: 4)
func point(_ d: D, _ latitude: Double, _ longitude: Double) -> Bool {
    d.coordinate?.latitude == latitude && d.coordinate?.longitude == longitude
}
let empty = D(representations: [], commonName: "")
check(empty.address == nil && empty.coordinate == nil && empty.commonName == "", "empty descriptor")
let first = D(representations: [.address("a1"), .coordinate(c1), .address("a2"), .coordinate(c2)], commonName: nil)
check(first.address == "a1" && point(first, 1, 2), "first representation wins")
let device: CLLocation = CLLocation(latitude: 5, longitude: 6)
check(point(D(representations: [.deviceLocation(device)], commonName: nil), 5, 6), "device location coordinate")
check(point(D(representations: [.deviceLocation(device), .coordinate(c1)], commonName: nil), 5, 6), "device first")
let invalid = D(representations: [.address(""), .coordinate(.init(latitude: 200, longitude: 0))], commonName: nil)
check(invalid.address == "" && point(invalid, 200, 0), "invalid values kept")
let two = D(representations: [], commonName: nil,
    supportingRepresentations: [.serviceIdentifiers(["p": "1"]), .serviceIdentifiers(["p": "2", "q": "3"])])
check(two.serviceIdentifier(for: "p") == "1" && two.serviceIdentifier(for: "q") == "3", "service identifiers")
let blank = D(representations: [], commonName: nil, supportingRepresentations: [.serviceIdentifiers(["p": "", "": "z"])])
check(blank.serviceIdentifier(for: "p") == "" && blank.serviceIdentifier(for: "q") == nil, "empty identifier")

// Description (G-XM13): what it tells apart. The wording is not macOS's, so it is not asserted.
func description(_ representations: [R], _ name: String? = nil) -> String {
    String(describing: D(representations: representations, commonName: name))
}
let plain = description([])
let withAddress = description([.address("QX")]), withCoordinate = description([.coordinate(c)])
check(description([], "QX").contains("QX") && description([], "") != plain, "description, name")
check(withAddress != plain && !withAddress.contains("QX"), "description, address")
check(withCoordinate != plain && withCoordinate != withAddress, "description, coordinate")
check(description([.deviceLocation(a)]) == withCoordinate, "description, device location")
check(![plain, withAddress, withCoordinate].contains(description([.address("QX"), .coordinate(c)])),
    "description, address and coordinate")
check(String(describing: R.address("A")) == "address(\"A\")", "representation description")
func described(_ key: String) -> String {
    String(describing: D(representations: [], commonName: nil,
        supportingRepresentations: [.serviceIdentifiers([key: "9"])]))
}
check(![plain, withAddress, withCoordinate].contains(described("com.apple.MapKit")), "c5 public MapKit key")
check(described("com.apple.Maps") == plain, "c5 public Maps key")
func everything(_ key: String) -> String {
    String(describing: D(representations: [.address("A"), .coordinate(c)], commonName: "QX",
        supportingRepresentations: [.serviceIdentifiers([key: "9"])]))
}
check(everything("com.apple.MapKit").contains("QX") && everything("com.apple.MapKit") != everything("com.apple.Maps"),
    "description, everything")

// Coded format (G-XM10).
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]
func json<T: Encodable>(_ value: T) -> String {
    do { return String(decoding: try encoder.encode(value), as: UTF8.self) } catch { return "\(error)" }
}
func decode<T: Decodable>(_ type: T.Type, _ source: String) throws -> T {
    try JSONDecoder().decode(type, from: Data(source.utf8))
}
check(json(R.address("1 Main St")) == "\"1 Main St\"", "address JSON")
check(json(R.coordinate(c)) == "{\"latitude\":1.5,\"longitude\":-2.25}", "coordinate JSON")
let identifiers = D.SupportingPlaceRepresentation.serviceIdentifiers(["com.example.a": "1", "b": "2"])
check(json(identifiers) == "{\"serviceIdentifiers\":{\"_0\":{\"b\":\"2\",\"com.example.a\":\"1\"}}}", "identifiers JSON")
let full = D(representations: [.address("x"), .coordinate(c)], commonName: "N",
    supportingRepresentations: [.serviceIdentifiers(["p": "i"])])
let fullJSON = "{\"commonName\":\"N\",\"internalSupportingRepresentations\":[],\"representations\":[\"x\","
    + "{\"latitude\":1.5,\"longitude\":-2.25}],\"supportingRepresentations\":[{\"serviceIdentifiers\":{\"_0\":{\"p\":\"i\"}}}]}"
check(json(full) == fullJSON, "descriptor JSON")
check((try? decode(D.self, fullJSON)) == full, "descriptor JSON round trip")
check(json(D(representations: [], commonName: nil))
    == "{\"internalSupportingRepresentations\":[],\"representations\":[],\"supportingRepresentations\":[]}", "minimal JSON")
do {
    _ = try encoder.encode(R.coordinate(nan))
    check(false, "nan is not encodable")
} catch EncodingError.invalidValue(_, let context) {
    check(context.codingPath.map(\.stringValue) == ["latitude"], "nan is not encodable")
} catch {
    check(false, "nan is not encodable")
}

let plist = PropertyListEncoder()
check((try? PropertyListDecoder().decode(D.self, from: plist.encode(full))) == full, "descriptor plist round trip")

// The internal list holds supporting representations (G-XM15 c4) that nothing else looks at (c5).
func descriptor(_ list: String) -> String {
    "{\"internalSupportingRepresentations\":\(list),\"representations\":[],\"supportingRepresentations\":[]}"
}
let mapKit = descriptor("[{\"serviceIdentifiers\":{\"_0\":{\"com.apple.MapKit\":\"9\"}}}]")
let withInternal = try? decode(D.self, mapKit), without = try? decode(D.self, descriptor("[]"))
check(withInternal.map { json($0) } == mapKit, "c4 internal list is written back")
check(withInternal != nil && withInternal == without, "c5 == ignores the internal list")
check(withInternal.map { String(describing: $0) } == plain, "c5 description ignores the internal list")
check(withInternal != nil && withInternal?.serviceIdentifier(for: "com.apple.MapKit") == nil,
    "c5 serviceIdentifier ignores the internal list")

func failure<T: Decodable>(_ type: T.Type, _ source: String) -> String {
    do {
        _ = try decode(type, source)
        return "decoded"
    } catch DecodingError.dataCorrupted {
        return "corrupted"
    } catch DecodingError.typeMismatch(let expected, let context) {
        return "mismatch \(expected): \(context.debugDescription)"
    } catch DecodingError.keyNotFound(let key, _) {
        return "missing \(key.stringValue)"
    } catch {
        return "\(error)"
    }
}
let corrupted = "corrupted"
check(failure(R.self, "{}") == corrupted, "e1")
check(failure(D.SupportingPlaceRepresentation.self, "{}")
    == "mismatch SupportingPlaceRepresentation: Invalid number of keys found, expected one.", "e2")
check(failure(D.self, "{}") == "missing representations", "e3")
check(failure(D.self, "{\"representations\":[]}") == "missing supportingRepresentations", "e4")
check(failure(D.self, "{\"representations\":[],\"supportingRepresentations\":[],\"extra\":1}")
    == "missing internalSupportingRepresentations", "e5")
check(failure(R.self, "{\"address\":\"a\",\"coordinate\":[1,2]}") == corrupted, "e6")

for (label, list) in [("int", "[17]"), ("string", "[\"x\"]")] {
    check(failure(D.self, descriptor(list)).hasPrefix("mismatch "), "c4 \(label) element")
}
let oneKey = "mismatch SupportingPlaceRepresentation: Invalid number of keys found, expected one."
check(failure(D.self, descriptor("[{}]")) == oneKey, "c4 empty-object element")
check(failure(D.self, descriptor("[{\"other\":{\"_0\":{}}}]")) == oneKey, "c4 other-case element")
check(failure(D.self, descriptor("[{\"serviceIdentifiers\":{}}]")) == "missing _0", "c4 no-_0 element")

// Strings and coordinates (G-XM15 c3).
for string in ["", "abcd", "aGVsbG8gd29ybGQ="] {
    check((try? decode(R.self, "\"\(string)\"")) == .address(string), "c3 string is an address: \(string)")
}
check((try? decode(R.self, "{\"latitude\":1.5,\"longitude\":-2.25,\"x\":1}")) == .coordinate(c), "c3 extra key")
check(failure(R.self, "{\"latitude\":1.5}") == corrupted, "c3 missing longitude")

// Property list Data is a location archive or nothing (G-XM15 c3).
func fromData(_ data: Data) throws -> R {
    try PropertyListDecoder().decode([R].self, from: plist.encode([data]))[0]
}
let string = try? NSKeyedArchiver.archivedData(withRootObject: "hello" as NSString, requiringSecureCoding: true)
check(string != nil, "c3 NSString archive made")
for (label, data) in [("junk", Data([1, 2, 3])), ("empty", Data()), ("header only", Data("bplist00".utf8)),
    ("NSString archive", string ?? Data())] {
    do {
        _ = try fromData(data)
        check(false, "c3 \(label)")
    } catch DecodingError.dataCorrupted {
        check(true, "c3 \(label)")
    } catch {
        check(false, "c3 \(label): \(error)")
    }
}

// A device location survives a property list and not JSON (G-XM15 c6). The archive's keys are CoreLocation's.
func same(_ representation: R?) -> Bool {
    guard case .deviceLocation(let b) = representation else { return false }
    return b.coordinate.latitude == 1.5 && b.coordinate.longitude == -2.25 && b.altitude == 3
        && b.horizontalAccuracy == 4 && b.verticalAccuracy == 5 && b.timestamp.timeIntervalSinceReferenceDate == 8
}
check(same(try? PropertyListDecoder().decode([R].self, from: plist.encode([R.deviceLocation(a)]))[0]),
    "c6 device location, property list")
let back = try? JSONDecoder().decode(R.self, from: encoder.encode(R.deviceLocation(a)))
if case .address(let address) = back {
    check(address.hasPrefix("YnBsaXN0"), "c6 device location, JSON gives an address")
} else {
    check(false, "c6 device location, JSON gives an address")
}

// The members the public module interface does not show (G-XM14), and the relations the probe showed.
for (label, d) in [("G-XM14 coordinate", D(representations: [.coordinate(c1)], commonName: nil)),
    ("G-XM14 public", D(representations: [.address("a"), .coordinate(c1)], commonName: "N",
        supportingRepresentations: [.serviceIdentifiers(["p": "1"]), .serviceIdentifiers(["p": "2", "q": "3"])]))] {
    check(d.wellKnownName == d.commonName && d.placeRepresentations == d.representations, "\(label) aliases")
    check(d._placemarkData == nil, "\(label) _placemarkData is nil by default")
    // Inferred, not observed: G-XM14 did not call supportingPlaceRepresentations.
    check(d.supportingPlaceRepresentations == d.supportingRepresentations, "inferred: \(label) supporting alias")
}
func identifiers(_ d: D?) -> [String?] {
    ["p", "q", "z", "", "com.apple.MapKit"].map { d?.serviceIdentifierFor(serviceProvider: $0) }
}
check(identifiers(two) == ["1", "3", nil, nil, nil], "G-XM14 serviceIdentifierFor(serviceProvider:)")
let decodedInternal = try? decode(D.self, "{\"commonName\":\"N\",\"internalSupportingRepresentations\":"
    + "[{\"serviceIdentifiers\":{\"_0\":{\"p\":\"7\",\"z\":\"9\"}}}],\"representations\":[\"a\"],"
    + "\"supportingRepresentations\":[{\"serviceIdentifiers\":{\"_0\":{\"p\":\"1\"}}}]}")
check(identifiers(decodedInternal) == ["1", nil, nil, nil, nil], "G-XM14 internal identifiers are not returned")

let unset = D(representations: [], commonName: nil)
var marked = unset
marked._placemarkData = Data([1, 2, 3])
let markedJSON = "{\"_placemarkData\":\"AQID\",\"internalSupportingRepresentations\":[],\"representations\":[],"
    + "\"supportingRepresentations\":[]}"
check(marked._placemarkData == Data([1, 2, 3]) && marked == unset, "G-XM14 _placemarkData set, == ignores it")
check(json(marked) == markedJSON, "G-XM14 _placemarkData JSON")
check((try? decode(D.self, markedJSON))?._placemarkData == Data([1, 2, 3]), "G-XM14 _placemarkData decoded")
check(String(describing: marked) == plain, "G-XM14 description ignores _placemarkData")
marked._placemarkData = nil
check(marked._placemarkData == nil, "G-XM14 _placemarkData reset")
check(json(marked) == json(unset), "inferred: no _placemarkData key after reset")

let cases: [(String, [R], String?, [D.SupportingPlaceRepresentation])] = [
    ("e0", [], nil, []), ("e1", [], "N", []), ("e2", [.address("a")], nil, []), ("e3", [.address("")], "", []),
    ("e4", [.coordinate(c1)], "W", [.serviceIdentifiers(["p": "1"])]),
    ("e5", [.coordinate(.init(latitude: 200, longitude: 0))], "N", []),
    ("e6", [.address("a"), .coordinate(c1)], "N", []), ("e7", [], nil, [.serviceIdentifiers(["p": "1"])]),
    ("e8", [.address("a")], "", []), ("e9", [.address("")], "N", []),
]
for (label, representations, name, supporting) in cases {
    let d = D(placeRepresentations: representations, wellKnownName: name, supportingPlaceRepresentations: supporting)
    check(d != nil && d?.representations == representations && d?.commonName == name
        && d?.supportingRepresentations == supporting, "G-XM14 init \(label)")
}

// The nested class: its runtime name and superclass.
check(NSStringFromClass(D.__.self) == "_TtCV10GeoToolbox15PlaceDescriptor2__", "G-XM14 class __ name")
check(class_getSuperclass(D.__.self).map { NSStringFromClass($0) } == "_TtCs12_SwiftObject", "G-XM14 class __ superclass")

// The .tbd's names of these members, each from the library under test.
for name in ["13wellKnownNameSSSgvg", "13wellKnownNameSSSgvpMV", "14_placemarkData10Foundation0F0VSgvg",
    "14_placemarkData10Foundation0F0VSgvs", "14_placemarkData10Foundation0F0VSgvM",
    "14_placemarkData10Foundation0F0VSgvpMV", "20placeRepresentationsSayAC0C14RepresentationOGvg",
    "20placeRepresentationsSayAC0C14RepresentationOGvpMV",
    "010supportingC15RepresentationsSayAC010SupportingC14RepresentationOGvg",
    "010supportingC15RepresentationsSayAC010SupportingC14RepresentationOGvpMV",
    "20serviceIdentifierFor0E8ProviderSSSgSS_tF",
    "20placeRepresentations13wellKnownName010supportingcF0ACSgSayAC0C14RepresentationOG_SSSgSayAC010SupportingcK0OGtcfC",
    "2__Cfd", "2__CfD", "2__CMa", "2__CMm", "2__CMn", "2__CMo", "2__CMu", "2__CN"] {
    var found = Dl_info()
    let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s10GeoToolbox15PlaceDescriptorV" + name)
    check(symbol != nil && dladdr(symbol!, &found) != 0 && strcmp(found.dli_fname, image.dli_fname) == 0,
        ".tbd export \(name)")
}

print(failures == 0 ? "PASS: \(marker)" : "FAIL: \(marker): \(failures) checks")
exit(failures == 0 ? 0 : 1)
