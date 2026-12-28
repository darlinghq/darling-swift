# CoreLocation overlay

`CLLocationCoordinate2D` bridging to `NSValue`. `CLError.swift` is unmodified and has no macOS declarations.
Sources: `stdlib/public/Darwin/CoreLocation` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`CoreLocation` in `DARLING_SWIFT_SDK_OVERLAYS`. `NSValue.swift` is `NSValue.swift.gyb` expanded with `utils/gyb.py --line-directive ''` of the same tag. One edit: the
source calls `NSValue.method(for:)` for `valueWithMKCoordinate:` and takes a nil result to mean that MapKit is not
loaded. Darling's headers import the method as non-optional, and objc4 returns the forwarding IMP, not nil, for a
missing method, so the overlay asks `NSValue.responds(to:)` first. `../tests/corelocation.swift` bridges a coordinate
without MapKit, or with it loaded first when given the argument `mapkit`; `../tests/corelocation.exports` lists the exports.

## CLLocationUpdate, CLServiceSession, CLHistoricalPlaceContext

Written for Darling from Apple's public documentation, the names that applications import, and measurements on
macOS 26. `LocationFeed.swift` takes their contents from Darling's `CLLocationManager`.

| Type | In Darling |
|---|---|
| `CLLocationUpdate` | The first update comes at once and tells what is missing; then one for each location or change. The configurations behave alike, and motion is not detected. |
| `CLServiceSession` | Asks for the permission. `diagnostics` reports changes only, as measured. Available on macOS to Mac Catalyst applications only. |
| `CLHistoricalPlaceContext` and the visit history of a session | Not in the public SDK. Darling records no visits, so they say that the history is unsupported. |

When only the location services are switched on or off and the permission stays the same, Darling's `CLLocationManager`
tells its delegate nothing, so no update comes either.

`../tests/corelocation_updates.swift` runs on macOS against Apple's framework, and in Darling also with the argument
`fake`, where it answers for `CLLocationManager` and goes through permission, locations, errors and denial.
