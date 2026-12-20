// Declarations the SceneKit Swift overlay needs, written for Darling from SceneKit's, QuartzCore's and simd's public
// API documentation. Darling's SceneKit headers are a reverse-engineered dump of the framework's internal classes:
// they declare neither SCNVector3/SCNVector4 nor the SCNBoundingVolume methods, and Darling's SDK ships no QuartzCore
// or simd module, so the overlay imports these instead.
//
// Tag naming is load-bearing. A named tag (`struct SCNVector3`) is imported as a Swift struct and mangles
// `So10SCNVector3V`; a typedef of an anonymous struct mangles as a typealias, `So13simd_float4x4a`. Both forms appear
// in the symbols apps built against the macOS SDK import, so each type here uses the form Apple's headers use.
#ifndef DARLING_SCENEKIT_SHIMS_H
#define DARLING_SCENEKIT_SHIMS_H

#import <Foundation/Foundation.h>

// MARK: - simd (simd/vector_types.h, simd/matrix_types.h)

typedef float simd_float1;
typedef double simd_double1;
typedef simd_float1 simd_float4 __attribute__((ext_vector_type(4)));
typedef simd_double1 simd_double4 __attribute__((ext_vector_type(4)));

typedef struct { simd_float4 columns[4]; } simd_float4x4;
typedef struct { simd_double4 columns[4]; } simd_double4x4;

// MARK: - QuartzCore (QuartzCore/CATransform3D.h)

struct CATransform3D {
	CGFloat m11, m12, m13, m14;
	CGFloat m21, m22, m23, m24;
	CGFloat m31, m32, m33, m34;
	CGFloat m41, m42, m43, m44;
};
typedef struct CATransform3D CATransform3D;

// MARK: - SceneKit (SceneKit/SceneKitTypes.h)

typedef CGFloat SCNFloat;

typedef struct SCNVector3 {
	SCNFloat x, y, z;
} SCNVector3;

typedef struct SCNVector4 {
	SCNFloat x, y, z, w;
} SCNVector4;

typedef NS_ENUM(NSInteger, SCNGeometryPrimitiveType) {
	SCNGeometryPrimitiveTypeTriangles = 0,
	SCNGeometryPrimitiveTypeTriangleStrip = 1,
	SCNGeometryPrimitiveTypeLine = 2,
	SCNGeometryPrimitiveTypePoint = 3,
	SCNGeometryPrimitiveTypePolygon = 4,
};

// SceneKit.apinotes marks the three buffer factories SwiftPrivate: Swift sees them as init(__vertices:count:) and so on,
// and the overlay's init(vertices:), init(normals:) and init(textureCoordinates:) call them.
@interface SCNGeometrySource : NSObject
+ (instancetype)geometrySourceWithVertices:(const SCNVector3 *)vertices count:(NSInteger)count
	NS_SWIFT_NAME(init(__vertices:count:));
+ (instancetype)geometrySourceWithNormals:(const SCNVector3 *)normals count:(NSInteger)count
	NS_SWIFT_NAME(init(__normals:count:));
+ (instancetype)geometrySourceWithTextureCoordinates:(const CGPoint *)texcoord count:(NSInteger)count
	NS_SWIFT_NAME(init(__textureCoordinates:count:));
@property (nonatomic, readonly) NSData *data;
@property (nonatomic, readonly) NSString *semantic;
@property (nonatomic, readonly) NSInteger vectorCount;
@property (nonatomic, readonly) BOOL floatComponents;
@property (nonatomic, readonly) NSInteger componentsPerVector;
@property (nonatomic, readonly) NSInteger bytesPerComponent;
@property (nonatomic, readonly) NSInteger dataOffset;
@property (nonatomic, readonly) NSInteger dataStride;
@end

extern NSString * const SCNGeometrySourceSemanticVertex;
extern NSString * const SCNGeometrySourceSemanticNormal;
extern NSString * const SCNGeometrySourceSemanticTexcoord;

@interface SCNGeometryElement : NSObject
+ (instancetype)geometryElementWithData:(nullable NSData *)data
	primitiveType:(SCNGeometryPrimitiveType)primitiveType
	primitiveCount:(NSInteger)primitiveCount
	bytesPerIndex:(NSInteger)bytesPerIndex
	NS_SWIFT_NAME(init(data:primitiveType:primitiveCount:bytesPerIndex:));
@property (nonatomic, readonly) NSData *data;
@property (nonatomic, readonly) SCNGeometryPrimitiveType primitiveType;
@property (nonatomic, readonly) NSInteger primitiveCount;
@property (nonatomic, readonly) NSInteger bytesPerIndex;
@end

// SceneKit.apinotes marks it SwiftPrivate; the overlay's generic entryWithIdentifier(_:withClass:) calls it.
@interface SCNSceneSource : NSObject
- (nullable id)entryWithIdentifier:(nonnull NSString *)uid withClass:(nonnull Class)entryClass
	NS_SWIFT_NAME(__entry(withIdentifier:withClass:));
@end

@protocol SCNBoundingVolume <NSObject>
- (BOOL)getBoundingBoxMin:(nullable SCNVector3 *)min max:(nullable SCNVector3 *)max;
- (BOOL)getBoundingSphereCenter:(nullable SCNVector3 *)center radius:(nullable CGFloat *)radius;
- (void)setBoundingBoxMin:(nullable SCNVector3 *)min max:(nullable SCNVector3 *)max;
@end

#endif
