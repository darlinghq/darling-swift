//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

// SceneKit Swift overlay for Darling, adapted from Apple's swift-5.0-RELEASE
// stdlib/public/SDK/SceneKit/SceneKit.swift.gyb (the geometry initializers, vector and matrix conversions and
// NSValue bridging) and from SceneKit's public API documentation (SCNBoundingVolume's bounds). Modifications for Darling
// are copyright Cristian Magherusan-Stanciu and the Darling project, under the same licence.
//
// Intentionally partial. It covers the conversions between SCNVector3/SCNVector4, the Swift SIMD types and CGFloat,
// the CATransform3D/simd matrix conversions, SCNBoundingVolume's boundingBox and boundingSphere, and the
// SCNGeometrySource(vertices:/normals:/textureCoordinates:) and SCNGeometryElement(indices:primitiveType:) initializers.
// SCNVector3 and SCNVector4 bridge to NSValue; SCNSceneSource gets entryWithIdentifier(_:withClass:).

@_exported import Foundation
@_exported import SceneKit
import CoreGraphics
import simd

public typealias SCNFloat = CGFloat

// MARK: - SCNVector3

extension SCNVector3 {
	public init(_ x: Float, _ y: Float, _ z: Float) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z))
	}

	public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z))
	}

	public init(_ x: Double, _ y: Double, _ z: Double) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z))
	}

	public init(_ x: Int, _ y: Int, _ z: Int) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z))
	}

	public init(_ v: SIMD3<Float>) {
		self.init(x: SCNFloat(v.x), y: SCNFloat(v.y), z: SCNFloat(v.z))
	}

	public init(_ v: SIMD3<Double>) {
		self.init(x: SCNFloat(v.x), y: SCNFloat(v.y), z: SCNFloat(v.z))
	}
}

extension SIMD3 where Scalar == Float {
	public init(_ v: SCNVector3) {
		self.init(Float(v.x), Float(v.y), Float(v.z))
	}
}

extension SIMD3 where Scalar == Double {
	public init(_ v: SCNVector3) {
		self.init(Double(v.x), Double(v.y), Double(v.z))
	}
}

// MARK: - SCNVector4

extension SCNVector4 {
	public init(_ x: Float, _ y: Float, _ z: Float, _ w: Float) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z), w: SCNFloat(w))
	}

	public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: CGFloat) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z), w: SCNFloat(w))
	}

	public init(_ x: Double, _ y: Double, _ z: Double, _ w: Double) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z), w: SCNFloat(w))
	}

	public init(_ x: Int, _ y: Int, _ z: Int, _ w: Int) {
		self.init(x: SCNFloat(x), y: SCNFloat(y), z: SCNFloat(z), w: SCNFloat(w))
	}

	public init(_ v: SIMD4<Float>) {
		self.init(x: SCNFloat(v.x), y: SCNFloat(v.y), z: SCNFloat(v.z), w: SCNFloat(v.w))
	}

	public init(_ v: SIMD4<Double>) {
		self.init(x: SCNFloat(v.x), y: SCNFloat(v.y), z: SCNFloat(v.z), w: SCNFloat(v.w))
	}
}

extension SIMD4 where Scalar == Float {
	public init(_ v: SCNVector4) {
		self.init(Float(v.x), Float(v.y), Float(v.z), Float(v.w))
	}
}

extension SIMD4 where Scalar == Double {
	public init(_ v: SCNVector4) {
		self.init(Double(v.x), Double(v.y), Double(v.z), Double(v.w))
	}
}

// MARK: - CATransform3D and the simd matrices
//
// Both are column-major: CATransform3D's mIJ is row I, column J, so column I is (m[I]1, m[I]2, m[I]3, m[I]4).

extension CATransform3D {
	public init(_ m: simd_float4x4) {
		self.init(
			m11: CGFloat(m.columns.0.x), m12: CGFloat(m.columns.0.y),
			m13: CGFloat(m.columns.0.z), m14: CGFloat(m.columns.0.w),
			m21: CGFloat(m.columns.1.x), m22: CGFloat(m.columns.1.y),
			m23: CGFloat(m.columns.1.z), m24: CGFloat(m.columns.1.w),
			m31: CGFloat(m.columns.2.x), m32: CGFloat(m.columns.2.y),
			m33: CGFloat(m.columns.2.z), m34: CGFloat(m.columns.2.w),
			m41: CGFloat(m.columns.3.x), m42: CGFloat(m.columns.3.y),
			m43: CGFloat(m.columns.3.z), m44: CGFloat(m.columns.3.w))
	}

