# MapKit overlay

`MKCoordinateSpan` bridging to `NSValue`. `NSValue.swift` is the `.gyb` source expanded with
`utils/gyb.py --line-directive ''` of the tag `swift-5.2.2-RELEASE`. It needs the CoreLocation overlay and the main repository's MapKit
headers that import the other frameworks' delegate protocols.
Sources: `stdlib/public/Darwin/MapKit` at the same tag (Apache License 2.0 with Runtime Library Exception). Built only when the main repository lists
`MapKit` in `DARLING_SWIFT_SDK_OVERLAYS`. `../tests/mapkit.swift` and `../tests/mapkit.exports` cover it.
