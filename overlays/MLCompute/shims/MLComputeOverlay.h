// SPDX-License-Identifier: Apache-2.0
// Clang side of the MLCompute overlay, written for Darling from the public macOS 26 SDK headers (MLCTypes.h and the
// MLCTensor, MLCTensorDescriptor, MLCGraph, layer and descriptor headers). Not Apple code. Darling has no MLCompute
// framework, so this declares only what the Swift overlay (MLCompute.swiftinterface) refers to: the enums it names,
// the completion handler type, and the classes with the NS_REFINED_FOR_SWIFT members it wraps. Every class and
// function is weak_import: the overlay loads without an MLCompute framework, and they resolve when one is loaded.

#ifndef DARLING_MLCOMPUTE_OVERLAY_H
#define DARLING_MLCOMPUTE_OVERLAY_H

#import <Foundation/Foundation.h>

#define MLC_OVERLAY_WEAK __attribute__((weak_import))

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(int32_t, MLCDataType) {
    MLCDataTypeInvalid NS_SWIFT_UNAVAILABLE("") = 0,
    MLCDataTypeFloat32 = 1,
    MLCDataTypeFloat16 = 3,
    MLCDataTypeBoolean = 4,
    MLCDataTypeInt64 = 5,
    MLCDataTypeInt32 = 7,
    MLCDataTypeInt8 = 8,
    MLCDataTypeUInt8 NS_SWIFT_NAME(uint8) = 9,
    MLCDataTypeCount NS_SWIFT_UNAVAILABLE(""),
};

typedef NS_ENUM(int32_t, MLCRandomInitializerType) {
    MLCRandomInitializerTypeInvalid NS_SWIFT_UNAVAILABLE("") = 0,
    MLCRandomInitializerTypeUniform = 1,
    MLCRandomInitializerTypeGlorotUniform = 2,
    MLCRandomInitializerTypeXavier = 3,
    MLCRandomInitializerTypeCount NS_SWIFT_UNAVAILABLE(""),
};

typedef NS_OPTIONS(uint64_t, MLCExecutionOptions) {
    MLCExecutionOptionsNone = 0x00,
    MLCExecutionOptionsSkipWritingInputDataToDevice = 0x01,
    MLCExecutionOptionsSynchronous = 0x02,
    MLCExecutionOptionsProfiling = 0x04,
    MLCExecutionOptionsForwardForInference = 0x08,
    MLCExecutionOptionsPerLayerProfiling = 0x10,
};

typedef NS_ENUM(int32_t, MLCConvolutionType) {
    MLCConvolutionTypeStandard = 0,
    MLCConvolutionTypeTransposed = 1,
    MLCConvolutionTypeDepthwise = 2,
};

typedef NS_ENUM(int32_t, MLCPaddingPolicy) {
    MLCPaddingPolicySame = 0,
    MLCPaddingPolicyValid = 1,
    MLCPaddingPolicyUsePaddingSize = 2,
} NS_REFINED_FOR_SWIFT;

typedef NS_ENUM(int32_t, MLCPoolingType) {
    MLCPoolingTypeMax = 1,
    MLCPoolingTypeAverage = 2,
    MLCPoolingTypeL2Norm = 3,
    MLCPoolingTypeCount NS_SWIFT_UNAVAILABLE(""),
} NS_REFINED_FOR_SWIFT;

typedef NS_ENUM(int32_t, MLCReductionType) {
    MLCReductionTypeNone = 0,
    MLCReductionTypeSum = 1,
    MLCReductionTypeMean = 2,
    MLCReductionTypeMax = 3,
    MLCReductionTypeMin = 4,
    MLCReductionTypeArgMax = 5,
    MLCReductionTypeArgMin = 6,
    MLCReductionTypeL1Norm = 7,
    MLCReductionTypeAny = 8,
    MLCReductionTypeAll = 9,
    MLCReductionTypeCount NS_SWIFT_UNAVAILABLE(""),
};

typedef NS_ENUM(int32_t, MLCSampleMode) {
    MLCSampleModeNearest = 0,
    MLCSampleModeLinear = 1,
};

