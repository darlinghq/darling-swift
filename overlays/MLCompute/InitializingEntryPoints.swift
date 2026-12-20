// SPDX-License-Identifier: Apache-2.0
// The initializing entry points (`fc`) of the overlay's convenience initializers, which macOS's libswiftMLCompute
// exports and the Swift 6.3 compiler does not emit for convenience initializers in extensions of Objective-C classes.
// Each takes the arguments and the allocated `self` (consumed) the way the compiler's initializing entry points do, and
// returns the object the convenience initializer makes on the extended class itself, so an allocated subclass
// instance yields a base-class object; the allocated `self` is released. Written for Darling from the
// macOS 26 SDK's libswiftMLCompute.tbd and MLCompute.swiftinterface. Not Apple code.

import Foundation

extension MLCTensor {
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCTensor {
        MLCTensor(shape: shape)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape21randomInitializerTypeABSaySiG_So09MLCRandomeF0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], randomInitializerType: MLCRandomInitializerType) -> MLCTensor {
        MLCTensor(shape: shape, randomInitializerType: randomInitializerType)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape8dataTypeABSaySiG_So07MLCDataE0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], dataType: MLCDataType) -> MLCTensor {
        MLCTensor(shape: shape, dataType: dataType)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape4data0D4TypeABSaySiG_So0A4DataCSo07MLCDataE0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], data: __owned MLCTensorData, dataType: MLCDataType) -> MLCTensor {
        MLCTensor(shape: shape, data: data, dataType: dataType)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape12fillWithData8dataTypeABSaySiG_So8NSNumberCSo07MLCDataH0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], fillWithData: __owned NSNumber, dataType: MLCDataType) -> MLCTensor {
        MLCTensor(shape: shape, fillWithData: fillWithData, dataType: dataType)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize21randomInitializerTypeABSgSaySiG_SbS2iSo09MLCRandommN0Vtcfc")
    __consuming func _initializing(sequenceLengths: __owned [Int], sortedSequences: Bool, featureChannelCount: Int,
                                   batchSize: Int, randomInitializerType: MLCRandomInitializerType) -> MLCTensor? {
        MLCTensor(sequenceLengths: sequenceLengths, sortedSequences: sortedSequences,
                  featureChannelCount: featureChannelCount, batchSize: batchSize,
                  randomInitializerType: randomInitializerType)
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize4dataABSgSaySiG_SbS2iSo0A4DataCSgtcfc")
    __consuming func _initializing(sequenceLengths: __owned [Int], sortedSequences: Bool, featureChannelCount: Int,
                                   batchSize: Int, data: __owned MLCTensorData?) -> MLCTensor? {
        MLCTensor(sequenceLengths: sequenceLengths, sortedSequences: sortedSequences,
                  featureChannelCount: featureChannelCount, batchSize: batchSize, data: data)
    }
}

extension MLCTensorDescriptor {
    @usableFromInline @_silgen_name("$sSo19MLCTensorDescriptorC9MLComputeE5shape8dataTypeABSgSaySiG_So07MLCDataF0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], dataType: MLCDataType) -> MLCTensorDescriptor? {
        MLCTensorDescriptor(shape: shape, dataType: dataType)
    }
    @usableFromInline @_silgen_name("$sSo19MLCTensorDescriptorC9MLComputeE5shape15sequenceLengths15sortedSequences8dataTypeABSgSaySiG_AISbSo07MLCDataJ0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], sequenceLengths: __owned [Int], sortedSequences: Bool,
                                   dataType: MLCDataType) -> MLCTensorDescriptor? {
        MLCTensorDescriptor(shape: shape, sequenceLengths: sequenceLengths, sortedSequences: sortedSequences,
                            dataType: dataType)
    }
}

extension MLCEmbeddingDescriptor {
    @usableFromInline @_silgen_name("$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9DimensionABSgSi_Sitcfc")
    __consuming func _initializing(embeddingCount: Int, embeddingDimension: Int) -> MLCEmbeddingDescriptor? {
        MLCEmbeddingDescriptor(embeddingCount: embeddingCount, embeddingDimension: embeddingDimension)
    }
    @usableFromInline @_silgen_name("$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9Dimension12paddingIndex11maximumNorm01pJ025scalesGradientByFrequencyABSgSi_S2iSgSfSgALSbtcfc")
    __consuming func _initializing(embeddingCount: Int, embeddingDimension: Int, paddingIndex: Int?, maximumNorm: Float?,
                                   pNorm: Float?, scalesGradientByFrequency: Bool) -> MLCEmbeddingDescriptor? {
        MLCEmbeddingDescriptor(embeddingCount: embeddingCount, embeddingDimension: embeddingDimension,
                               paddingIndex: paddingIndex, maximumNorm: maximumNorm, pNorm: pNorm,
                               scalesGradientByFrequency: scalesGradientByFrequency)
    }
}

extension MLCConvolutionDescriptor {
    @usableFromInline @_silgen_name("$sSo24MLCConvolutionDescriptorC9MLComputeE4type11kernelSizes24inputFeatureChannelCount06outputhiJ005groupJ07strides13dilationRates13paddingPolicyABSo0A4TypeV_Si6height_Si5widthtS4i1y_Si1xtSiAP_SiAQtAC010MLCPaddingQ0Otcfc")
    __consuming func _initializing(type: MLCConvolutionType, kernelSizes: (height: Int, width: Int),
                                   inputFeatureChannelCount: Int, outputFeatureChannelCount: Int, groupCount: Int,
                                   strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int),
                                   paddingPolicy: __owned MLCPaddingPolicy) -> MLCConvolutionDescriptor {
        MLCConvolutionDescriptor(type: type, kernelSizes: kernelSizes, inputFeatureChannelCount: inputFeatureChannelCount,
                                 outputFeatureChannelCount: outputFeatureChannelCount, groupCount: groupCount,
                                 strides: strides, dilationRates: dilationRates, paddingPolicy: paddingPolicy)
    }
}

