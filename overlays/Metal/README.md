# Metal overlay

Swift 5.2.2 overlay extensions for Metal (`MTLCopyAllDevicesWithObserver(handler:)`, `MTLTexture.makeTextureView(pixelFormat:textureType:levels:slices:)`, `Range`-based encoders and indirect command buffers, `getDefaultSamplePositions`, `MTLRenderPassDescriptor` sample positions, `MTLBuffer` debug markers and `didModifyRange`, and `MTLFunctionConstantValues.setConstantValues`), unmodified.

Sources: `stdlib/public/Darwin/Metal` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), license header kept. Needs the `NS_REFINED_FOR_SWIFT` / `NS_SWIFT_NAME` annotations, nullability updates, and missing protocol methods in `darlinghq/darling-metal#220`. Built only when the main repository lists `Metal` in `DARLING_SWIFT_SDK_OVERLAYS`; otherwise `swift_markers.cmake` keeps the arm64 marker library. `../tests/metal.swift` and `../tests/metal.exports` cover it.