MLC_OVERLAY_WEAK NSString *MLCPaddingPolicyDebugDescription(MLCPaddingPolicy paddingPolicy) NS_REFINED_FOR_SWIFT;
MLC_OVERLAY_WEAK NSString *MLCPoolingTypeDebugDescription(MLCPoolingType poolingType) NS_REFINED_FOR_SWIFT;

@class MLCTensor;

typedef void (^MLCGraphCompletionHandler)(MLCTensor *_Nullable resultTensor, NSError *_Nullable error,
                                          NSTimeInterval executionTime);

MLC_OVERLAY_WEAK
@interface MLCTensorData : NSObject
@end

MLC_OVERLAY_WEAK
@interface MLCTensor : NSObject
+ (instancetype)tensorWithShape:(NSArray<NSNumber *> *)shape NS_REFINED_FOR_SWIFT;
+ (instancetype)tensorWithShape:(NSArray<NSNumber *> *)shape
          randomInitializerType:(MLCRandomInitializerType)randomInitializerType NS_REFINED_FOR_SWIFT;
+ (instancetype)tensorWithShape:(NSArray<NSNumber *> *)shape dataType:(MLCDataType)dataType NS_REFINED_FOR_SWIFT;
+ (instancetype)tensorWithShape:(NSArray<NSNumber *> *)shape
                           data:(MLCTensorData *)data
                       dataType:(MLCDataType)dataType NS_REFINED_FOR_SWIFT;
+ (instancetype)tensorWithShape:(NSArray<NSNumber *> *)shape
                   fillWithData:(NSNumber *)fillData
                       dataType:(MLCDataType)dataType NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)tensorWithSequenceLengths:(NSArray<NSNumber *> *)sequenceLengths
                                   sortedSequences:(BOOL)sortedSequences
                               featureChannelCount:(NSUInteger)featureChannelCount
                                         batchSize:(NSUInteger)batchSize
                             randomInitializerType:(MLCRandomInitializerType)randomInitializerType
    NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)tensorWithSequenceLengths:(NSArray<NSNumber *> *)sequenceLengths
                                   sortedSequences:(BOOL)sortedSequences
                               featureChannelCount:(NSUInteger)featureChannelCount
                                         batchSize:(NSUInteger)batchSize
                                              data:(nullable MLCTensorData *)data NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCTensorDescriptor : NSObject
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *shape NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *stride NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable, copy) NSArray<NSNumber *> *sequenceLengths NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable, copy) NSArray<NSNumber *> *batchSizePerSequenceStep NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)descriptorWithShape:(NSArray<NSNumber *> *)shape
                                    dataType:(MLCDataType)dataType NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)descriptorWithShape:(NSArray<NSNumber *> *)shape
                             sequenceLengths:(NSArray<NSNumber *> *)sequenceLengths
                             sortedSequences:(BOOL)sortedSequences
                                    dataType:(MLCDataType)dataType NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCEmbeddingDescriptor : NSObject
@property (readonly, nonatomic) NSNumber *embeddingCount NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSNumber *embeddingDimension NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable) NSNumber *paddingIndex NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable) NSNumber *maximumNorm NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable) NSNumber *pNorm NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)descriptorWithEmbeddingCount:(NSNumber *)embeddingCount
                                   embeddingDimension:(NSNumber *)embeddingDimension NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)descriptorWithEmbeddingCount:(NSNumber *)embeddingCount
                                   embeddingDimension:(NSNumber *)embeddingDimension
                                         paddingIndex:(nullable NSNumber *)paddingIndex
                                          maximumNorm:(nullable NSNumber *)maximumNorm
                                                pNorm:(nullable NSNumber *)pNorm
                            scalesGradientByFrequency:(BOOL)scalesGradientByFrequency NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCConvolutionDescriptor : NSObject
