// MetalKit overlay: the two vertex descriptor conversions with their throws, and MTKMesh.newMeshes of a triangle and
// of a quad mesh where there is a Metal device (its symbol is looked up either way). Exits non-zero on failure.

import Foundation
import Metal
import MetalKit
import ModelIO

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let metal = MTLVertexDescriptor()
metal.attributes[0].format = .float3
metal.attributes[0].offset = 4
metal.layouts[0].stride = 16
do {
	let modelIO = try MTKModelIOVertexDescriptorFromMetalWithError(metal)
	let attribute = modelIO.attributes[0] as! MDLVertexAttribute
	check(attribute.format == .float3 && attribute.offset == 4, "Metal to ModelIO")
	let back = try MTKMetalVertexDescriptorFromModelIOWithError(modelIO)
	check(back?.attributes[0].format == .float3 && back?.layouts[0].stride == 16, "ModelIO to Metal")
} catch {
	check(false, "conversion threw \(error)")
}

let odd = MTLVertexDescriptor()
odd.attributes[0].format = MTLVertexFormat(rawValue: 42)!
do {
	_ = try MTKModelIOVertexDescriptorFromMetalWithError(odd)
	check(false, "a format ModelIO cannot represent throws")
} catch {
	check(true, "a format ModelIO cannot represent throws")
}

let unknown = MDLVertexDescriptor()
unknown.attributes[0] = MDLVertexAttribute(name: "a", format: MDLVertexFormat(rawValue: 0x7fffff)!, offset: 0, bufferIndex: 0)
do {
	_ = try MTKMetalVertexDescriptorFromModelIOWithError(unknown)
	check(false, "a format Metal cannot represent throws")
} catch {
	check(true, "a format Metal cannot represent throws")
}

let overlay = dlopen("/usr/lib/swift/libswiftMetalKit.dylib", RTLD_NOW)
let newMeshes = "$sSo7MTKMeshC8MetalKitE9newMeshes5asset6deviceSaySo7MDLMeshCG13modelIOMeshes_SayABG05metalcE0tSo8MDLAssetC_So9MTLDevice_ptKFZ"
check(overlay != nil && dlsym(overlay, newMeshes) != nil, "newMeshes is exported")
// An asset with one mesh of three float3 vertices and one submesh.
func asset(_ geometry: MDLGeometryType, _ allocator: MTKMeshBufferAllocator) -> (MDLAsset, MDLMesh) {
	let vertices: [Float] = [0, 0, 0, 1, 0, 0, 0, 1, 0]
	let indices: [UInt16] = [0, 1, 2]
	let vertexBuffer = allocator.newBuffer(with: vertices.withUnsafeBufferPointer { Data(buffer: $0) }, type: .vertex)
	let indexBuffer = allocator.newBuffer(with: indices.withUnsafeBufferPointer { Data(buffer: $0) }, type: .index)
	let submesh = MDLSubmesh(name: "part", indexBuffer: indexBuffer, indexCount: 3, indexType: .uInt16,
		geometryType: geometry, material: nil)
	let descriptor = MDLVertexDescriptor()
	descriptor.attributes[0] = MDLVertexAttribute(name: MDLVertexAttributePosition, format: .float3, offset: 0, bufferIndex: 0)
	descriptor.layouts[0] = MDLVertexBufferLayout(stride: 12)
	let mesh = MDLMesh(vertexBuffer: vertexBuffer, vertexCount: 3, descriptor: descriptor, submeshes: [submesh!])
	let asset = MDLAsset()
	asset.add(mesh)
	return (asset, mesh!)
}

if let device = MTLCreateSystemDefaultDevice() {
	let allocator: MTKMeshBufferAllocator = MTKMeshBufferAllocator(device: device)!
	do {
		let (triangles, source) = asset(.triangles, allocator)
		let meshes = try MTKMesh.newMeshes(asset: triangles, device: device)
		check(meshes.modelIOMeshes.count == 1 && meshes.modelIOMeshes[0] === source, "newMeshes returns the source mesh")
		check(meshes.metalKitMeshes.count == 1 && meshes.metalKitMeshes[0].vertexCount == 3
			&& meshes.metalKitMeshes[0].submeshes.count == 1, "newMeshes makes its MetalKit mesh")
	} catch {
		check(false, "newMeshes threw \(error)")
	}
	do {
		_ = try MTKMesh.newMeshes(asset: asset(.quads, allocator).0, device: device)
		check(false, "newMeshes of a quad mesh throws")
	} catch {
		check(true, "newMeshes of a quad mesh throws")
	}
} else {
	print("SKIP: no Metal device, newMeshes not called")
}

exit(failures == 0 ? 0 : 1)
