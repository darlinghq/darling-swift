// SPDX-License-Identifier: Apache-2.0
//
// The C value types of the Spatial framework as the Swift overlay sees them: the structs, their Swift names and
// layouts, so the overlay's symbols mangle like the SDK's. Written from the SDK's Swift interface and Apple's
// public documentation; it declares types only (the geometry is implemented in Spatial.swift).
#ifndef DARLING_SPATIAL_TYPES_H
#define DARLING_SPATIAL_TYPES_H

#include <stdint.h>
#include <math.h>
#include <stdbool.h>
#include <simd/simd.h>

#define SP_SWIFT_NAME(n) __attribute__((swift_name(n)))
#define SP_SWIFT_PRIVATE __attribute__((swift_private))

// Axis3D: a set of axes (X = 1, Y = 2, Z = 4).
typedef enum : uint32_t {
    SPAxisMaskX = 1,
    SPAxisMaskY = 2,
    SPAxisMaskZ = 4,
} SPAxis SP_SWIFT_NAME("Axis3D");

// EulerAngles.Order (the Swift side names the cases).
typedef enum : int32_t {
    SPEulerAngleOrderXYZ = 1,
    SPEulerAngleOrderZXY = 2,
} SPEulerAngleOrder SP_SWIFT_PRIVATE;

