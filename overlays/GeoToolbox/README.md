# GeoToolbox

`PlaceDescriptor` and its representations, written for Darling from the module interface and `.tbd` of the macOS SDK,
Apple's public documentation and the export names of the macOS library. No Apple binary or private source was read.
`CLLocation` and `CLLocationCoordinate2D` come from Darling's CoreLocation. macOS links GeoToolbox against
`_LocationEssentials` instead, which Darling does not have yet.

## Off by default

`-DDARLING_BUILD_SWIFT_GEOTOOLBOX=ON` builds and installs the framework; with the default `OFF` nothing of it is
built or installed. `PlaceDescriptor` lacks its public `Codable` conformance (XM2-10), `OmniSearchTypes` in the macOS
cache strongly binds that conformance, and a copy on disk takes precedence over the copy in the cache.
`tests/geotoolbox.swift` is compiled by hand against a build with the option on.

## Differences from newer macOS

Apple's documentation of `init(representations:commonName:supportingRepresentations:)` says that from iOS 27 an empty
`representations` array, an empty address or an invalid coordinate crashes. This initializer accepts all three.

## Not confirmed against macOS

- Equality (XM2-11): that all three properties of a `PlaceDescriptor` take part, that device locations compare with
  `isEqual:`, and that coordinates compare as two numbers. The test does not assert any of this.
- Accessors (XM2-12): which representation `address`, `coordinate` and `serviceIdentifier(for:)` take when several
  qualify, and whether `coordinate` uses a device location. Here the first that qualifies wins; the documentation only
  asks callers to sort representations with the most accurate first. The test does not assert any of this.

## Not implemented

31 of the 62 unique names that the macOS library exports (per GeoToolbox.tbd of SDK 26.2) are missing, and 31 are implemented. An image that binds one of them strongly fails to
load from disk against this library; a weak bind resolves to null instead. What an image in the macOS cache gets, whose
binds the cache builder has already resolved, has not been tested.

- `Codable` on `PlaceDescriptor` and its two representation types (12 names). The interface declares it, but not the
  coded format, and data written in a made-up format would outlive it (XM2-10).
- `description` and `CustomStringConvertible` (XM2-13).
- `wellKnownName`, `placeRepresentations`, `supportingPlaceRepresentations`, the failable initializer taking those
  labels, `serviceIdentifiers`, `serviceIdentifierFor(serviceProvider:)`, `_placemarkData`, the `internal...` members
  and their initializer, and `init(with:appendingServiceIdentifiers:...)` (XM2-14).
- The metadata of a nested class `__`.
- `_GeoToolboxVersionNumber` and `_GeoToolboxVersionString`.