@property (readonly, nonatomic) NSUInteger kernelWidth NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger kernelHeight NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger strideInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger strideInY NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger dilationRateInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger dilationRateInY NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) MLCPaddingPolicy paddingPolicy NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger paddingSizeInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger paddingSizeInY NS_REFINED_FOR_SWIFT;
+ (instancetype)descriptorWithType:(MLCConvolutionType)convolutionType
                       kernelSizes:(NSArray<NSNumber *> *)kernelSizes
          inputFeatureChannelCount:(NSUInteger)inputFeatureChannelCount
         outputFeatureChannelCount:(NSUInteger)outputFeatureChannelCount
                        groupCount:(NSUInteger)groupCount
                           strides:(NSArray<NSNumber *> *)strides
                     dilationRates:(NSArray<NSNumber *> *)dilationRates
                     paddingPolicy:(MLCPaddingPolicy)paddingPolicy
                      paddingSizes:(nullable NSArray<NSNumber *> *)paddingSizes NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCPoolingDescriptor : NSObject
@property (readonly, nonatomic) MLCPoolingType poolingType NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger kernelWidth NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger kernelHeight NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger strideInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger strideInY NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger dilationRateInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger dilationRateInY NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) MLCPaddingPolicy paddingPolicy NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger paddingSizeInX NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) NSUInteger paddingSizeInY NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic) BOOL countIncludesPadding NS_REFINED_FOR_SWIFT;
+ (instancetype)maxPoolingDescriptorWithKernelSizes:(NSArray<NSNumber *> *)kernelSizes
                                            strides:(NSArray<NSNumber *> *)strides
                                      dilationRates:(NSArray<NSNumber *> *)dilationRates
                                      paddingPolicy:(MLCPaddingPolicy)paddingPolicy
                                       paddingSizes:(nullable NSArray<NSNumber *> *)paddingSizes
    NS_REFINED_FOR_SWIFT
    NS_SWIFT_NAME(init(__maxPoolingWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:));
+ (instancetype)averagePoolingDescriptorWithKernelSizes:(NSArray<NSNumber *> *)kernelSizes
                                                strides:(NSArray<NSNumber *> *)strides
                                          dilationRates:(NSArray<NSNumber *> *)dilationRates
                                          paddingPolicy:(MLCPaddingPolicy)paddingPolicy
                                           paddingSizes:(nullable NSArray<NSNumber *> *)paddingSizes
                                   countIncludesPadding:(BOOL)countIncludesPadding
    NS_REFINED_FOR_SWIFT
    NS_SWIFT_NAME(init(__averagePoolingWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:countIncludesPadding:));
+ (instancetype)l2NormPoolingDescriptorWithKernelSizes:(NSArray<NSNumber *> *)kernelSizes
                                               strides:(NSArray<NSNumber *> *)strides
                                         dilationRates:(NSArray<NSNumber *> *)dilationRates
                                         paddingPolicy:(MLCPaddingPolicy)paddingPolicy
                                          paddingSizes:(nullable NSArray<NSNumber *> *)paddingSizes
    NS_REFINED_FOR_SWIFT
    NS_SWIFT_NAME(init(__l2NormPoolingWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:));
@end

MLC_OVERLAY_WEAK
@interface MLCLayer : NSObject
@end

MLC_OVERLAY_WEAK
@interface MLCPaddingLayer : MLCLayer
+ (instancetype)layerWithReflectionPadding:(NSArray<NSNumber *> *)padding NS_REFINED_FOR_SWIFT;
+ (instancetype)layerWithSymmetricPadding:(NSArray<NSNumber *> *)padding NS_REFINED_FOR_SWIFT;
+ (instancetype)layerWithZeroPadding:(NSArray<NSNumber *> *)padding NS_REFINED_FOR_SWIFT;
+ (instancetype)layerWithConstantPadding:(NSArray<NSNumber *> *)padding
                           constantValue:(float)constantValue NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCLayerNormalizationLayer : MLCLayer
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *normalizedShape NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithNormalizedShape:(NSArray<NSNumber *> *)normalizedShape
                                             beta:(nullable MLCTensor *)beta
                                            gamma:(nullable MLCTensor *)gamma
                                  varianceEpsilon:(float)varianceEpsilon NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCSplitLayer : MLCLayer
