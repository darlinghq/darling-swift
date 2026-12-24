# GLKit overlay

Element subscripts of the GLKit vector, matrix and quaternion types.
Sources: `stdlib/public/Darwin/GLKit` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`GLKit` in `DARLING_SWIFT_SDK_OVERLAYS`. `GLKMath.swift` is `GLKMath.swift.gyb` expanded with
`utils/gyb.py --line-directive ''` of the same tag and not edited. `../tests/glkit.swift` reads every element of every
type; `../tests/glkit.exports` lists the exports.