#define SP_DEFINE_TYPES(SCALAR, V3, QUAT, SUFFIX, M43, M44, SFX)                                                    \
    typedef struct { SCALAR radians; } SPAngle##SFX SP_SWIFT_NAME("Angle2D" SUFFIX);                                \
    typedef struct { union { V3 vector; struct { SCALAR x, y, z; }; }; } SPPoint3D##SFX SP_SWIFT_NAME("Point3D" SUFFIX);      \
    typedef struct { union { V3 vector; struct { SCALAR x, y, z; }; }; } SPVector3D##SFX SP_SWIFT_NAME("Vector3D" SUFFIX);   \
    typedef struct { union { V3 vector; struct { SCALAR width, height, depth; }; }; } SPSize3D##SFX SP_SWIFT_NAME("Size3D" SUFFIX); \
    typedef struct { union { V3 vector; struct { SCALAR __x, __y, __z; }; }; } SPRotationAxis3D##SFX SP_SWIFT_NAME("RotationAxis3D" SUFFIX); \
    typedef struct { QUAT quaternion; } SPRotation3D##SFX SP_SWIFT_NAME("Rotation3D" SUFFIX);                         \
    typedef struct { SPPoint3D##SFX origin; SPSize3D##SFX size; } SPRect3D##SFX SP_SWIFT_NAME("Rect3D" SUFFIX);       \
    typedef struct { SPPoint3D##SFX position; SPRotation3D##SFX rotation; } SPPose3D##SFX SP_SWIFT_NAME("Pose3D" SUFFIX); \
    typedef struct { SPPoint3D##SFX position; SPRotation3D##SFX rotation; SCALAR scale; } SPScaledPose3D##SFX SP_SWIFT_NAME("ScaledPose3D" SUFFIX); \
    typedef struct { SPPoint3D##SFX origin; SPVector3D##SFX direction; } SPRay3D##SFX SP_SWIFT_NAME("Ray3D" SUFFIX);  \
    typedef struct { SCALAR radius; SPAngle##SFX inclination; SPAngle##SFX azimuth; } SPSphericalCoordinates3D##SFX SP_SWIFT_NAME("SphericalCoordinates3D" SUFFIX); \
    typedef struct { V3 angles; SPEulerAngleOrder order; } SPEulerAngles##SFX SP_SWIFT_NAME("EulerAngles" SUFFIX);   \
    typedef struct { M43 matrix; } SPAffineTransform3D##SFX SP_SWIFT_NAME("AffineTransform3D" SUFFIX);               \
    typedef struct { M44 matrix; } SPProjectiveTransform3D##SFX SP_SWIFT_NAME("ProjectiveTransform3D" SUFFIX);

SP_DEFINE_TYPES(double, simd_double3, simd_quatd, "", simd_double4x3, simd_double4x4, )
SP_DEFINE_TYPES(float, simd_float3, simd_quatf, "Float", simd_float4x3, simd_float4x4, Float)

// Static values and predicates the SDK's C header gives the primitive types (they are protocol requirements of the
// Swift side: zero, infinity, isZero, isFinite, isNaN).
#define SP_ZERO3(V3) ((V3){0, 0, 0})
#define SP_DEFINE_PRIMITIVES(SCALAR, V3, V4, SUFFIX, SFX)                                                                  \
    static inline SPPoint3D##SFX SPPoint3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Point3D" SUFFIX ".zero()");         \
    static inline SPPoint3D##SFX SPPoint3D##SFX##GetZero(void) { SPPoint3D##SFX r; r.vector = SP_ZERO3(V3); return r; } \
    static inline SPPoint3D##SFX SPPoint3D##SFX##GetInfinity(void) SP_SWIFT_NAME("getter:Point3D" SUFFIX ".infinity()"); \
    static inline SPPoint3D##SFX SPPoint3D##SFX##GetInfinity(void) { SPPoint3D##SFX r; r.vector = (V3){INFINITY, INFINITY, INFINITY}; return r; } \
    static inline bool SPPoint3D##SFX##IsZero(SPPoint3D##SFX v) SP_SWIFT_NAME("getter:Point3D" SUFFIX ".isZero(self:)"); \
    static inline bool SPPoint3D##SFX##IsZero(SPPoint3D##SFX v) { return v.x == 0 && v.y == 0 && v.z == 0; }            \
    static inline bool SPPoint3D##SFX##IsFinite(SPPoint3D##SFX v) SP_SWIFT_NAME("getter:Point3D" SUFFIX ".isFinite(self:)"); \
    static inline bool SPPoint3D##SFX##IsFinite(SPPoint3D##SFX v) { return isfinite(v.x) && isfinite(v.y) && isfinite(v.z); } \
    static inline bool SPPoint3D##SFX##IsNaN(SPPoint3D##SFX v) SP_SWIFT_NAME("getter:Point3D" SUFFIX ".isNaN(self:)");   \
    static inline bool SPPoint3D##SFX##IsNaN(SPPoint3D##SFX v) { return isnan(v.x) || isnan(v.y) || isnan(v.z); }       \
    static inline SPVector3D##SFX SPVector3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Vector3D" SUFFIX ".zero()");     \
    static inline SPVector3D##SFX SPVector3D##SFX##GetZero(void) { SPVector3D##SFX r; r.vector = SP_ZERO3(V3); return r; } \
    static inline SPVector3D##SFX SPVector3D##SFX##GetInfinity(void) SP_SWIFT_NAME("getter:Vector3D" SUFFIX ".infinity()"); \
    static inline SPVector3D##SFX SPVector3D##SFX##GetInfinity(void) { SPVector3D##SFX r; r.vector = (V3){INFINITY, INFINITY, INFINITY}; return r; } \
    static inline bool SPVector3D##SFX##IsZero(SPVector3D##SFX v) SP_SWIFT_NAME("getter:Vector3D" SUFFIX ".isZero(self:)"); \
    static inline bool SPVector3D##SFX##IsZero(SPVector3D##SFX v) { return v.x == 0 && v.y == 0 && v.z == 0; }          \
    static inline bool SPVector3D##SFX##IsFinite(SPVector3D##SFX v) SP_SWIFT_NAME("getter:Vector3D" SUFFIX ".isFinite(self:)"); \
    static inline bool SPVector3D##SFX##IsFinite(SPVector3D##SFX v) { return isfinite(v.x) && isfinite(v.y) && isfinite(v.z); } \
    static inline bool SPVector3D##SFX##IsNaN(SPVector3D##SFX v) SP_SWIFT_NAME("getter:Vector3D" SUFFIX ".isNaN(self:)"); \
    static inline bool SPVector3D##SFX##IsNaN(SPVector3D##SFX v) { return isnan(v.x) || isnan(v.y) || isnan(v.z); }    \
    static inline SPSize3D##SFX SPSize3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Size3D" SUFFIX ".zero()");           \
    static inline SPSize3D##SFX SPSize3D##SFX##GetZero(void) { SPSize3D##SFX r; r.vector = SP_ZERO3(V3); return r; }    \
    static inline SPSize3D##SFX SPSize3D##SFX##GetInfinity(void) SP_SWIFT_NAME("getter:Size3D" SUFFIX ".infinity()");   \
    static inline SPSize3D##SFX SPSize3D##SFX##GetInfinity(void) { SPSize3D##SFX r; r.vector = (V3){INFINITY, INFINITY, INFINITY}; return r; } \
    static inline bool SPSize3D##SFX##IsZero(SPSize3D##SFX v) SP_SWIFT_NAME("getter:Size3D" SUFFIX ".isZero(self:)");   \
    static inline bool SPSize3D##SFX##IsZero(SPSize3D##SFX v) { return v.width == 0 && v.height == 0 && v.depth == 0; } \
    static inline bool SPSize3D##SFX##IsFinite(SPSize3D##SFX v) SP_SWIFT_NAME("getter:Size3D" SUFFIX ".isFinite(self:)"); \
    static inline bool SPSize3D##SFX##IsFinite(SPSize3D##SFX v) { return isfinite(v.width) && isfinite(v.height) && isfinite(v.depth); } \
    static inline bool SPSize3D##SFX##IsNaN(SPSize3D##SFX v) SP_SWIFT_NAME("getter:Size3D" SUFFIX ".isNaN(self:)");     \
    static inline bool SPSize3D##SFX##IsNaN(SPSize3D##SFX v) { return isnan(v.width) || isnan(v.height) || isnan(v.depth); } \
    static inline SPRect3D##SFX SPRect3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Rect3D" SUFFIX ".zero()");           \
    static inline SPRect3D##SFX SPRect3D##SFX##GetZero(void) { SPRect3D##SFX r; r.origin = SPPoint3D##SFX##GetZero(); r.size = SPSize3D##SFX##GetZero(); return r; } \
    static inline SPRect3D##SFX SPRect3D##SFX##GetInfinity(void) SP_SWIFT_NAME("getter:Rect3D" SUFFIX ".infinity()");   \
    static inline SPRect3D##SFX SPRect3D##SFX##GetInfinity(void) { SPRect3D##SFX r; r.origin = SPPoint3D##SFX##GetInfinity(); r.size = SPSize3D##SFX##GetInfinity(); return r; } \
    static inline bool SPRect3D##SFX##IsZero(SPRect3D##SFX v) SP_SWIFT_NAME("getter:Rect3D" SUFFIX ".isZero(self:)");   \
    static inline bool SPRect3D##SFX##IsZero(SPRect3D##SFX v) { return SPPoint3D##SFX##IsZero(v.origin) && SPSize3D##SFX##IsZero(v.size); } \
    static inline bool SPRect3D##SFX##IsFinite(SPRect3D##SFX v) SP_SWIFT_NAME("getter:Rect3D" SUFFIX ".isFinite(self:)"); \
    static inline bool SPRect3D##SFX##IsFinite(SPRect3D##SFX v) { return SPPoint3D##SFX##IsFinite(v.origin) && SPSize3D##SFX##IsFinite(v.size); } \
    static inline bool SPRect3D##SFX##IsNaN(SPRect3D##SFX v) SP_SWIFT_NAME("getter:Rect3D" SUFFIX ".isNaN(self:)");     \
    static inline bool SPRect3D##SFX##IsNaN(SPRect3D##SFX v) { return SPPoint3D##SFX##IsNaN(v.origin) || SPSize3D##SFX##IsNaN(v.size); } \
    static inline SPRay3D##SFX SPRay3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Ray3D" SUFFIX ".zero()");              \
    static inline SPRay3D##SFX SPRay3D##SFX##GetZero(void) { SPRay3D##SFX r; r.origin = SPPoint3D##SFX##GetZero(); r.direction = SPVector3D##SFX##GetZero(); return r; } \
    static inline SPRay3D##SFX SPRay3D##SFX##GetInfinity(void) SP_SWIFT_NAME("getter:Ray3D" SUFFIX ".infinity()");     \
    static inline SPRay3D##SFX SPRay3D##SFX##GetInfinity(void) { SPRay3D##SFX r; r.origin = SPPoint3D##SFX##GetInfinity(); r.direction = SPVector3D##SFX##GetInfinity(); return r; } \
    static inline SPRotation3D##SFX SPRotation3D##SFX##GetZero(void) SP_SWIFT_NAME("getter:Rotation3D" SUFFIX ".zero()"); \
    static inline SPRotation3D##SFX SPRotation3D##SFX##GetZero(void) { SPRotation3D##SFX r; r.quaternion.vector = (V4){0, 0, 0, 1}; return r; }

SP_DEFINE_PRIMITIVES(double, simd_double3, simd_double4, "", )
SP_DEFINE_PRIMITIVES(float, simd_float3, simd_float4, "Float", Float)

// Rotation3D.identity.
#define SP_DEFINE_MORE(SFX, SUFFIX)                                                                                    \
    static inline SPRotation3D##SFX SPRotation3D##SFX##GetIdentity(void) SP_SWIFT_NAME("getter:Rotation3D" SUFFIX ".identity()"); \
    static inline SPRotation3D##SFX SPRotation3D##SFX##GetIdentity(void) { return SPRotation3D##SFX##GetZero(); }
SP_DEFINE_MORE(, "")
SP_DEFINE_MORE(Float, "Float")

// Rect3DFloat.isNull (zero size and a non-finite origin, StructuresFloat.h:785). The Double Rect3D has no isNull.
static inline bool SPRect3DFloatGetIsNull(SPRect3DFloat r) SP_SWIFT_NAME("getter:Rect3DFloat.isNull(self:)");
static inline bool SPRect3DFloatGetIsNull(SPRect3DFloat r) { return SPSize3DFloatIsZero(r.size) && !SPPoint3DFloatIsFinite(r.origin); }

// Double-only members the SDK header provides to Swift: Angle2D.degrees and Rotation3D(angle:axis:).
static inline double SPAngleGetDegrees(SPAngle a) SP_SWIFT_NAME("getter:Angle2D.degrees(self:)");
static inline double SPAngleGetDegrees(SPAngle a) { return a.radians * 180.0 / M_PI; }
static inline SPRotation3D SPRotation3DMakeWithAngleAxis(SPAngle angle, SPRotationAxis3D axis) SP_SWIFT_NAME("Rotation3D.init(angle:axis:)");
static inline SPRotation3D SPRotation3DMakeWithAngleAxis(SPAngle angle, SPRotationAxis3D axis) {
    SPRotation3D r; r.quaternion = simd_quaternion(angle.radians, simd_normalize(axis.vector)); return r;
}

#endif
