# Vision overlay

`VNFaceLandmarkRegion2D.normalizedPoints` and `pointsInImage(imageSize:)`, unmodified.
Sources: `stdlib/public/Darwin/Vision` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`Vision` in `DARLING_SWIFT_SDK_OVERLAYS`. The test calls nothing: it looks the mangled names up with `dlsym`, since calls bind lazily. `../tests/vision.exports` lists the exports.
