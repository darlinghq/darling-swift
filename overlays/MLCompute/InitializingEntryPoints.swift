// SPDX-License-Identifier: Apache-2.0
// The initializing entry points (`fc`) of the overlay's convenience initializers, which macOS's libswiftMLCompute
// exports and the Swift 6.3 compiler does not emit for convenience initializers in extensions of Objective-C classes.
// Each takes the arguments and the allocated `self` (consumed) the way the compiler's initializing entry points do. The
// convenience initializers delegate to Objective-C class factory methods, so each entry point sends the factory message
// to the allocated object's own class, as delegating to a factory initializer does: an allocated subclass instance
// yields an instance of that subclass (observed on macOS by probe X129). The allocated `self` is released and the
// factory's object returned. No MLCompute class is named, so nothing here binds to one. Written for Darling from the
// macOS 26 SDK's libswiftMLCompute.tbd, MLCompute.swiftinterface and MLCompute headers. Not Apple code.

import Foundation

/// Sends the class factory `name` to the class of `allocated` through `send` (given the class, the selector and the
/// class's implementation) and returns its object (+0, not an init-family method) at +1.
private func _factory<T: AnyObject>(_ allocated: AnyObject, _ name: String,
                                    _ send: (AnyObject, Selector, IMP) -> UnsafeMutableRawPointer?) -> T? {
    let selector = NSSelectorFromString(name)
    // object_getClass takes Any?; passing an AnyClass would box the metatype instead of reading the class object's isa.
    let cls = unsafeBitCast(object_getClass(allocated)!, to: AnyObject.self)
    let meta = object_getClass(cls)!
    let made = send(cls, selector, class_getMethodImplementation(meta, selector)!)
    return made.map { Unmanaged<T>.fromOpaque($0).takeUnretainedValue() }
}

private func _numbers(_ values: [Int]) -> NSArray { values as [NSNumber] as NSArray }

private typealias SendArray = @convention(c) (AnyObject, Selector, NSArray) -> UnsafeMutableRawPointer?
private typealias SendArrayEnum = @convention(c) (AnyObject, Selector, NSArray, Int32) -> UnsafeMutableRawPointer?

extension MLCTensor {
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCTensor {
        _factory(self, "tensorWithShape:") { unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(shape)) }!
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape21randomInitializerTypeABSaySiG_So09MLCRandomeF0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], randomInitializerType: MLCRandomInitializerType) -> MLCTensor {
        _factory(self, "tensorWithShape:randomInitializerType:") {
            unsafeBitCast($2, to: SendArrayEnum.self)($0, $1, _numbers(shape), randomInitializerType.rawValue)
        }!
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape8dataTypeABSaySiG_So07MLCDataE0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], dataType: MLCDataType) -> MLCTensor {
        _factory(self, "tensorWithShape:dataType:") {
            unsafeBitCast($2, to: SendArrayEnum.self)($0, $1, _numbers(shape), dataType.rawValue)
        }!
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape4data0D4TypeABSaySiG_So0A4DataCSo07MLCDataE0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], data: __owned MLCTensorData, dataType: MLCDataType) -> MLCTensor {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, AnyObject, Int32) -> UnsafeMutableRawPointer?
        return _factory(self, "tensorWithShape:data:dataType:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(shape), data, dataType.rawValue)
        }!
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE5shape12fillWithData8dataTypeABSaySiG_So8NSNumberCSo07MLCDataH0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], fillWithData: __owned NSNumber, dataType: MLCDataType) -> MLCTensor {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, NSNumber, Int32) -> UnsafeMutableRawPointer?
        return _factory(self, "tensorWithShape:fillWithData:dataType:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(shape), fillWithData, dataType.rawValue)
        }!
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize21randomInitializerTypeABSgSaySiG_SbS2iSo09MLCRandommN0Vtcfc")
    __consuming func _initializing(sequenceLengths: __owned [Int], sortedSequences: Bool, featureChannelCount: Int,
                                   batchSize: Int, randomInitializerType: MLCRandomInitializerType) -> MLCTensor? {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, Bool, Int, Int, Int32) -> UnsafeMutableRawPointer?
        return _factory(self, "tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:randomInitializerType:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(sequenceLengths), sortedSequences, featureChannelCount,
                                             batchSize, randomInitializerType.rawValue)
        }
    }
    @usableFromInline @_silgen_name("$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize4dataABSgSaySiG_SbS2iSo0A4DataCSgtcfc")
    __consuming func _initializing(sequenceLengths: __owned [Int], sortedSequences: Bool, featureChannelCount: Int,
                                   batchSize: Int, data: __owned MLCTensorData?) -> MLCTensor? {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, Bool, Int, Int, AnyObject?) -> UnsafeMutableRawPointer?
        return _factory(self, "tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:data:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(sequenceLengths), sortedSequences, featureChannelCount,
                                             batchSize, data)
        }
    }
}