	public init(_ m: simd_double4x4) {
		self.init(
			m11: CGFloat(m.columns.0.x), m12: CGFloat(m.columns.0.y),
			m13: CGFloat(m.columns.0.z), m14: CGFloat(m.columns.0.w),
			m21: CGFloat(m.columns.1.x), m22: CGFloat(m.columns.1.y),
			m23: CGFloat(m.columns.1.z), m24: CGFloat(m.columns.1.w),
			m31: CGFloat(m.columns.2.x), m32: CGFloat(m.columns.2.y),
			m33: CGFloat(m.columns.2.z), m34: CGFloat(m.columns.2.w),
			m41: CGFloat(m.columns.3.x), m42: CGFloat(m.columns.3.y),
			m43: CGFloat(m.columns.3.z), m44: CGFloat(m.columns.3.w))
	}
}

extension simd_float4x4 {
	public init(_ t: CATransform3D) {
		self.init(columns: (
			SIMD4<Float>(Float(t.m11), Float(t.m12), Float(t.m13), Float(t.m14)),
			SIMD4<Float>(Float(t.m21), Float(t.m22), Float(t.m23), Float(t.m24)),
			SIMD4<Float>(Float(t.m31), Float(t.m32), Float(t.m33), Float(t.m34)),
			SIMD4<Float>(Float(t.m41), Float(t.m42), Float(t.m43), Float(t.m44))))
	}
}

extension simd_double4x4 {
	public init(_ t: CATransform3D) {
		self.init(columns: (
			SIMD4<Double>(Double(t.m11), Double(t.m12), Double(t.m13), Double(t.m14)),
			SIMD4<Double>(Double(t.m21), Double(t.m22), Double(t.m23), Double(t.m24)),
			SIMD4<Double>(Double(t.m31), Double(t.m32), Double(t.m33), Double(t.m34)),
			SIMD4<Double>(Double(t.m41), Double(t.m42), Double(t.m43), Double(t.m44))))
	}
}

// MARK: - SCNBoundingVolume

extension SCNBoundingVolume {
	/// The minimum and maximum corners of the object's bounding box, in its local coordinate space.
	///
	/// The property cannot report failure, so an object without a bounding box reads as two zero vectors, the same
	/// as on macOS.
	public var boundingBox: (min: SCNVector3, max: SCNVector3) {
		get {
			var minimum = SCNVector3(x: 0, y: 0, z: 0)
			var maximum = SCNVector3(x: 0, y: 0, z: 0)
			_ = __getBoundingBoxMin(&minimum, max: &maximum)
			return (minimum, maximum)
		}
		set {
			var minimum = newValue.min
			var maximum = newValue.max
			__setBoundingBoxMin(&minimum, max: &maximum)
		}
	}

	/// The centre and radius of the object's bounding sphere, in its local coordinate space.
	public var boundingSphere: (center: SCNVector3, radius: Float) {
		var centre = SCNVector3(x: 0, y: 0, z: 0)
		var radius: CGFloat = 0
		_ = __getBoundingSphereCenter(&centre, radius: &radius)
		return (centre, Float(radius))
	}
}

// MARK: - SCNGeometrySource, SCNGeometryElement

extension SCNGeometrySource {
	@nonobjc public convenience init(vertices: [SCNVector3]) {
		self.init(__vertices: vertices, count: vertices.count)
	}

	@nonobjc public convenience init(normals: [SCNVector3]) {
		self.init(__normals: normals, count: normals.count)
	}

	@nonobjc public convenience init(textureCoordinates: [CGPoint]) {
		self.init(__textureCoordinates: textureCoordinates, count: textureCoordinates.count)
	}
}

