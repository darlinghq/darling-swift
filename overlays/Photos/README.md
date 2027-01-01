# Photos overlay

The `PHProjectChangeRequest.removeAssets` overloads, unmodified. `PHChange.swift` has no macOS declarations.
Sources: `stdlib/public/Darwin/Photos` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`Photos` in `DARLING_SWIFT_SDK_OVERLAYS`. The test calls nothing: it looks the mangled names up with `dlsym`, since calls bind lazily. `../tests/photos.exports` lists the exports. A program that imports both Photos and Foundation does not compile until
Darling's `Photos/NSProgressReporting.h` stops redeclaring Foundation's protocol, so the test does not compile yet.