extension MLCTensorDescriptor {
    @usableFromInline @_silgen_name("$sSo19MLCTensorDescriptorC9MLComputeE5shape8dataTypeABSgSaySiG_So07MLCDataF0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], dataType: MLCDataType) -> MLCTensorDescriptor? {
        _factory(self, "descriptorWithShape:dataType:") {
            unsafeBitCast($2, to: SendArrayEnum.self)($0, $1, _numbers(shape), dataType.rawValue)
        }
    }
    @usableFromInline @_silgen_name("$sSo19MLCTensorDescriptorC9MLComputeE5shape15sequenceLengths15sortedSequences8dataTypeABSgSaySiG_AISbSo07MLCDataJ0Vtcfc")
    __consuming func _initializing(shape: __owned [Int], sequenceLengths: __owned [Int], sortedSequences: Bool,
                                   dataType: MLCDataType) -> MLCTensorDescriptor? {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, NSArray, Bool, Int32) -> UnsafeMutableRawPointer?
        return _factory(self, "descriptorWithShape:sequenceLengths:sortedSequences:dataType:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(shape), _numbers(sequenceLengths), sortedSequences,
                                             dataType.rawValue)
        }
    }
}

extension MLCEmbeddingDescriptor {
    @usableFromInline @_silgen_name("$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9DimensionABSgSi_Sitcfc")
    __consuming func _initializing(embeddingCount: Int, embeddingDimension: Int) -> MLCEmbeddingDescriptor? {
        typealias Send = @convention(c) (AnyObject, Selector, NSNumber, NSNumber) -> UnsafeMutableRawPointer?
        return _factory(self, "descriptorWithEmbeddingCount:embeddingDimension:") {
            unsafeBitCast($2, to: Send.self)($0, $1, embeddingCount as NSNumber, embeddingDimension as NSNumber)
        }
    }
    @usableFromInline @_silgen_name("$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9Dimension12paddingIndex11maximumNorm01pJ025scalesGradientByFrequencyABSgSi_S2iSgSfSgALSbtcfc")
    __consuming func _initializing(embeddingCount: Int, embeddingDimension: Int, paddingIndex: Int?, maximumNorm: Float?,
                                   pNorm: Float?, scalesGradientByFrequency: Bool) -> MLCEmbeddingDescriptor? {
        typealias Send = @convention(c) (AnyObject, Selector, NSNumber, NSNumber, NSNumber?, NSNumber?, NSNumber?, Bool)
            -> UnsafeMutableRawPointer?
        return _factory(self,
                        "descriptorWithEmbeddingCount:embeddingDimension:paddingIndex:maximumNorm:pNorm:scalesGradientByFrequency:") {
            unsafeBitCast($2, to: Send.self)($0, $1, embeddingCount as NSNumber, embeddingDimension as NSNumber,
                                             paddingIndex as NSNumber?, maximumNorm as NSNumber?, pNorm as NSNumber?,
                                             scalesGradientByFrequency)
        }
    }
}

extension MLCConvolutionDescriptor {
    @usableFromInline @_silgen_name("$sSo24MLCConvolutionDescriptorC9MLComputeE4type11kernelSizes24inputFeatureChannelCount06outputhiJ005groupJ07strides13dilationRates13paddingPolicyABSo0A4TypeV_Si6height_Si5widthtS4i1y_Si1xtSiAP_SiAQtAC010MLCPaddingQ0Otcfc")
    __consuming func _initializing(type: MLCConvolutionType, kernelSizes: (height: Int, width: Int),
                                   inputFeatureChannelCount: Int, outputFeatureChannelCount: Int, groupCount: Int,
                                   strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int),
                                   paddingPolicy: __owned MLCPaddingPolicy) -> MLCConvolutionDescriptor {
        typealias Send = @convention(c) (AnyObject, Selector, Int32, NSArray, Int, Int, Int, NSArray, NSArray, Int32,
                                         NSArray?) -> UnsafeMutableRawPointer?
        let sizes = paddingPolicy.objcSizes.map { $0 as NSArray }
        return _factory(self, "descriptorWithType:kernelSizes:inputFeatureChannelCount:outputFeatureChannelCount:"
                              + "groupCount:strides:dilationRates:paddingPolicy:paddingSizes:") {
            unsafeBitCast($2, to: Send.self)($0, $1, type.rawValue, _numbers([kernelSizes.height, kernelSizes.width]),
                                             inputFeatureChannelCount, outputFeatureChannelCount, groupCount,
                                             _numbers([strides.y, strides.x]),
                                             _numbers([dilationRates.y, dilationRates.x]),
                                             paddingPolicy.objcPolicy.rawValue, sizes)
        }!
    }
}

