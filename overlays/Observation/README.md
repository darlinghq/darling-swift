# Swift Observation

Darling builds the Observation module and libswiftObservation from the Swift open source project's
[Swift 6.3.3 release](https://github.com/swiftlang/swift/tree/064859e41d68596f486c5d724401cb370f260409/stdlib/public/Observation/Sources/Observation).
The files in `Sources` are unchanged from commit `064859e41d68596f486c5d724401cb370f260409`, except that
`ObservationTracking.swift` adds the `_collectObservationAccesses` SPI (marked `// Darling:`), a wrapper of the file's own
`generateAccessList` for SwiftUI-style frameworks that track the accesses of a body evaluation themselves.
The accompanying Swift runtime headers come from the same commit.

The upstream library is licensed under Apache License 2.0 with the Runtime Library Exception.
See [LICENSE.txt](LICENSE.txt).
