// SPDX-License-Identifier: Apache-2.0
// Clang side of the VideoToolbox overlay, written for Darling from the public macOS 26 SDK headers
// (VTFrameProcessor*.h, VTRAWProcessingSession.h, VTHDRPerFrameMetadataGenerationSession.h,
// VTMotionEstimationSession.h, VTUtilities.h). Not Apple code. Darling's own C headers provide the session APIs; the
// declarations below replace Darling's Objective-C frame processor headers so that Swift sees the SDK's names
// (NS_REFINED_FOR_SWIFT members, nested enums). Functions Darling does not export are not declared: the overlay looks
// them up at run time.

#ifndef DARLING_VIDEOTOOLBOX_OVERLAY_H
#define DARLING_VIDEOTOOLBOX_OVERLAY_H

// Darling's umbrella header and its Objective-C frame processor headers would redeclare the classes below.
#define _VideoToolbox_H_
#define _VTFRAMEPROCESSOR_H_
#define _VTFRAMEPROCESSORCONFIGURATION_H_
#define _VTFRAMEPROCESSORPARAMETERS_H_
#define _VTFRAMEPROCESSORFRAME_H_
#define _VTFRAMEPROCESSOR_TEMPORALNOISEFILTER_H_

#include <VideoToolbox/VTBase.h>
#include <VideoToolbox/VTErrors.h>
#include <VideoToolbox/VTSession.h>
#include <VideoToolbox/VTCompressionProperties.h>
#include <VideoToolbox/VTDecompressionProperties.h>
#include <VideoToolbox/VTDecompressionSession.h>
#include <VideoToolbox/VTCompressionSession.h>
#include <VideoToolbox/VTPixelTransferSession.h>
#include <VideoToolbox/VTPixelRotationProperties.h>
#include <VideoToolbox/VTPixelRotationSession.h>
#include <VideoToolbox/VTPixelTransferProperties.h>
#include <VideoToolbox/VTVideoEncoderList.h>

typedef CFStringRef VTExtensionPropertiesKey CF_TYPED_ENUM;

typedef struct CF_BRIDGED_TYPE(id) OpaqueVTRAWProcessingSession *VTRAWProcessingSessionRef;

#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <VideoToolbox/VTFrameProcessorErrors.h>

@interface VTFrameProcessorFrame : NSObject
- (nullable instancetype)initWithBuffer:(nonnull CVPixelBufferRef)buffer presentationTimeStamp:(CMTime)presentationTimeStamp;
- (nonnull instancetype)init NS_UNAVAILABLE;
+ (nonnull instancetype)new NS_UNAVAILABLE;
@property (nonatomic, readonly, nonnull) CVPixelBufferRef buffer;
@property (nonatomic, readonly) CMTime presentationTimeStamp;
@end

@interface VTFrameProcessorOpticalFlow : NSObject
- (nullable instancetype)initWithForwardFlow:(nonnull CVPixelBufferRef)forwardFlow
	backwardFlow:(nonnull CVPixelBufferRef)backwardFlow;
- (nonnull instancetype)init NS_UNAVAILABLE;
+ (nonnull instancetype)new NS_UNAVAILABLE;
@property (nonatomic, readonly, nonnull) CVPixelBufferRef forwardFlow;
@property (nonatomic, readonly, nonnull) CVPixelBufferRef backwardFlow;
@end

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_SENDABLE
@protocol VTFrameProcessorConfiguration <NSObject>
@required
@property (class, nonatomic, readonly, getter=isSupported) BOOL supported;
@property (nonatomic, readonly) NSArray<NSNumber *> *frameSupportedPixelFormats NS_REFINED_FOR_SWIFT;
@property (nonatomic, readonly) NSDictionary<NSString *, id> *sourcePixelBufferAttributes;
@property (nonatomic, readonly) NSDictionary<NSString *, id> *destinationPixelBufferAttributes;
@optional
@property (nonatomic, readonly) NSInteger nextFrameCount NS_REFINED_FOR_SWIFT;
@property (nonatomic, readonly) NSInteger previousFrameCount NS_REFINED_FOR_SWIFT;
@property (class, nonatomic, readonly) CMVideoDimensions maximumDimensions NS_REFINED_FOR_SWIFT;
@property (class, nonatomic, readonly) CMVideoDimensions minimumDimensions NS_REFINED_FOR_SWIFT;
@end

@protocol VTFrameProcessorParameters <NSObject>
@required
@property (nonatomic, readonly) VTFrameProcessorFrame *sourceFrame;
@optional
@property (nonatomic, readonly) VTFrameProcessorFrame *destinationFrame NS_REFINED_FOR_SWIFT;
@property (nonatomic, readonly) NSArray<VTFrameProcessorFrame *> *destinationFrames NS_REFINED_FOR_SWIFT;
@end

@interface VTFrameProcessor : NSObject
- (instancetype)init;
- (BOOL)startSessionWithConfiguration:(id<VTFrameProcessorConfiguration>)configuration
	error:(NSError *_Nullable *_Nullable)error NS_SWIFT_NAME(startSession(configuration:));
