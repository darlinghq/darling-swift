// Metal overlay: exercises MTLCopyAllDevicesWithObserver at runtime and references the
// remaining macOS Swift 5.2.2 Metal overlay entry points (including MTLTexture.makeTextureView).
// Exits non-zero on failure.

import Darwin
import Foundation
import Metal

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

// Keep overlay entry points referenced without requiring a live GPU.
@inline(never)
func referenceMetalOverlay(
	blit: MTLBlitCommandEncoder,
	buffer: MTLBuffer,
	compute: MTLComputeCommandEncoder,
	device: MTLDevice,
	constants: MTLFunctionConstantValues,
	argEncoder: MTLArgumentEncoder,
	render: MTLRenderCommandEncoder,
	indirect: MTLIndirectCommandBuffer,
	pass: MTLRenderPassDescriptor,
	texture: MTLTexture
) {
	let r = 0..<1
	blit.fill(buffer: buffer, range: r, value: 0)
	blit.resetCommandsInBuffer(indirect, range: r)
	blit.copyIndirectCommandBuffer(indirect, sourceRange: r, destination: indirect, destinationIndex: 0)
	blit.optimizeIndirectCommandBuffer(indirect, range: r)

	buffer.didModifyRange(r)
	buffer.addDebugMarker("m", range: r)

	compute.useResources([], usage: [])
	compute.useHeaps([])
	compute.setBuffers([nil], offsets: [0], range: r)
	compute.setTextures([nil], range: r)
	compute.setSamplerStates([nil], range: r)
	compute.setSamplerStates([nil], lodMinClamps: [0], lodMaxClamps: [1], range: r)
	compute.memoryBarrier(resources: [])

	_ = device.getDefaultSamplePositions(sampleCount: 1)

	var v: UInt32 = 0
	withUnsafeBytes(of: &v) { raw in
		if let base = raw.baseAddress {
			constants.setConstantValues(base, type: .uInt, range: r)
		}
	}

	argEncoder.setBuffers([nil], offsets: [0], range: r)
	argEncoder.setTextures([nil], range: r)
	argEncoder.setSamplerStates([nil], range: r)
	argEncoder.setRenderPipelineStates([nil], range: r)
	argEncoder.setIndirectCommandBuffers([nil], range: r)

	render.useResources([], usage: [])
	render.useHeaps([])
	render.setViewports([])
	render.setScissorRects([])
	render.setVertexBuffers([nil], offsets: [0], range: r)
	render.setVertexTextures([nil], range: r)
	render.setVertexSamplerStates([nil], range: r)
	render.setVertexSamplerStates([nil], lodMinClamps: [0], lodMaxClamps: [1], range: r)
	render.setFragmentBuffers([nil], offsets: [0], range: r)
	render.setFragmentTextures([nil], range: r)
	render.setFragmentSamplerStates([nil], range: r)
	render.setFragmentSamplerStates([nil], lodMinClamps: [0], lodMaxClamps: [1], range: r)
	render.memoryBarrier(resources: [], after: [], before: [])
	render.executeCommandsInBuffer(indirect, range: r)
	render.executeCommandsInBuffer(indirect, indirectBuffer: buffer, offset: 0)

	indirect.reset(r)

	pass.setSamplePositions([])
	_ = pass.getSamplePositions()

	_ = texture.makeTextureView(pixelFormat: .bgra8Unorm, textureType: .type2D, levels: r, slices: r)
}

if CommandLine.arguments.contains("--reference-only") {
	print(String(describing: referenceMetalOverlay as Any))
	exit(0)
}

let (devices, observer) = MTLCopyAllDevicesWithObserver { _, _ in }
check(observer.isKind(of: NSObject.self), "MTLCopyAllDevicesWithObserver returns an NSObject observer")
check(true, "MTLCopyAllDevicesWithObserver returned \(devices.count) device(s)")
MTLRemoveDeviceObserver(observer)

exit(failures == 0 ? 0 : 1)
