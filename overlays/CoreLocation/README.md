# CoreLocation overlay

`CLLocationCoordinate2D` bridging to `NSValue`. `CLError.swift` is unmodified and has no macOS declarations.
Sources: `stdlib/public/Darwin/CoreLocation` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`CoreLocation` in `DARLING_SWIFT_SDK_OVERLAYS`. `NSValue.swift` is `NSValue.swift.gyb` expanded with `utils/gyb.py --line-directive ''` of the same tag. One edit: the
source calls `NSValue.method(for:)` for `valueWithMKCoordinate:` and takes a nil result to mean that MapKit is not
loaded. Darling's headers import the method as non-optional, and objc4 returns the forwarding IMP, not nil, for a
missing method, so the overlay asks `NSValue.responds(to:)` first. `../tests/corelocation.swift` bridges a coordinate
without MapKit, or with it loaded first when given the argument `mapkit`; `../tests/corelocation.exports` lists the exports.
