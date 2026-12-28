# GeoToolbox

`PlaceDescriptor` and its representations, written for Darling from the module interface and `.tbd` of the macOS SDK,
Apple's public documentation and the export names of the macOS library. The coded format, equality and the
accessors are as guest probes G-XM10 to G-XM15 showed them: exported GeoToolbox API called in a Darling guest,
with GeoToolbox loaded from the macOS cache, results only. No Apple binary or private source was read.
`CLLocation` and `CLLocationCoordinate2D` come from Darling's CoreLocation. macOS links GeoToolbox against
`_LocationEssentials` instead, which Darling does not have yet.

## Off by default

`-DDARLING_BUILD_SWIFT_GEOTOOLBOX=ON` builds and installs the framework; with the default `OFF` nothing of it is
built or installed. The reason is that exported names of the macOS library are still missing (below), while a copy on
disk takes precedence over the copy in the macOS cache. `tests/geotoolbox.swift` is compiled by hand against a build
with the option on.

## Coded format

- A `PlaceRepresentation` is a single value: an address is a string, a coordinate is `{latitude, longitude}` (further
  keys are ignored), a device location is `Data` holding a keyed archive of the `CLLocation`.
- A `SupportingPlaceRepresentation` is `{"serviceIdentifiers":{"_0":{...}}}`.
- A `PlaceDescriptor` has `commonName` (left out when nil), `representations`, `supportingRepresentations` and
  `internalSupportingRepresentations`. The last three are always written and required.
  `internalSupportingRepresentations` holds supporting representations; `==`, `description` and
  `serviceIdentifier(for:)` do not look at it.
- `_placemarkData` is `Data`, written only when set; `==` and `description` do not look at it.

A string is always read as an address, and JSON writes `Data` as a base64 string. So a device location survives a
property list but not JSON, from which it comes back as an address, as on macOS. A representation that is none of the
three, a coordinate with a key missing and data that is not an archive of a `CLLocation` are reported as
`DecodingError.dataCorrupted`. The message is our own.

## Members beside the public interface

`GeoToolbox.tbd` lists members that the module interface does not. As G-XM14 showed them:

- `wellKnownName`, `placeRepresentations` and `serviceIdentifierFor(serviceProvider:)` answer what `commonName`,
  `representations` and `serviceIdentifier(for:)` do.
- `init?(placeRepresentations:wellKnownName:supportingPlaceRepresentations:)` returned a value for all ten inputs tried,
  among them no representations, empty strings and latitude 200. It never returns nil here; which input makes macOS
  return nil, if any, is not known.
- `_placemarkData` can be set, is nil by default and survives coding.
- The nested class `__` is a root Swift class; nothing else about it was observed.

`supportingPlaceRepresentations` is **inferred**: the probe found the export and did not call it. It answers
`supportingRepresentations`, going by its name.

## Equality and description

- `==` of two coordinates is true if the latitudes and the longitudes each differ by less than 0.000001. A number that
  is not finite equals nothing (seen on macOS 26.7.3).
- `==` of two device locations is the left one's `isEqual:`. On macOS, `CLLocation`'s own `isEqual:` is false for two
  objects with equal values; what Darling's answers is CoreLocation's matter.
- `description` gives the common name and says whether there are an address, a coordinate and, in
  `supportingRepresentations`, an identifier for `com.apple.MapKit`. macOS reports the same facts; the wording is our
  own.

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

All 63 names of GeoToolbox.tbd of SDK 26.2 are defined here (checked on arm64), and three more that it does not list,
those of `description` and `CustomStringConvertible`. The macOS library exports 11 names beyond these, which are not defined:
`serviceIdentifiers`, the `internal...` members and their initializer,
`init(with:appendingServiceIdentifiers:...)` (XM2-14), `_GeoToolboxVersionNumber` and `_GeoToolboxVersionString`.

An image that binds a missing name strongly fails to load from disk against this library; a weak bind resolves to null
instead. What an image in the macOS cache gets, whose binds the cache builder has already resolved, has not been tested.
