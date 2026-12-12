// UTHardwareColor and URL.appendingPathComponent(_:conformingTo:) of the UniformTypeIdentifiers overlay.
// CoreDevice weakly binds the UTHardwareColor metadata accessor and conformances; a missing accessor binds to NULL
// and the first call jumps to address 0. The first block probes the bound symbols by name with dlsym and compiles
// against any overlay (build with -DNO_DIRECT to run it against one that lacks the type). Exits non-zero on failure.

import Foundation
import UniformTypeIdentifiers

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let boundSymbols = [
	"$s22UniformTypeIdentifiers15UTHardwareColorOMa",
	"$s22UniformTypeIdentifiers15UTHardwareColorOMn",
	"$s22UniformTypeIdentifiers15UTHardwareColorO9hashValueSivg",
	"$s22UniformTypeIdentifiers15UTHardwareColorOSQAAMc",
	"$s22UniformTypeIdentifiers15UTHardwareColorOSEAAMc",
	"$s22UniformTypeIdentifiers15UTHardwareColorOSeAAMc",
]
var addresses: [String: UnsafeMutableRawPointer] = [:]
for name in boundSymbols {
	let address = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name)  // RTLD_DEFAULT
	check(address != nil, "dlsym finds \(name)")
	if let address { addresses[name] = address }
}

if let accessor = addresses[boundSymbols[0]] {
	typealias Accessor = @convention(c) (Int) -> UnsafeRawPointer
	let metadata = unsafeBitCast(accessor, to: Accessor.self)(0)
	check(metadata.load(as: Int.self) == 0x201, "the metadata accessor returns metadata of enum kind (0x201)")
}
if let descriptor = addresses[boundSymbols[1]] {
	check(descriptor.load(as: UInt32.self) & 0x1f == 18, "the nominal type descriptor is an enum descriptor (context kind 18)")
}

#if !NO_DIRECT
let unknown = UTHardwareColor.unknown
check(unknown == .unknown, "Equatable: unknown == unknown")
check(unknown.hashValue == UTHardwareColor.unknown.hashValue, "Hashable: equal values hash equally")
check(Set([unknown, .unknown]).count == 1, "Hashable: a Set holds one unknown")
check((unknown as Any) is any Equatable && (unknown as Any) is any Hashable, "runtime finds the Equatable and Hashable conformances")
check((unknown as Any) is any Encodable && (unknown as Any) is any Decodable, "runtime finds the Encodable and Decodable conformances")
check(String(describing: UTHardwareColor.self) == "UTHardwareColor", "metadata describes itself as UTHardwareColor")

let encoded = try JSONEncoder().encode([unknown])
check(String(data: encoded, encoding: .utf8) == "[\"unknown\"]", "Encodable writes the string \"unknown\"")
check(try JSONDecoder().decode([UTHardwareColor].self, from: encoded) == [.unknown], "Decodable reads it back")
check(try JSONDecoder().decode([UTHardwareColor].self, from: Data("[\"black\"]".utf8)) == [.unknown], "Decodable maps any string to unknown")

// URL.appendingPathComponent(_:conformingTo:)
let base = URL(fileURLWithPath: "/tmp/uti-test", isDirectory: true)
check(base.appendingPathComponent("notes", conformingTo: .plainText).lastPathComponent == "notes.txt", "adds the preferred extension")
check(base.appendingPathComponent("notes.txt", conformingTo: .plainText).lastPathComponent == "notes.txt", "keeps a conforming extension")
check(base.appendingPathComponent("a.png", conformingTo: .plainText).lastPathComponent == "a.png.txt", "adds the extension after a non-conforming one")
check(base.appendingPathComponent("Foo.app", conformingTo: .applicationBundle).lastPathComponent == "Foo.app", "keeps .app for a bundle type")
check(base.appendingPathComponent("blob", conformingTo: .data).lastPathComponent == "blob", "a type without a preferred extension adds none")
// QUIRK: macOS 26.7.3 marks the result as a directory URL for a type that conforms to .directory (black-box observation).
check(base.appendingPathComponent("Foo", conformingTo: .applicationBundle).lastPathComponent == "Foo.app", "adds .app to a bundle name")
check(base.appendingPathComponent("Foo", conformingTo: .applicationBundle).hasDirectoryPath, "a bundle type gives a directory URL (extension added)")
check(base.appendingPathComponent("Foo.app", conformingTo: .applicationBundle).hasDirectoryPath, "a bundle type gives a directory URL (extension kept)")
check(base.appendingPathComponent("Foo", conformingTo: .folder).hasDirectoryPath, "a folder gives a directory URL")
check(!base.appendingPathComponent("Foo", conformingTo: .data).hasDirectoryPath, "a data file does not")
check(!base.appendingPathComponent("notes", conformingTo: .plainText).hasDirectoryPath, "neither does a text file")
check(base.appendingPathComponent("x.JPG", conformingTo: .jpeg).lastPathComponent == "x.JPG", "the extension match ignores case")
#endif

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