extension MLCPoolingDescriptor {
    @usableFromInline @_silgen_name("$sSo20MLCPoolingDescriptorC9MLComputeE4type11kernelSizes7strides13dilationRates13paddingPolicyAbC0A4TypeO_Si6height_Si5widthtSi1y_Si1xtSiAM_SiANtAC010MLCPaddingK0Otcfc")
    __consuming func _initializing(type: __owned MLCPoolingType, kernelSizes: (height: Int, width: Int),
                                   strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int),
                                   paddingPolicy: __owned MLCPaddingPolicy) -> MLCPoolingDescriptor {
        MLCPoolingDescriptor(type: type, kernelSizes: kernelSizes, strides: strides, dilationRates: dilationRates,
                             paddingPolicy: paddingPolicy)
    }
}

extension MLCPaddingLayer {
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE17reflectionPaddingABSaySiG_tcfc")
    __consuming func _initializing(reflectionPadding: __owned [Int]) -> MLCPaddingLayer {
        MLCPaddingLayer(reflectionPadding: reflectionPadding)
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE16symmetricPaddingABSaySiG_tcfc")
    __consuming func _initializing(symmetricPadding: __owned [Int]) -> MLCPaddingLayer {
        MLCPaddingLayer(symmetricPadding: symmetricPadding)
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE11zeroPaddingABSaySiG_tcfc")
    __consuming func _initializing(zeroPadding: __owned [Int]) -> MLCPaddingLayer {
        MLCPaddingLayer(zeroPadding: zeroPadding)
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE15constantPadding0D5ValueABSaySiG_Sftcfc")
    __consuming func _initializing(constantPadding: __owned [Int], constantValue: Float) -> MLCPaddingLayer {
        MLCPaddingLayer(constantPadding: constantPadding, constantValue: constantValue)
    }
}

extension MLCLayerNormalizationLayer {
    @usableFromInline @_silgen_name("$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCAKSftcfc")
    __consuming func _initializing(normalizedShape: __owned [Int], beta: __owned MLCTensor, gamma: __owned MLCTensor,
                                   varianceEpsilon: Float) -> MLCLayerNormalizationLayer? {
        MLCLayerNormalizationLayer(normalizedShape: normalizedShape, beta: beta, gamma: gamma,
                                   varianceEpsilon: varianceEpsilon)
    }
    @usableFromInline @_silgen_name("$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCSgALSftcfc")
    __consuming func _initializing(normalizedShape: __owned [Int], beta: __owned MLCTensor?, gamma: __owned MLCTensor?,
                                   varianceEpsilon: Float) -> MLCLayerNormalizationLayer? {
        MLCLayerNormalizationLayer(normalizedShape: normalizedShape, beta: beta, gamma: gamma,
                                   varianceEpsilon: varianceEpsilon)
    }
}

extension MLCSplitLayer {
    @usableFromInline @_silgen_name("$sSo13MLCSplitLayerC9MLComputeE19splitSectionLengths9dimensionABSaySiG_Sitcfc")
    __consuming func _initializing(splitSectionLengths: __owned [Int], dimension: Int) -> MLCSplitLayer {
        MLCSplitLayer(splitSectionLengths: splitSectionLengths, dimension: dimension)
    }
}

extension MLCUpsampleLayer {
    @usableFromInline @_silgen_name("$sSo16MLCUpsampleLayerC9MLComputeE5shapeABSgSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCUpsampleLayer? {
        MLCUpsampleLayer(shape: shape)
    }
    @usableFromInline @_silgen_name("$sSo16MLCUpsampleLayerC9MLComputeE5shape10sampleMode13alignsCornersABSgSaySiG_So09MLCSampleF0VSbtcfc")
    __consuming func _initializing(shape: __owned [Int], sampleMode: MLCSampleMode, alignsCorners: Bool) -> MLCUpsampleLayer? {
        MLCUpsampleLayer(shape: shape, sampleMode: sampleMode, alignsCorners: alignsCorners)
    }
}

extension MLCSliceLayer {
    @usableFromInline @_silgen_name("$sSo13MLCSliceLayerC9MLComputeE5start3end6strideABSgSaySiG_A2HSgtcfc")
    __consuming func _initializing(start: __owned [Int], end: __owned [Int], stride: __owned [Int]?) -> MLCSliceLayer? {
        MLCSliceLayer(start: start, end: end, stride: stride)
    }
}

extension MLCReductionLayer {
    @usableFromInline @_silgen_name("$sSo17MLCReductionLayerC9MLComputeE13reductionType10dimensionsABSgSo0aE0V_SaySiGtcfc")
    __consuming func _initializing(reductionType: MLCReductionType, dimensions: __owned [Int]) -> MLCReductionLayer? {
        MLCReductionLayer(reductionType: reductionType, dimensions: dimensions)
    }
}

extension MLCTransposeLayer {
    @usableFromInline @_silgen_name("$sSo17MLCTransposeLayerC9MLComputeE10dimensionsABSgSaySiG_tcfc")
    __consuming func _initializing(dimensions: __owned [Int]) -> MLCTransposeLayer? {
        MLCTransposeLayer(dimensions: dimensions)
    }
}

extension MLCReshapeLayer {
    @usableFromInline @_silgen_name("$sSo15MLCReshapeLayerC9MLComputeE5shapeABSgSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCReshapeLayer? {
        MLCReshapeLayer(shape: shape)
    }
}
