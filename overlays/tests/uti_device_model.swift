// Copyright (C) 2026 Lubos Dolezel
// Run with the CoreServices hardware model declarations registered in LaunchServices.
import Foundation
import UniformTypeIdentifiers

func check(_ model: String, _ color: UTHardwareColor?, _ identifier: String) {
    let result = UTType(_deviceModelCode: model, enclosureColor: color)
    precondition(result?.identifier == identifier && result?.isDeclared == true,
                 "\(model): expected \(identifier), got \(result?.identifier ?? "nil")")
    print("PASS \(model) -> \(identifier)")
}

check("iPhone17,1", nil, "com.apple.iphone-16-pro-1")
check("iPhone17,1", .unknown, "com.apple.iphone-16-pro-1")
check("iPhone17,1", .indexed(2), "com.apple.iphone-16-pro-2")
check("iPhone17,1", .indexed(16), "com.apple.iphone-16-pro-1")
check("iPhone17,1\u{301}", nil, "com.apple.iphone-16-pro-1")
check("iPhone17,1extra", .indexed(4), "com.apple.iphone-16-pro-4")
check("iPad14,3", .indexed(2), "com.apple.ipad-pro-11-4th-2")
check("MacBook8,1", .rgb(225, 225, 223), "com.apple.macbook-retina-silver")
check("MacBook8,1", .rgb(155, 158, 158), "com.apple.macbook-retina")
check("MacBookPro18,1", nil, "com.apple.macbookpro-16-2021")
check("iPHONE17,1", nil, "com.apple.device")
check("OwnedUnknownModel91,7", .indexed(2), "com.apple.device")
check("", nil, "com.apple.device")

let decoder = JSONDecoder()
let encoder = JSONEncoder()
let colors: [(String, UTHardwareColor)] = [
    (#"{"rgb":[225,225,223]}"#, .rgb(225, 225, 223)),
    (#"{"index":-1}"#, .indexed(-1)),
    (#""unknown""#, .unknown),
]
for (text, color) in colors {
    let decoded = try decoder.decode(UTHardwareColor.self, from: Data(text.utf8))
    precondition(decoded == color)
    let encoded = try encoder.encode(color)
    let roundTrip = try decoder.decode(UTHardwareColor.self, from: encoded)
    precondition(roundTrip == color)
    print("PASS color round trip \(text)")
}

do {
    _ = try decoder.decode(UTHardwareColor.self, from: Data(#"{"rgb":[1,2],"index":2}"#.utf8))
    fatalError("A malformed RGB array was accepted")
} catch DecodingError.dataCorrupted {
    print("PASS malformed RGB array is rejected")
}