extension SCNGeometryElement {
	/// Indices of triangles, strips, lines or points; `.polygon` is not supported (it needs per-polygon vertex counts).
	public convenience init<IndexType: FixedWidthInteger>(indices: [IndexType], primitiveType: SCNGeometryPrimitiveType) {
		let indexCount = indices.count
		let primitiveCount: Int
		switch primitiveType {
		case .triangles: primitiveCount = indexCount / 3
		case .triangleStrip: primitiveCount = indexCount - 2
		case .line: primitiveCount = indexCount / 2
		case .point: primitiveCount = indexCount
		case .polygon:
			preconditionFailure("SCNGeometryElement(indices:primitiveType:) does not support .polygon")
		@unknown default:
			fatalError("unknown SCNGeometryPrimitiveType")
		}
		let data = indices.withUnsafeBufferPointer { Data(buffer: $0) }
		self.init(data: data, primitiveType: primitiveType, primitiveCount: primitiveCount,
		          bytesPerIndex: MemoryLayout<IndexType>.stride)
	}
}

// MARK: - NSValue bridging

// SceneKit boxes SCNVector3 and SCNVector4 in NSValue by converting them to a CGRect (Apple's swift-5.2 SceneKit overlay,
// SceneKit.swift.gyb, which bridges through -[NSValue valueWithSCNVector3:] and reads back any NSValue of that
// objCType). Darling's NSValue has no SceneKit category, so the overlay does the conversion itself. Observed on macOS 26.1
// (black-box, +valueWithSCNVector3:/+valueWithSCNVector4:): the objCType is CGRect's, x and y are the origin, z the width
// and w the height; an SCNVector3 leaves the height 0.
private let rectObjCType = String(cString: NSValue(rect: .zero).objCType)

private func rect(_ value: NSValue) -> CGRect? {
	return String(cString: value.objCType) == rectObjCType ? value.rectValue : nil
}

extension SCNVector3: _ObjectiveCBridgeable {
	public func _bridgeToObjectiveC() -> NSValue {
		return NSValue(rect: CGRect(x: x, y: y, width: z, height: 0))
	}

	public static func _forceBridgeFromObjectiveC(_ source: NSValue, result: inout SCNVector3?) {
		guard _conditionallyBridgeFromObjectiveC(source, result: &result) else {
			fatalError("NSValue of type \(String(cString: source.objCType)) is not an SCNVector3")
		}
	}

	public static func _conditionallyBridgeFromObjectiveC(_ source: NSValue, result: inout SCNVector3?) -> Bool {
		result = rect(source).map { SCNVector3(x: $0.origin.x, y: $0.origin.y, z: $0.size.width) }
		return result != nil
	}

	public static func _unconditionallyBridgeFromObjectiveC(_ source: NSValue?) -> SCNVector3 {
		var result: SCNVector3?
		_forceBridgeFromObjectiveC(source!, result: &result)
		return result!
	}
}

extension SCNVector4: _ObjectiveCBridgeable {
	public func _bridgeToObjectiveC() -> NSValue {
		return NSValue(rect: CGRect(x: x, y: y, width: z, height: w))
	}

	public static func _forceBridgeFromObjectiveC(_ source: NSValue, result: inout SCNVector4?) {
		guard _conditionallyBridgeFromObjectiveC(source, result: &result) else {
			fatalError("NSValue of type \(String(cString: source.objCType)) is not an SCNVector4")
		}
	}

	public static func _conditionallyBridgeFromObjectiveC(_ source: NSValue, result: inout SCNVector4?) -> Bool {
		result = rect(source).map { SCNVector4(x: $0.origin.x, y: $0.origin.y, z: $0.size.width, w: $0.size.height) }
		return result != nil
	}

	public static func _unconditionallyBridgeFromObjectiveC(_ source: NSValue?) -> SCNVector4 {
		var result: SCNVector4?
		_forceBridgeFromObjectiveC(source!, result: &result)
		return result!
	}
}

// MARK: - SCNSceneSource

extension SCNSceneSource {
	// Traps if the entry is not a T, as SceneKit's does. Darling's SCNSceneSource is a class stub: until it implements
	// -entryWithIdentifier:withClass:, the call logs "Stub called" and this returns nil.
	public func entryWithIdentifier<T: AnyObject>(_ uid: String, withClass entryClass: T.Type) -> T? {
		return __entry(withIdentifier: uid, with: entryClass) as! T?
	}
}
