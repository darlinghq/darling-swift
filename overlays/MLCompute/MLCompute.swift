// SPDX-License-Identifier: Apache-2.0
// The MLCompute Swift overlay, written for Darling from the public macOS 26 SDK (MLCompute.swiftinterface,
// libswiftMLCompute.tbd, the MLCompute headers) and Apple's public documentation. Not Apple code.
// This file: the Swift padding policy and pooling type enums and the descriptor refinements. Darling has no MLCompute
// framework; the Objective-C side is the weak clang module in shims/, so these members need one loaded to be used.

@_exported import MLCompute // Clang module
import Foundation

/// The debug description functions are weak imports, NULL without an MLCompute framework; calling one then jumps to NULL.
@usableFromInline internal func _requireMLComputeFunction(_ name: String) {
    guard dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil else {
        fatalError("MLCompute framework is not loaded: \(name) is missing")
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
public enum MLCPaddingPolicy {
    case same
    case valid
    case sized(y: Int, x: Int)

    @inlinable internal var objcPolicy: __MLCPaddingPolicy {
        switch self {
        case .same: return .same
        case .valid: return .valid
        case .sized: return .usePaddingSize
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }

    @inlinable internal var objcSizes: [NSNumber]? {
        guard case let .sized(y, x) = self else { return nil }
        return [y, x] as [NSNumber]
    }

    @inlinable public var debugDescription: String {
        _requireMLComputeFunction("MLCPaddingPolicyDebugDescription")
        let objcDescription = __MLCPaddingPolicyDebugDescription(objcPolicy)
        switch self {
        case .same, .valid:
            return objcDescription
        case let .sized(y, x):
            return objcDescription + " (y: \(y), x: \(x))"
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
public enum MLCPoolingType {
    case max
    case average(countIncludesPadding: Bool = false)
    case l2Norm

    @inlinable internal var objcPoolingType: __MLCPoolingType {
        switch self {
        case .max: return .max
        case .average(_): return .average
        case .l2Norm: return .l2Norm
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }

    @inlinable public var debugDescription: String {
        _requireMLComputeFunction("MLCPoolingTypeDebugDescription")
        let objcDescription = __MLCPoolingTypeDebugDescription(objcPoolingType)
        switch self {
        case .max:
            return objcDescription
        case .average(let countIncludesPadding):
            return objcDescription + "(Count includes padding: \(countIncludesPadding))"
        case .l2Norm:
            return objcDescription
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCEmbeddingDescriptor {
    @inlinable public var embeddingCount: Int { Int(exactly: __embeddingCount)! }
    @inlinable public var embeddingDimension: Int { Int(exactly: __embeddingDimension)! }
    @inlinable public var paddingIndex: Int? { __paddingIndex.map { Int(exactly: $0)! } }
    @inlinable public var maximumNorm: Float? { __maximumNorm.map { Float(exactly: $0)! } }
    @inlinable public var pNorm: Float? { __pNorm.map { Float(exactly: $0)! } }

    @inlinable public convenience init?(embeddingCount: Int, embeddingDimension: Int) {
        self.init(__embeddingCount: embeddingCount as NSNumber, embeddingDimension: embeddingDimension as NSNumber)
    }

    @inlinable public convenience init?(embeddingCount: Int, embeddingDimension: Int, paddingIndex: Int?,
                                        maximumNorm: Float?, pNorm: Float?, scalesGradientByFrequency: Bool) {
        self.init(__embeddingCount: embeddingCount as NSNumber, embeddingDimension: embeddingDimension as NSNumber,
                  paddingIndex: paddingIndex as NSNumber?, maximumNorm: maximumNorm as NSNumber?,
                  pNorm: pNorm as NSNumber?, scalesGradientByFrequency: scalesGradientByFrequency)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCConvolutionDescriptor {
    @inlinable public var kernelSizes: (height: Int, width: Int) { (__kernelHeight, __kernelWidth) }
    @inlinable public var strides: (y: Int, x: Int) { (__strideInY, __strideInX) }
    @inlinable public var dilationRates: (y: Int, x: Int) { (__dilationRateInY, __dilationRateInX) }

    @inlinable public var paddingPolicy: MLCPaddingPolicy {
        switch __paddingPolicy {
        case .same: return .same
        case .valid: return .valid
        case .usePaddingSize: return .sized(y: __paddingSizeInY, x: __paddingSizeInX)
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }

    @inlinable public convenience init(type: MLCConvolutionType = .standard, kernelSizes: (height: Int, width: Int),
                                       inputFeatureChannelCount: Int, outputFeatureChannelCount: Int,
                                       groupCount: Int = 1, strides: (y: Int, x: Int) = (1, 1),
                                       dilationRates: (y: Int, x: Int) = (1, 1),
                                       paddingPolicy: MLCPaddingPolicy = .same) {
        self.init(__type: type, kernelSizes: [kernelSizes.height, kernelSizes.width] as [NSNumber],
                  inputFeatureChannelCount: inputFeatureChannelCount, outputFeatureChannelCount: outputFeatureChannelCount,
                  groupCount: groupCount, strides: [strides.y, strides.x] as [NSNumber],
                  dilationRates: [dilationRates.y, dilationRates.x] as [NSNumber],
                  paddingPolicy: paddingPolicy.objcPolicy, paddingSizes: paddingPolicy.objcSizes)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCPoolingDescriptor {
    @inlinable public var poolingType: MLCPoolingType {
        switch __poolingType {
        case .max: return .max
        case .average: return .average(countIncludesPadding: __countIncludesPadding)
        case .l2Norm: return .l2Norm
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }

    @inlinable public var kernelSizes: (height: Int, width: Int) { (__kernelHeight, __kernelWidth) }
    @inlinable public var strides: (y: Int, x: Int) { (__strideInY, __strideInX) }
    @inlinable public var dilationRates: (y: Int, x: Int) { (__dilationRateInY, __dilationRateInX) }

    @inlinable public var paddingPolicy: MLCPaddingPolicy {
        switch __paddingPolicy {
        case .same: return .same
        case .valid: return .valid
        case .usePaddingSize: return .sized(y: __paddingSizeInY, x: __paddingSizeInX)
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }

    @inlinable public convenience init(type: MLCPoolingType, kernelSizes: (height: Int, width: Int),
                                       strides: (y: Int, x: Int) = (y: 1, x: 1),
                                       dilationRates: (y: Int, x: Int) = (y: 1, x: 1),
                                       paddingPolicy: MLCPaddingPolicy = .same) {
        let kernel = [kernelSizes.height, kernelSizes.width] as [NSNumber]
        let stride = [strides.y, strides.x] as [NSNumber]
        let dilation = [dilationRates.y, dilationRates.x] as [NSNumber]
        switch type {
        case .max:
            self.init(__maxPoolingWithKernelSizes: kernel, strides: stride, dilationRates: dilation,
                      paddingPolicy: paddingPolicy.objcPolicy, paddingSizes: paddingPolicy.objcSizes)
        case let .average(countIncludesPadding):
            self.init(__averagePoolingWithKernelSizes: kernel, strides: stride, dilationRates: dilation,
                      paddingPolicy: paddingPolicy.objcPolicy, paddingSizes: paddingPolicy.objcSizes,
                      countIncludesPadding: countIncludesPadding)
        case .l2Norm:
            self.init(__l2NormPoolingWithKernelSizes: kernel, strides: stride, dilationRates: dilation,
                      paddingPolicy: paddingPolicy.objcPolicy, paddingSizes: paddingPolicy.objcSizes)
        @unknown default:
            fatalError("Internal error: Unhandled case in Swift overlay")
        }
    }
}