extension MLCPoolingDescriptor {
    @usableFromInline @_silgen_name("$sSo20MLCPoolingDescriptorC9MLComputeE4type11kernelSizes7strides13dilationRates13paddingPolicyAbC0A4TypeO_Si6height_Si5widthtSi1y_Si1xtSiAM_SiANtAC010MLCPaddingK0Otcfc")
    __consuming func _initializing(type: __owned MLCPoolingType, kernelSizes: (height: Int, width: Int),
                                   strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int),
                                   paddingPolicy: __owned MLCPaddingPolicy) -> MLCPoolingDescriptor {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, NSArray, NSArray, Int32, NSArray?)
            -> UnsafeMutableRawPointer?
        typealias SendAverage = @convention(c) (AnyObject, Selector, NSArray, NSArray, NSArray, Int32, NSArray?, Bool)
            -> UnsafeMutableRawPointer?
        let kernel = _numbers([kernelSizes.height, kernelSizes.width])
        let stride = _numbers([strides.y, strides.x])
        let dilation = _numbers([dilationRates.y, dilationRates.x])
        let policy = paddingPolicy.objcPolicy.rawValue
        let sizes = paddingPolicy.objcSizes.map { $0 as NSArray }
        let rest = "WithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:"
        switch type {
        case .max:
            return _factory(self, "maxPoolingDescriptor" + rest) {
                unsafeBitCast($2, to: Send.self)($0, $1, kernel, stride, dilation, policy, sizes)
            }!
        case let .average(countIncludesPadding):
            return _factory(self, "averagePoolingDescriptor" + rest + "countIncludesPadding:") {
                unsafeBitCast($2, to: SendAverage.self)($0, $1, kernel, stride, dilation, policy, sizes,
                                                        countIncludesPadding)
            }!
        case .l2Norm:
            return _factory(self, "l2NormPoolingDescriptor" + rest) {
                unsafeBitCast($2, to: Send.self)($0, $1, kernel, stride, dilation, policy, sizes)
            }!
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }
}

extension MLCPaddingLayer {
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE17reflectionPaddingABSaySiG_tcfc")
    __consuming func _initializing(reflectionPadding: __owned [Int]) -> MLCPaddingLayer {
        _factory(self, "layerWithReflectionPadding:") {
            unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(reflectionPadding))
        }!
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE16symmetricPaddingABSaySiG_tcfc")
    __consuming func _initializing(symmetricPadding: __owned [Int]) -> MLCPaddingLayer {
        _factory(self, "layerWithSymmetricPadding:") {
            unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(symmetricPadding))
        }!
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE11zeroPaddingABSaySiG_tcfc")
    __consuming func _initializing(zeroPadding: __owned [Int]) -> MLCPaddingLayer {
        _factory(self, "layerWithZeroPadding:") { unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(zeroPadding)) }!
    }
    @usableFromInline @_silgen_name("$sSo15MLCPaddingLayerC9MLComputeE15constantPadding0D5ValueABSaySiG_Sftcfc")
    __consuming func _initializing(constantPadding: __owned [Int], constantValue: Float) -> MLCPaddingLayer {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, Float) -> UnsafeMutableRawPointer?
        return _factory(self, "layerWithConstantPadding:constantValue:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(constantPadding), constantValue)
        }!
    }
}

extension MLCLayerNormalizationLayer {
    private typealias SendNormalization = @convention(c) (AnyObject, Selector, NSArray, AnyObject?, AnyObject?, Float)
        -> UnsafeMutableRawPointer?