- (void)processWithParameters:(id<VTFrameProcessorParameters>)parameters
	completionHandler:(void (^)(id<VTFrameProcessorParameters>, NSError *_Nullable))completionHandler
	NS_SWIFT_NAME(process(parameters:completionHandler:));
- (void)processWithParameters:(id<VTFrameProcessorParameters>)parameters
	frameOutputHandler:(void (^)(id<VTFrameProcessorParameters>, CMTime, BOOL, NSError *_Nullable))frameOutputHandler
	NS_REFINED_FOR_SWIFT;
- (void)endSession;
@end

NS_SWIFT_SENDABLE
@interface VTTemporalNoiseFilterConfiguration : NSObject <VTFrameProcessorConfiguration>
- (nullable instancetype)initWithFrameWidth:(NSInteger)frameWidth frameHeight:(NSInteger)frameHeight
	sourcePixelFormat:(OSType)sourcePixelFormat;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property (nonatomic, readonly) NSInteger frameWidth;
@property (nonatomic, readonly) NSInteger frameHeight;
@property (class, nonatomic, readonly) NSArray<NSNumber *> *supportedSourcePixelFormats NS_REFINED_FOR_SWIFT;
@end

@interface VTTemporalNoiseFilterParameters : NSObject <VTFrameProcessorParameters>
- (nullable instancetype)initWithSourceFrame:(VTFrameProcessorFrame *)sourceFrame
	nextFrames:(NSArray<VTFrameProcessorFrame *> *)nextFrames
	previousFrames:(NSArray<VTFrameProcessorFrame *> *)previousFrames
	destinationFrame:(VTFrameProcessorFrame *)destinationFrame
	filterStrength:(float)filterStrength
	hasDiscontinuity:(Boolean)hasDiscontinuity;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property (nonatomic) float filterStrength;
@property (nonatomic) BOOL hasDiscontinuity;
@end

NS_SWIFT_SENDABLE
@interface VTFrameRateConversionConfiguration : NSObject <VTFrameProcessorConfiguration>
@end

// A plain C enum: macOS mangles this type as a struct (So...SubmissionModeV), not as an NS_ENUM enum.
enum NS_SWIFT_NAME(VTFrameRateConversionParameters.SubmissionMode) VTFrameRateConversionParametersSubmissionMode
	: NSInteger {
	VTFrameRateConversionParametersSubmissionModeRandom = 1,
	VTFrameRateConversionParametersSubmissionModeSequential = 2,
	VTFrameRateConversionParametersSubmissionModeSequentialReferencesUnchanged = 3,
};
typedef enum VTFrameRateConversionParametersSubmissionMode VTFrameRateConversionParametersSubmissionMode;

@interface VTFrameRateConversionParameters : NSObject <VTFrameProcessorParameters>
- (nullable instancetype)initWithSourceFrame:(VTFrameProcessorFrame *)sourceFrame
	nextFrame:(VTFrameProcessorFrame *)nextFrame
	opticalFlow:(VTFrameProcessorOpticalFlow *_Nullable)opticalFlow
	interpolationPhase:(NSArray<NSNumber *> *)interpolationPhase
	submissionMode:(VTFrameRateConversionParametersSubmissionMode)submissionMode
	destinationFrames:(NSArray<VTFrameProcessorFrame *> *)destinationFrames NS_REFINED_FOR_SWIFT;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property (nonatomic, readonly) NSArray<NSNumber *> *interpolationPhase NS_REFINED_FOR_SWIFT;
@end

NS_SWIFT_SENDABLE
@interface VTOpticalFlowConfiguration : NSObject <VTFrameProcessorConfiguration>
@end

NS_SWIFT_SENDABLE
@interface VTMotionBlurConfiguration : NSObject <VTFrameProcessorConfiguration>
@end

NS_SWIFT_SENDABLE
@interface VTLowLatencyFrameInterpolationConfiguration : NSObject <VTFrameProcessorConfiguration>
@end

@interface VTLowLatencyFrameInterpolationParameters : NSObject <VTFrameProcessorParameters>
- (nullable instancetype)initWithSourceFrame:(VTFrameProcessorFrame *)sourceFrame
	previousFrame:(VTFrameProcessorFrame *)previousFrame
	interpolationPhase:(NSArray<NSNumber *> *)interpolationPhase
	destinationFrames:(NSArray<VTFrameProcessorFrame *> *)destinationFrames NS_REFINED_FOR_SWIFT;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;
@property (nonatomic, readonly) NSArray<NSNumber *> *interpolationPhase NS_REFINED_FOR_SWIFT;
@end

NS_SWIFT_SENDABLE
@interface VTSuperResolutionScalerConfiguration : NSObject <VTFrameProcessorConfiguration>
@property (class, nonatomic, readonly) NSArray<NSNumber *> *supportedScaleFactors NS_REFINED_FOR_SWIFT;
@end

NS_SWIFT_SENDABLE
@interface VTLowLatencySuperResolutionScalerConfiguration : NSObject <VTFrameProcessorConfiguration>
+ (NSArray<NSNumber *> *)supportedScaleFactorsForFrameWidth:(NSInteger)frameWidth frameHeight:(NSInteger)frameHeight
	NS_REFINED_FOR_SWIFT;
@end

NS_ASSUME_NONNULL_END

#endif // __OBJC__

#endif
