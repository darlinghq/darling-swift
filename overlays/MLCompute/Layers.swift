// SPDX-License-Identifier: Apache-2.0
// The MLCompute Swift overlay, written for Darling from the public macOS 26 SDK (MLCompute.swiftinterface,
// libswiftMLCompute.tbd, the MLCompute headers) and Apple's public documentation. Not Apple code.
// This file: the tensor, tensor descriptor, layer and graph refinements, which take [Int] where Objective-C takes
// NSArray<NSNumber *>, and the async graph execution methods over the completion handler methods.

import Foundation

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCTensor {
    @inlinable public convenience init(shape: [Int]) {
        self.init(__shape: shape as [NSNumber])
    }
    @inlinable public convenience init(shape: [Int], randomInitializerType: MLCRandomInitializerType) {
        self.init(__shape: shape as [NSNumber], randomInitializerType: randomInitializerType)
    }
    @inlinable public convenience init(shape: [Int], dataType: MLCDataType) {
        self.init(__shape: shape as [NSNumber], dataType: dataType)
    }
    @inlinable public convenience init(shape: [Int], data: MLCTensorData, dataType: MLCDataType) {
        self.init(__shape: shape as [NSNumber], data: data, dataType: dataType)
    }
    @inlinable public convenience init(shape: [Int], fillWithData fillData: NSNumber, dataType: MLCDataType) {
        self.init(__shape: shape as [NSNumber], fillWithData: fillData, dataType: dataType)
    }
    @inlinable public convenience init?(sequenceLengths: [Int], sortedSequences: Bool, featureChannelCount: Int,
                                        batchSize: Int, randomInitializerType: MLCRandomInitializerType) {
        self.init(__sequenceLengths: sequenceLengths as [NSNumber], sortedSequences: sortedSequences,
                  featureChannelCount: featureChannelCount, batchSize: batchSize,
                  randomInitializerType: randomInitializerType)
    }
    @inlinable public convenience init?(sequenceLengths: [Int], sortedSequences: Bool, featureChannelCount: Int,
                                        batchSize: Int, data: MLCTensorData? = nil) {
        self.init(__sequenceLengths: sequenceLengths as [NSNumber], sortedSequences: sortedSequences,
                  featureChannelCount: featureChannelCount, batchSize: batchSize, data: data)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCTensorDescriptor {
    @inlinable public var shape: [Int] { __shape.map { Int(exactly: $0)! } }
    @inlinable public var stride: [Int] { __stride.map { Int(exactly: $0)! } }
    @inlinable public var sequenceLengths: [Int]? { __sequenceLengths?.map { Int(exactly: $0)! } }
    @inlinable public var batchSizePerSequenceStep: [Int]? { __batchSizePerSequenceStep?.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(shape: [Int], dataType: MLCDataType) {
        self.init(__shape: shape as [NSNumber], dataType: dataType)
    }
    @inlinable public convenience init?(shape: [Int], sequenceLengths: [Int], sortedSequences: Bool,
                                        dataType: MLCDataType) {
        self.init(__shape: shape as [NSNumber], sequenceLengths: sequenceLengths as [NSNumber],
                  sortedSequences: sortedSequences, dataType: dataType)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCPaddingLayer {
    @inlinable public convenience init(reflectionPadding: [Int]) {
        self.init(__reflectionPadding: reflectionPadding as [NSNumber])
    }
    @inlinable public convenience init(symmetricPadding: [Int]) {
        self.init(__symmetricPadding: symmetricPadding as [NSNumber])
    }
    @inlinable public convenience init(zeroPadding: [Int]) {
        self.init(__zeroPadding: zeroPadding as [NSNumber])
    }
    @inlinable public convenience init(constantPadding: [Int], constantValue: Float) {
        self.init(__constantPadding: constantPadding as [NSNumber], constantValue: constantValue)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCLayerNormalizationLayer {
    @inlinable public var normalizedShape: [Int] { __normalizedShape.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(normalizedShape: [Int], beta: MLCTensor, gamma: MLCTensor,
                                        varianceEpsilon: Float) {
        self.init(__normalizedShape: normalizedShape as [NSNumber], beta: beta, gamma: gamma,
                  varianceEpsilon: varianceEpsilon)
    }

    @available(macOS, introduced: 11.3, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
    @available(iOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
    @available(tvOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
    @inlinable public convenience init?(normalizedShape: [Int], beta: MLCTensor?, gamma: MLCTensor?,
                                        varianceEpsilon: Float) {
        self.init(__normalizedShape: normalizedShape as [NSNumber], beta: beta, gamma: gamma,
                  varianceEpsilon: varianceEpsilon)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCSplitLayer {
    @inlinable public var splitSectionLengths: [Int]? { __splitSectionLengths?.map { Int(exactly: $0)! } }

    @inlinable public convenience init(splitSectionLengths: [Int], dimension: Int) {
        self.init(__splitSectionLengths: splitSectionLengths as [NSNumber], dimension: dimension)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCUpsampleLayer {
    @inlinable public var shape: [Int] { __shape.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(shape: [Int]) {
        self.init(__shape: shape as [NSNumber])
    }
    @inlinable public convenience init?(shape: [Int], sampleMode: MLCSampleMode, alignsCorners: Bool) {
        self.init(__shape: shape as [NSNumber], sampleMode: sampleMode, alignsCorners: alignsCorners)
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCSliceLayer {
    @inlinable public var start: [Int] { __start.map { Int(exactly: $0)! } }
    @inlinable public var end: [Int] { __end.map { Int(exactly: $0)! } }
    @inlinable public var stride: [Int]? { __stride?.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(start: [Int], end: [Int], stride: [Int]?) {
        self.init(__start: start as [NSNumber], end: end as [NSNumber], stride: stride as [NSNumber]?)
    }
}

@available(macOS, introduced: 11.3, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCReductionLayer {
    @inlinable public var dimensions: [Int] { __dimensions.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(reductionType: MLCReductionType, dimensions: [Int]) {
        self.init(__reductionType: reductionType, dimensions: dimensions as [NSNumber])
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCTransposeLayer {
    @inlinable public var dimensions: [Int] { __dimensions.map { Int(exactly: $0)! } }

    @inlinable public convenience init?(dimensions: [Int]) {
        self.init(__dimensions: dimensions as [NSNumber])
    }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCReshapeLayer {
    @inlinable public convenience init?(shape: [Int]) {
        self.init(__shape: shape as [NSNumber])
    }
}

@available(macOS, introduced: 11.3, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.5, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCReshapeLayer {
    @inlinable public var shape: [Int] { __shape.map { Int(exactly: $0)! } }
}

@available(macOS, introduced: 11.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 14.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCGraph {
    @inlinable public func split(source: MLCTensor, splitSectionLengths: [Int], dimension: Int) -> [MLCTensor]? {
        __split(withSource: source, splitSectionLengths: splitSectionLengths as [NSNumber], dimension: dimension)
    }
    @inlinable public func reshape(shape: [Int], source: MLCTensor) -> MLCTensor? {
        __reshape(withShape: shape as [NSNumber], source: source)
    }
    @inlinable public func transpose(dimensions: [Int], source: MLCTensor) -> MLCTensor? {
        __transpose(withDimensions: dimensions as [NSNumber], source: source)
    }
}

/// The result of one completion handler call: the error if there is one, otherwise the tensor and time.
private struct GraphResult: @unchecked Sendable {
    let tensor: MLCTensor?
    let executionTime: TimeInterval
}

/// Runs `start` with a completion handler and suspends until MLCompute calls it. A handler with an error throws it.
private func execution(_ start: (@escaping MLCGraphCompletionHandler) -> Bool) async throws -> GraphResult {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<GraphResult, Error>) in
        _ = start { tensor, error, executionTime in
            if let error {
                continuation.resume(throwing: error)
            } else {
                continuation.resume(returning: GraphResult(tensor: tensor, executionTime: executionTime))
            }
        }
    }
}

@available(macOS, introduced: 12.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 15.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 15.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCInferenceGraph {
    @discardableResult
    public func execute(inputsData: [String: MLCTensorData], lossLabelsData: [String: MLCTensorData]? = nil,
                        lossLabelWeightsData: [String: MLCTensorData]? = nil,
                        outputsData: [String: MLCTensorData]? = nil, batchSize: Int,
                        options: MLCExecutionOptions = []) async throws
        -> (result: MLCTensor?, executionTime: TimeInterval) {
        let result = try await execution { handler in
            self.execute(inputsData: inputsData, lossLabelsData: lossLabelsData,
                         lossLabelWeightsData: lossLabelWeightsData, outputsData: outputsData, batchSize: batchSize,
                         options: options, completionHandler: handler)
        }
        return (result.tensor, result.executionTime)
    }
}

@available(macOS, introduced: 12.0, deprecated: 14.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(iOS, introduced: 15.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
@available(tvOS, introduced: 15.0, deprecated: 17.0, message: "Use Metal Performance Shaders Graph or BNNS instead.")
extension MLCTrainingGraph {
    @discardableResult
    public func executeForward(batchSize: Int, options: MLCExecutionOptions = [],
                               outputsData: [String: MLCTensorData]? = nil) async throws
        -> (result: MLCTensor?, executionTime: TimeInterval) {
        let result = try await execution { handler in
            self.executeForward(batchSize: batchSize, options: options, outputsData: outputsData,
                                completionHandler: handler)
        }
        return (result.tensor, result.executionTime)
    }

    @discardableResult
    public func executeGradient(batchSize: Int, options: MLCExecutionOptions = [],
                                outputsData: [String: MLCTensorData]? = nil) async throws -> TimeInterval {
        try await execution { handler in
            self.executeGradient(batchSize: batchSize, options: options, outputsData: outputsData,
                                 completionHandler: handler)
        }.executionTime
    }

    @discardableResult
    public func executeOptimizerUpdate(options: MLCExecutionOptions = []) async throws -> TimeInterval {
        try await execution { handler in
            self.executeOptimizerUpdate(options: options, completionHandler: handler)
        }.executionTime
    }
}
