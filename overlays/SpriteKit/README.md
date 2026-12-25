# SpriteKit overlay

`SKColor`, the `SKWarpGeometryGrid` initializer and replacing methods, and the playground quick looks, unmodified.
`SpriteKitQuickLooks.swift` is the `.gyb` source expanded with `utils/gyb.py --line-directive ''` of the tag `swift-5.2.2-RELEASE`. It needs
the module map, the AppKit import and the warp grid of the main repository's SpriteKit. Darling's SpriteKit has no
`_copyImageData`, so each quick look is an empty image.
Sources: `stdlib/public/Darwin/SpriteKit` at the same tag (Apache License 2.0 with Runtime Library Exception). Built only when the main repository lists
`SpriteKit` in `DARLING_SWIFT_SDK_OVERLAYS`. `../tests/spritekit.swift` and `../tests/spritekit.exports` cover it.