    @usableFromInline @_silgen_name("$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCAKSftcfc")
    __consuming func _initializing(normalizedShape: __owned [Int], beta: __owned MLCTensor, gamma: __owned MLCTensor,
                                   varianceEpsilon: Float) -> MLCLayerNormalizationLayer? {
        _initializing(normalizedShape: normalizedShape, beta: Optional(beta), gamma: Optional(gamma),
                      varianceEpsilon: varianceEpsilon)
    }
    @usableFromInline @_silgen_name("$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCSgALSftcfc")
    __consuming func _initializing(normalizedShape: __owned [Int], beta: __owned MLCTensor?, gamma: __owned MLCTensor?,
                                   varianceEpsilon: Float) -> MLCLayerNormalizationLayer? {
        _factory(self, "layerWithNormalizedShape:beta:gamma:varianceEpsilon:") {
            unsafeBitCast($2, to: SendNormalization.self)($0, $1, _numbers(normalizedShape), beta, gamma, varianceEpsilon)
        }
    }
}

extension MLCSplitLayer {
    @usableFromInline @_silgen_name("$sSo13MLCSplitLayerC9MLComputeE19splitSectionLengths9dimensionABSaySiG_Sitcfc")
    __consuming func _initializing(splitSectionLengths: __owned [Int], dimension: Int) -> MLCSplitLayer {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, Int) -> UnsafeMutableRawPointer?
        return _factory(self, "layerWithSplitSectionLengths:dimension:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(splitSectionLengths), dimension)
        }!
    }
}

extension MLCUpsampleLayer {
    @usableFromInline @_silgen_name("$sSo16MLCUpsampleLayerC9MLComputeE5shapeABSgSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCUpsampleLayer? {
        _factory(self, "layerWithShape:") { unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(shape)) }
    }
    @usableFromInline @_silgen_name("$sSo16MLCUpsampleLayerC9MLComputeE5shape10sampleMode13alignsCornersABSgSaySiG_So09MLCSampleF0VSbtcfc")
    __consuming func _initializing(shape: __owned [Int], sampleMode: MLCSampleMode, alignsCorners: Bool) -> MLCUpsampleLayer? {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, Int32, Bool) -> UnsafeMutableRawPointer?
        return _factory(self, "layerWithShape:sampleMode:alignsCorners:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(shape), sampleMode.rawValue, alignsCorners)
        }
    }
}

extension MLCSliceLayer {
    @usableFromInline @_silgen_name("$sSo13MLCSliceLayerC9MLComputeE5start3end6strideABSgSaySiG_A2HSgtcfc")
    __consuming func _initializing(start: __owned [Int], end: __owned [Int], stride: __owned [Int]?) -> MLCSliceLayer? {
        typealias Send = @convention(c) (AnyObject, Selector, NSArray, NSArray, NSArray?) -> UnsafeMutableRawPointer?
        return _factory(self, "sliceLayerWithStart:end:stride:") {
            unsafeBitCast($2, to: Send.self)($0, $1, _numbers(start), _numbers(end), stride.map(_numbers))
        }
    }
}

extension MLCReductionLayer {
    @usableFromInline @_silgen_name("$sSo17MLCReductionLayerC9MLComputeE13reductionType10dimensionsABSgSo0aE0V_SaySiGtcfc")
    __consuming func _initializing(reductionType: MLCReductionType, dimensions: __owned [Int]) -> MLCReductionLayer? {
        typealias Send = @convention(c) (AnyObject, Selector, Int32, NSArray) -> UnsafeMutableRawPointer?
        return _factory(self, "layerWithReductionType:dimensions:") {
            unsafeBitCast($2, to: Send.self)($0, $1, reductionType.rawValue, _numbers(dimensions))
        }
    }
}

extension MLCTransposeLayer {
    @usableFromInline @_silgen_name("$sSo17MLCTransposeLayerC9MLComputeE10dimensionsABSgSaySiG_tcfc")
    __consuming func _initializing(dimensions: __owned [Int]) -> MLCTransposeLayer? {
        _factory(self, "layerWithDimensions:") { unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(dimensions)) }
    }
}

extension MLCReshapeLayer {
    @usableFromInline @_silgen_name("$sSo15MLCReshapeLayerC9MLComputeE5shapeABSgSaySiG_tcfc")
    __consuming func _initializing(shape: __owned [Int]) -> MLCReshapeLayer? {
        _factory(self, "layerWithShape:") { unsafeBitCast($2, to: SendArray.self)($0, $1, _numbers(shape)) }
    }
}
