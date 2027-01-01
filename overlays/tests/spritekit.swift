// SpriteKit overlay: the SKWarpGeometryGrid initializer and replacing methods, and the four playground quick looks.
// Exits non-zero on failure.

import AppKit
import SpriteKit
import simd

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let identity = SKWarpGeometryGrid(columns: 2, rows: 1, sourcePositions: [], destinationPositions: [])
check(identity.vertexCount == 6 && identity.sourcePosition(at: 1) == SIMD2<Float>(0.5, 0), "identity grid")

let positions = (0..<6).map { SIMD2<Float>(Float($0), 0.25) }
let others = (0..<6).map { SIMD2<Float>(Float($0), 0.75) }
let grid = SKWarpGeometryGrid(columns: 2, rows: 1, sourcePositions: positions, destinationPositions: others)
check(grid.sourcePosition(at: 4) == positions[4] && grid.destPosition(at: 5) == others[5], "both arrays")

let sourceOnly = SKWarpGeometryGrid(columns: 2, rows: 1, sourcePositions: positions)
check(sourceOnly.sourcePosition(at: 4) == positions[4] && sourceOnly.destPosition(at: 4) == identity.destPosition(at: 4),
	"source positions only")
let destinationOnly = SKWarpGeometryGrid(columns: 2, rows: 1, destinationPositions: others)
check(destinationOnly.destPosition(at: 4) == others[4] && destinationOnly.sourcePosition(at: 4) == identity.sourcePosition(at: 4),
	"destination positions only")

let source = identity.replacingBySourcePositions(positions: positions)
check(source.sourcePosition(at: 3) == positions[3] && source.destPosition(at: 3) == identity.destPosition(at: 3),
	"replacing the source positions")
let destination = identity.replacingByDestinationPositions(positions: others)
check(destination.destPosition(at: 3) == others[3] && destination.sourcePosition(at: 3) == identity.sourcePosition(at: 3),
	"replacing the destination positions")

func isSprite(_ look: PlaygroundQuickLook) -> Bool {
	if case .sprite(let image) = look { return image is NSImage }
	return false
}
// Darling's SpriteKit has no _copyImageData, so each quick look is an empty image.
check(isSprite(SKShapeNode().customPlaygroundQuickLook), "SKShapeNode quick look")
check(isSprite(SKSpriteNode().customPlaygroundQuickLook), "SKSpriteNode quick look")
check(isSprite(SKTexture().customPlaygroundQuickLook), "SKTexture quick look")
check(isSprite(SKTextureAtlas().customPlaygroundQuickLook), "SKTextureAtlas quick look")

exit(failures == 0 ? 0 : 1)