@property (readonly, nonatomic, nullable, copy) NSArray<NSNumber *> *splitSectionLengths NS_REFINED_FOR_SWIFT;
+ (instancetype)layerWithSplitSectionLengths:(NSArray<NSNumber *> *)splitSectionLengths
                                   dimension:(NSUInteger)dimension NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCUpsampleLayer : MLCLayer
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *shape NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithShape:(NSArray<NSNumber *> *)shape NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithShape:(NSArray<NSNumber *> *)shape
                             sampleMode:(MLCSampleMode)sampleMode
                          alignsCorners:(BOOL)alignsCorners NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCSliceLayer : MLCLayer
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *start NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *end NS_REFINED_FOR_SWIFT;
@property (readonly, nonatomic, nullable, copy) NSArray<NSNumber *> *stride NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)sliceLayerWithStart:(NSArray<NSNumber *> *)start
                                         end:(NSArray<NSNumber *> *)end
                                      stride:(nullable NSArray<NSNumber *> *)stride NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCReductionLayer : MLCLayer
@property (readonly, nonatomic) NSArray<NSNumber *> *dimensions NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithReductionType:(MLCReductionType)reductionType
                                     dimensions:(NSArray<NSNumber *> *)dimensions NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCTransposeLayer : MLCLayer
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *dimensions NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithDimensions:(NSArray<NSNumber *> *)dimensions NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCReshapeLayer : MLCLayer
@property (readonly, nonatomic, copy) NSArray<NSNumber *> *shape NS_REFINED_FOR_SWIFT;
+ (nullable instancetype)layerWithShape:(NSArray<NSNumber *> *)shape NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCGraph : NSObject
- (nullable NSArray<MLCTensor *> *)splitWithSource:(MLCTensor *)source
                               splitSectionLengths:(NSArray<NSNumber *> *)splitSectionLengths
                                         dimension:(NSUInteger)dimension NS_REFINED_FOR_SWIFT;
- (nullable MLCTensor *)reshapeWithShape:(NSArray<NSNumber *> *)shape source:(MLCTensor *)source NS_REFINED_FOR_SWIFT;
- (nullable MLCTensor *)transposeWithDimensions:(NSArray<NSNumber *> *)dimensions
                                         source:(MLCTensor *)source NS_REFINED_FOR_SWIFT;
@end

MLC_OVERLAY_WEAK
@interface MLCInferenceGraph : MLCGraph
- (BOOL)executeWithInputsData:(NSDictionary<NSString *, MLCTensorData *> *)inputsData
               lossLabelsData:(nullable NSDictionary<NSString *, MLCTensorData *> *)lossLabelsData
         lossLabelWeightsData:(nullable NSDictionary<NSString *, MLCTensorData *> *)lossLabelWeightsData
                  outputsData:(nullable NSDictionary<NSString *, MLCTensorData *> *)outputsData
                    batchSize:(NSUInteger)batchSize
                      options:(MLCExecutionOptions)options
            completionHandler:(nullable MLCGraphCompletionHandler)completionHandler
    NS_SWIFT_NAME(execute(inputsData:lossLabelsData:lossLabelWeightsData:outputsData:batchSize:options:completionHandler:));
@end

MLC_OVERLAY_WEAK
@interface MLCTrainingGraph : MLCGraph
- (BOOL)executeForwardWithBatchSize:(NSUInteger)batchSize
                            options:(MLCExecutionOptions)options
                        outputsData:(nullable NSDictionary<NSString *, MLCTensorData *> *)outputsData
                  completionHandler:(nullable MLCGraphCompletionHandler)completionHandler
    NS_SWIFT_NAME(executeForward(batchSize:options:outputsData:completionHandler:));
- (BOOL)executeGradientWithBatchSize:(NSUInteger)batchSize
                             options:(MLCExecutionOptions)options
                         outputsData:(nullable NSDictionary<NSString *, MLCTensorData *> *)outputsData
                   completionHandler:(nullable MLCGraphCompletionHandler)completionHandler
    NS_SWIFT_NAME(executeGradient(batchSize:options:outputsData:completionHandler:));
- (BOOL)executeOptimizerUpdateWithOptions:(MLCExecutionOptions)options
                        completionHandler:(nullable MLCGraphCompletionHandler)completionHandler
    NS_SWIFT_NAME(executeOptimizerUpdate(options:completionHandler:));
@end

NS_ASSUME_NONNULL_END

#endif
