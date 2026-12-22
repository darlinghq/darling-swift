# GeoToolbox

`PlaceDescriptor` and its representations, written for Darling from the module interface and `.tbd` of the macOS SDK,
Apple's public documentation and the export names of the macOS library. The coded format, the description, equality
and the accessors are as guest probes G-XM10 to G-XM13 and G-XM15 showed them: exported GeoToolbox API called in a Darling guest,
with GeoToolbox loaded from the macOS cache, results only. No Apple binary or private source was read.
`CLLocation` and `CLLocationCoordinate2D` come from Darling's CoreLocation. macOS links GeoToolbox against
`_LocationEssentials` instead, which Darling does not have yet.

## Off by default

`-DDARLING_BUILD_SWIFT_GEOTOOLBOX=ON` builds and installs the framework; with the default `OFF` nothing of it is
built or installed. The reason is that exported names are still missing (below), while a copy on disk takes precedence
over the copy in the macOS cache. `tests/geotoolbox.swift` is compiled by hand against a build with the option on.

## Coded format

- A `PlaceRepresentation` is a single value: an address is a string, a coordinate is `{latitude, longitude}` (further
  keys are ignored), a device location is `Data` holding a keyed archive of the `CLLocation`.
- A `SupportingPlaceRepresentation` is `{"serviceIdentifiers":{"_0":{...}}}`.
- A `PlaceDescriptor` has `commonName` (left out when nil), `representations`, `supportingRepresentations` and
  `internalSupportingRepresentations`. The last three are always written and required.
  `internalSupportingRepresentations` holds supporting representations; `==`, `description` and
  `serviceIdentifier(for:)` do not look at it.

A string is always read as an address, and JSON writes `Data` as a base64 string. So a device location survives a
property list but not JSON, from which it comes back as an address, as on macOS. A representation that is none of the
three, a coordinate with a key missing and data that is not an archive of a `CLLocation` are reported as
`DecodingError.dataCorrupted`, "Could not decode a PlaceRepresentation".

## Equality and description

- `==` of two device locations is the left one's `isEqual:`. On macOS, `CLLocation`'s own `isEqual:` is false for two
  objects with equal values; what Darling's answers is CoreLocation's matter.
- `description` ends in `hasMapKitIdentifier: true` when `supportingRepresentations` has an identifier for
  `com.apple.MapKit`.

## Device locations and CoreLocation

The inner content of the archive is whatever CoreLocation's `CLLocation` writes. Coding a device location needs a
`CLLocation` that adopts `NSSecureCoding`; with one that does not, encoding and decoding throw. An older Darling
`CLLocation` is such a stub. The one on the main repository's master writes the `kCLLocationCodingKey...` names for
coordinate, altitude, accuracies, course, speed and timestamp. The archive that macOS wrote in the probe has those
names and more (speed and course accuracy, floor, source information among them), which Darling's `CLLocation` does
not read.

## Differences from newer macOS

Apple's documentation of `init(representations:commonName:supportingRepresentations:)` says that from iOS 27 an empty
`representations` array, an empty address or an invalid coordinate crashes. This initializer accepts all three.

## Unknown

- Whether a device location's archive written by macOS decodes in Darling, or one written by Darling on macOS.

## Not implemented

GeoToolbox.tbd of SDK 26.2 lists 63 names; 43 are defined here and 20 are missing. Three more names are defined
here that the .tbd does not list, those of `description` and `CustomStringConvertible`. An image that binds a missing
name strongly fails to load from disk against this library; a weak bind resolves to null instead. What an image in the
macOS cache gets, whose binds the cache builder has already resolved, has not been tested.

- `wellKnownName`, `placeRepresentations`, `supportingPlaceRepresentations`, the failable initializer taking those
  labels, `serviceIdentifierFor(serviceProvider:)` and `_placemarkData` (XM2-14).
- The metadata of a nested class `__`.

Also not defined, and not in the .tbd: `serviceIdentifiers`, the `internal...` members and their initializer,
`init(with:appendingServiceIdentifiers:...)` (XM2-14), `_GeoToolboxVersionNumber` and `_GeoToolboxVersionString`.
