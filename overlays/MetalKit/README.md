# MetalKit overlay

`MTKMesh.newMeshes(asset:device:)` and the vertex descriptor conversions that throw. One change from the 5.2.2 source:
`MTKModelIOVertexDescriptorFromMetalWithError` returns `result!`, because Darling's header does not mark that result
nonnull (the function returns nil with an error, which is thrown first). It needs the ModelIO and MetalKit module maps of
the main repository and darling-metal's `NS_REFINED_FOR_SWIFT`; no Metal or ModelIO overlay.
Sources: `stdlib/public/Darwin/MetalKit` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception). Built only
when the main repository lists `MetalKit` in `DARLING_SWIFT_SDK_OVERLAYS`. `../tests/metalkit.swift` and
`../tests/metalkit.exports` cover it.
