// SPDX-License-Identifier: Apache-2.0
// libswiftMLCompute under Darling: the overlay loads without an MLCompute framework (its Objective-C classes and
// functions are weak), and the Swift padding policy and pooling type enums work. When an MLCompute framework is loaded
// (macOS), the refinements also round-trip through the Objective-C descriptors and layers.
// The async graph methods need a compiled MLCompute graph, which Darling cannot make; their failure path (the
// handler's NSError, thrown, as probe X126 observed on macOS) is not exercised here.
// Marker: SWIFTOVL-MLCOMPUTE-7A4C
import Darwin
import Foundation
import MLCompute

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    fflush(stdout)
    if !condition { failures += 1 }
}

func exported(_ name: String) -> Bool {
    return dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil
}

// The MLC* classes are weak and NULL without a framework; print each pointer before anything uses it.
for name in ["MLCTensor", "MLCTensorDescriptor", "MLCPoolingDescriptor", "MLCConvolutionDescriptor",
             "MLCEmbeddingDescriptor", "MLCSliceLayer", "MLCTrainingGraph"] {
    print("class \(name):", NSClassFromString(name) != nil ? "non-NULL" : "NULL")
    fflush(stdout)
}

// The library's own entry points, which inlined client code does not reach.
check(exported("$s9MLCompute16MLCPaddingPolicyOMn"), "MLCPaddingPolicy descriptor exported")
check(exported("$s9MLCompute14MLCPoolingTypeO16debugDescriptionSSvg"), "MLCPoolingType.debugDescription exported")
check(exported("$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfC"), "MLCTensor(shape:) exported")
check(exported("$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfc"), "MLCTensor(shape:) initializing entry point exported")
check(exported("$sSo20MLCPoolingDescriptorC9MLComputeE4type11kernelSizes7strides13dilationRates13paddingPolicyAbC0A4TypeO_Si6height_Si5widthtSi1y_Si1xtSiAM_SiANtAC010MLCPaddingK0Otcfc"),
      "MLCPoolingDescriptor(type:...) initializing entry point exported")
check(exported("$sSo16MLCTrainingGraphC9MLComputeE22executeOptimizerUpdate7optionsSdSo19MLCExecutionOptionsV_tYaKF"),
      "MLCTrainingGraph.executeOptimizerUpdate exported")

// Enums: resilient from here, so these go through the library's case tags and metadata.
func describe(_ policy: MLCPaddingPolicy) -> String {
    switch policy {
    case .same: return "same"
    case .valid: return "valid"
    case let .sized(y, x): return "sized \(y) \(x)"
    @unknown default: return "unknown"
    }
}
func describe(_ type: MLCPoolingType) -> String {
    switch type {
    case .max: return "max"
    case let .average(countIncludesPadding): return "average \(countIncludesPadding)"
    case .l2Norm: return "l2Norm"
    @unknown default: return "unknown"
    }
}
check(describe(.same) == "same" && describe(.valid) == "valid", "MLCPaddingPolicy same/valid")
check(describe(.sized(y: 2, x: 3)) == "sized 2 3", "MLCPaddingPolicy.sized keeps y and x")
check(describe(.max) == "max" && describe(.l2Norm) == "l2Norm", "MLCPoolingType max/l2Norm")
check(describe(.average()) == "average false", "MLCPoolingType.average defaults countIncludesPadding to false")
check(describe(.average(countIncludesPadding: true)) == "average true", "MLCPoolingType.average(true)")

@inline(never)
func roundTrips() {
    let conv = MLCConvolutionDescriptor(kernelSizes: (height: 3, width: 5), inputFeatureChannelCount: 2,
                                        outputFeatureChannelCount: 4, strides: (y: 2, x: 1),
                                        paddingPolicy: .sized(y: 1, x: 2))
    check(conv.kernelSizes == (3, 5) && conv.strides == (2, 1) && conv.dilationRates == (1, 1),
          "convolution kernel, stride and dilation")
    check(describe(conv.paddingPolicy) == "sized 1 2", "convolution padding policy round trip")

    let pool = MLCPoolingDescriptor(type: .average(countIncludesPadding: true), kernelSizes: (height: 2, width: 2))
    check(describe(pool.poolingType) == "average true" && describe(pool.paddingPolicy) == "same",
          "pooling type and default padding round trip")
    check(MLCPaddingPolicy.sized(y: 1, x: 2).debugDescription.hasSuffix(" (y: 1, x: 2)"),
          "padding policy debugDescription adds the sizes")

    let descriptor = MLCTensorDescriptor(shape: [2, 3], dataType: .float32)
    check(descriptor?.shape == [2, 3], "tensor descriptor shape")
    let slice = MLCSliceLayer(start: [0, 1], end: [2, 3], stride: nil)
    check(slice?.start == [0, 1] && slice?.end == [2, 3], "slice layer start and end")
    let embedding = MLCEmbeddingDescriptor(embeddingCount: 10, embeddingDimension: 4)
    check(embedding?.embeddingCount == 10 && embedding?.paddingIndex == nil, "embedding descriptor counts")
}

// The initializing entry points (`fc`), called through dlsym on a stand-in receiver whose class implements the
// factory selectors (Darling has no MLCompute class). They take the allocated object as the swiftself context and
// consume it; a closure passes its context borrowed, so the receiver gets one extra retain for the entry point. The
// factory must go to the receiver's own class (a subclass stays one, as probe X129 observed on macOS).
var factoryLog: [String] = []
func ints(_ array: NSArray?) -> [Int]? {
    guard let array else { return nil }
    return (array as! [NSNumber]).map { Int(truncating: $0) }
}
class FakeFactory: NSObject {
    required override init() { super.init() }
    @objc(tensorWithShape:) class func tensor(shape: NSArray) -> AnyObject {
        factoryLog.append("\(self) tensor \(ints(shape)!)")
        return self.init()
    }
    @objc(descriptorWithShape:dataType:) class func descriptor(shape: NSArray, dataType: Int32) -> AnyObject? {
        factoryLog.append("\(self) descriptor \(ints(shape)!) \(dataType)")
        return nil
    }
    @objc(averagePoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:countIncludesPadding:)
    class func averagePooling(_ kernel: NSArray, _ strides: NSArray, _ dilation: NSArray, _ policy: Int32,
                              _ sizes: NSArray?, _ counts: Bool) -> AnyObject {
        factoryLog.append("\(self) average \(ints(kernel)!) \(ints(strides)!) \(ints(dilation)!) \(policy) "
                          + "\(String(describing: ints(sizes))) \(counts)")
        return self.init()
    }
    @objc(descriptorWithType:kernelSizes:inputFeatureChannelCount:outputFeatureChannelCount:groupCount:strides:dilationRates:paddingPolicy:paddingSizes:)
    class func convolution(_ type: Int32, _ kernel: NSArray, _ input: Int, _ output: Int, _ groups: Int, _ strides: NSArray,
                           _ dilation: NSArray, _ policy: Int32, _ sizes: NSArray?) -> AnyObject {
        factoryLog.append("\(self) convolution \(type) \(ints(kernel)!) \(input) \(output) \(groups) \(ints(strides)!) "
                          + "\(ints(dilation)!) \(policy) \(String(describing: ints(sizes)))")
        return self.init()
    }
    @objc(descriptorWithEmbeddingCount:embeddingDimension:paddingIndex:maximumNorm:pNorm:scalesGradientByFrequency:)
    class func embedding(_ count: NSNumber, _ dimension: NSNumber, _ padding: NSNumber?, _ maximum: NSNumber?,
                         _ p: NSNumber?, _ scales: Bool) -> AnyObject? {
        // Swift's own formatting of the values, not NSNumber's description, which may differ between Foundations.
        factoryLog.append("\(self) embedding \(Int(truncating: count)) \(Int(truncating: dimension)) "
                          + "\(String(describing: padding.map { Int(truncating: $0) })) "
                          + "\(String(describing: maximum.map { Float(truncating: $0) })) "
                          + "\(String(describing: p.map { Float(truncating: $0) })) \(scales)")
        return self.init()
    }
    @objc(layerWithNormalizedShape:beta:gamma:varianceEpsilon:)
    class func normalization(_ shape: NSArray, _ beta: AnyObject?, _ gamma: AnyObject?, _ epsilon: Float) -> AnyObject? {
        factoryLog.append("\(self) normalization \(ints(shape)!) \(beta == nil) \(gamma == nil) \(epsilon)")
        return self.init()
    }
    private class func note(_ text: String) -> AnyObject {
        factoryLog.append("\(self) \(text)")
        return self.init()
    }
    // The remaining factories: each records its own selector and arguments. Argument widths follow the macOS 26 SDK
    // headers (NSUInteger is Int, BOOL is Bool, float is Float, every enum is int32_t).
    @objc(tensorWithShape:randomInitializerType:) class func tensorRandom(_ shape: NSArray, _ random: Int32) -> AnyObject {
        note("tensorWithShape:randomInitializerType: \(ints(shape)!) \(random)")
    }
    @objc(tensorWithShape:dataType:) class func tensorType(_ shape: NSArray, _ type: Int32) -> AnyObject {
        note("tensorWithShape:dataType: \(ints(shape)!) \(type)")
    }
    @objc(tensorWithShape:data:dataType:) class func tensorData(_ shape: NSArray, _ data: AnyObject, _ kind: Int32) -> AnyObject {
        note("tensorWithShape:data:dataType: \(ints(shape)!) \(Swift.type(of: data) == NSObject.self) \(kind)")
    }
    @objc(tensorWithShape:fillWithData:dataType:) class func tensorFill(_ shape: NSArray, _ fill: NSNumber, _ type: Int32) -> AnyObject {
        note("tensorWithShape:fillWithData:dataType: \(ints(shape)!) \(Int(truncating: fill)) \(type)")
    }
    @objc(tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:randomInitializerType:)
    class func sequenceRandom(_ lengths: NSArray, _ sorted: Bool, _ features: Int, _ batch: Int, _ random: Int32) -> AnyObject {
        note("tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:randomInitializerType: "
             + "\(ints(lengths)!) \(sorted) \(features) \(batch) \(random)")
    }
    @objc(tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:data:)
    class func sequenceData(_ lengths: NSArray, _ sorted: Bool, _ features: Int, _ batch: Int, _ data: AnyObject?) -> AnyObject {
        note("tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:data: "
             + "\(ints(lengths)!) \(sorted) \(features) \(batch) \(data == nil)")
    }
    @objc(descriptorWithShape:sequenceLengths:sortedSequences:dataType:)
    class func descriptorSequences(_ shape: NSArray, _ lengths: NSArray, _ sorted: Bool, _ type: Int32) -> AnyObject {
        note("descriptorWithShape:sequenceLengths:sortedSequences:dataType: \(ints(shape)!) \(ints(lengths)!) \(sorted) \(type)")
    }
    @objc(descriptorWithEmbeddingCount:embeddingDimension:) class func embeddingPair(_ count: NSNumber, _ dimension: NSNumber) -> AnyObject {
        note("descriptorWithEmbeddingCount:embeddingDimension: \(Int(truncating: count)) \(Int(truncating: dimension))")
    }
    @objc(layerWithReflectionPadding:) class func reflection(_ padding: NSArray) -> AnyObject {
        note("layerWithReflectionPadding: \(ints(padding)!)")
    }
    @objc(layerWithSymmetricPadding:) class func symmetric(_ padding: NSArray) -> AnyObject {
        note("layerWithSymmetricPadding: \(ints(padding)!)")
    }
    @objc(layerWithZeroPadding:) class func zero(_ padding: NSArray) -> AnyObject { note("layerWithZeroPadding: \(ints(padding)!)") }
    @objc(layerWithConstantPadding:constantValue:) class func constant(_ padding: NSArray, _ value: Float) -> AnyObject {
        note("layerWithConstantPadding:constantValue: \(ints(padding)!) \(value)")
    }
    @objc(layerWithSplitSectionLengths:dimension:) class func split(_ lengths: NSArray, _ dimension: Int) -> AnyObject {
        note("layerWithSplitSectionLengths:dimension: \(ints(lengths)!) \(dimension)")
    }
    @objc(layerWithShape:) class func layerShape(_ shape: NSArray) -> AnyObject { note("layerWithShape: \(ints(shape)!)") }
    @objc(layerWithShape:sampleMode:alignsCorners:) class func upsample(_ shape: NSArray, _ mode: Int32, _ aligns: Bool) -> AnyObject {
        note("layerWithShape:sampleMode:alignsCorners: \(ints(shape)!) \(mode) \(aligns)")
    }
    @objc(sliceLayerWithStart:end:stride:) class func slice(_ start: NSArray, _ end: NSArray, _ stride: NSArray?) -> AnyObject {
        note("sliceLayerWithStart:end:stride: \(ints(start)!) \(ints(end)!) \(String(describing: ints(stride)))")
    }
    @objc(layerWithReductionType:dimensions:) class func reduction(_ type: Int32, _ dimensions: NSArray) -> AnyObject {
        note("layerWithReductionType:dimensions: \(type) \(ints(dimensions)!)")
    }
    @objc(layerWithDimensions:) class func transpose(_ dimensions: NSArray) -> AnyObject {
        note("layerWithDimensions: \(ints(dimensions)!)")
    }
    @objc(maxPoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:)
    class func maxPooling(_ kernel: NSArray, _ strides: NSArray, _ dilation: NSArray, _ policy: Int32, _ sizes: NSArray?) -> AnyObject {
        note("maxPoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes: "
             + "\(ints(kernel)!) \(ints(strides)!) \(ints(dilation)!) \(policy) \(String(describing: ints(sizes)))")
    }
    @objc(l2NormPoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes:)
    class func l2Pooling(_ kernel: NSArray, _ strides: NSArray, _ dilation: NSArray, _ policy: Int32, _ sizes: NSArray?) -> AnyObject {
        note("l2NormPoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes: "
             + "\(ints(kernel)!) \(ints(strides)!) \(ints(dilation)!) \(policy) \(String(describing: ints(sizes)))")
    }
}
final class FakeSubclass: FakeFactory {}

@_silgen_name("mlc_fc_thunk") func mlcFcThunk()
/// Layout read by mlcompute_fc_thunk.S: self at offset 16, the entry point at offset 24 (after the object header).
final class FcBox {
    let receiver: UnsafeMutableRawPointer
    let target: UnsafeRawPointer
    init(receiver: UnsafeMutableRawPointer, target: UnsafeRawPointer) { self.receiver = receiver; self.target = target }
}

func entryPoint<F>(_ name: String, _ receiver: AnyObject, as type: F.Type) -> F? {
    guard let function = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
    // The receiver must not be a Swift closure context: -O then emits native swift_retain/swift_release on an Objective-C
    // object, which over-releases it or writes past a pure Objective-C instance. The context is a native FcBox and the
    // thunk (mlcompute_fc_thunk.S) moves self into x20.
    let box = FcBox(receiver: Unmanaged.passRetained(receiver).toOpaque(), target: UnsafeRawPointer(function))
    let thunk = unsafeBitCast(mlcFcThunk as @convention(c) () -> Void, to: UnsafeRawPointer.self)
    return unsafeBitCast((thunk, Unmanaged.passRetained(box).toOpaque()), to: type)
}

/// Calls `call` on a fresh FakeSubclass receiver and checks the factory ran on FakeSubclass with `expected`, the result
/// (when `makes`) is a new FakeSubclass, and the receiver is released afterwards.
func checkEntryPoint<F>(_ label: String, _ name: String, as type: F.Type, makes: Bool, _ expected: String,
                        _ call: (F) -> AnyObject?) {
    weak var watched: FakeSubclass?
    factoryLog = []
    do {
        let receiver = FakeSubclass()
        watched = receiver
        guard let function = entryPoint(name, receiver, as: type) else {
            check(false, "\(label) fc exported")
            return
        }
        let made = call(function)
        check(makes ? (made.map { Swift.type(of: $0) == FakeSubclass.self && $0 !== receiver } ?? false) : made == nil,
              "\(label) fc returns \(makes ? "a new FakeSubclass" : "nil")")
        check(factoryLog == ["\(FakeSubclass.self) \(expected)"], "\(label) fc sends the factory to the receiver's class: \(factoryLog)")
    }
    check(watched == nil, "\(label) fc releases its receiver")
}

// Each entry point type is wrapped in a struct: a Swift function value that goes through unsafeBitCast or a generic
// parameter is reabstracted (arguments by address, indirect result), which is not the entry point's own calling
// convention. A struct field keeps the natural one (arguments in registers, context in x20).
struct TensorEntryPoint { let call: (__owned [Int]) -> AnyObject }
struct DescriptorEntryPoint { let call: (__owned [Int], MLCDataType) -> AnyObject? }
struct PoolingEntryPoint { let call: (__owned MLCPoolingType, (height: Int, width: Int), (y: Int, x: Int), (y: Int, x: Int),
                               __owned MLCPaddingPolicy) -> AnyObject }
struct ConvolutionEntryPoint { let call: (MLCConvolutionType, (height: Int, width: Int), Int, Int, Int, (y: Int, x: Int),
                                   (y: Int, x: Int), __owned MLCPaddingPolicy) -> AnyObject }
struct EmbeddingEntryPoint { let call: (Int, Int, Int?, Float?, Float?, Bool) -> AnyObject? }
struct NormalizationEntryPoint { let call: (__owned [Int], __owned AnyObject?, __owned AnyObject?, Float) -> AnyObject? }

checkEntryPoint("MLCTensor(shape:)", "$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfc",
                as: TensorEntryPoint.self, makes: true, "tensor [2, 3]") { $0.call([2, 3]) }
checkEntryPoint("MLCTensorDescriptor(shape:dataType:)",
                "$sSo19MLCTensorDescriptorC9MLComputeE5shape8dataTypeABSgSaySiG_So07MLCDataF0Vtcfc",
                as: DescriptorEntryPoint.self, makes: false, "descriptor [4] 7") { $0.call([4], .int32) }
checkEntryPoint("MLCPoolingDescriptor(type:...)",
                "$sSo20MLCPoolingDescriptorC9MLComputeE4type11kernelSizes7strides13dilationRates13paddingPolicyAbC0A4TypeO_Si6height_Si5widthtSi1y_Si1xtSiAM_SiANtAC010MLCPaddingK0Otcfc",
                as: PoolingEntryPoint.self,
                makes: true, "average [2, 3] [4, 5] [6, 7] 2 Optional([8, 9]) true") {
    $0.call(.average(countIncludesPadding: true), (2, 3), (4, 5), (6, 7), .sized(y: 8, x: 9))
}
checkEntryPoint("MLCConvolutionDescriptor(type:...)",
                "$sSo24MLCConvolutionDescriptorC9MLComputeE4type11kernelSizes24inputFeatureChannelCount06outputhiJ005groupJ07strides13dilationRates13paddingPolicyABSo0A4TypeV_Si6height_Si5widthtS4i1y_Si1xtSiAP_SiAQtAC010MLCPaddingQ0Otcfc",
                as: ConvolutionEntryPoint.self,
                makes: true, "convolution 2 [3, 5] 16 32 4 [2, 1] [1, 3] 1 nil") {
    $0.call(.depthwise, (3, 5), 16, 32, 4, (2, 1), (1, 3), .valid)
}
checkEntryPoint("MLCEmbeddingDescriptor(embeddingCount:...)",
                "$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9Dimension12paddingIndex11maximumNorm01pJ025scalesGradientByFrequencyABSgSi_S2iSgSfSgALSbtcfc",
                as: EmbeddingEntryPoint.self,
                makes: true, "embedding 10 4 Optional(1) nil Optional(2.0) true") { $0.call(10, 4, 1, nil, 2, true) }
checkEntryPoint("MLCLayerNormalizationLayer(normalizedShape:beta:gamma:...)",
                "$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCSgALSftcfc",
                as: NormalizationEntryPoint.self,
                makes: true, "normalization [5] true false 0.5") { $0.call([5], nil, NSObject(), 0.5) }

// Every entry point, through the same fake receivers. Array-only factories share one wrapper.
struct ArrayEntryPoint { let call: (__owned [Int]) -> AnyObject? }
struct TensorRandomEntryPoint { let call: (__owned [Int], MLCRandomInitializerType) -> AnyObject? }
struct TensorTypeEntryPoint { let call: (__owned [Int], MLCDataType) -> AnyObject? }
struct TensorDataEntryPoint { let call: (__owned [Int], __owned AnyObject, MLCDataType) -> AnyObject? }
struct TensorFillEntryPoint { let call: (__owned [Int], __owned NSNumber, MLCDataType) -> AnyObject? }
struct SequenceRandomEntryPoint { let call: (__owned [Int], Bool, Int, Int, MLCRandomInitializerType) -> AnyObject? }
struct SequenceDataEntryPoint { let call: (__owned [Int], Bool, Int, Int, __owned AnyObject?) -> AnyObject? }
struct DescriptorSequencesEntryPoint { let call: (__owned [Int], __owned [Int], Bool, MLCDataType) -> AnyObject? }
struct EmbeddingPairEntryPoint { let call: (Int, Int) -> AnyObject? }
struct ConstantPaddingEntryPoint { let call: (__owned [Int], Float) -> AnyObject? }
struct NormalizationNonOptionalEntryPoint { let call: (__owned [Int], __owned AnyObject, __owned AnyObject, Float) -> AnyObject? }
struct SplitEntryPoint { let call: (__owned [Int], Int) -> AnyObject? }
struct UpsampleEntryPoint { let call: (__owned [Int], MLCSampleMode, Bool) -> AnyObject? }
struct SliceEntryPoint { let call: (__owned [Int], __owned [Int], __owned [Int]?) -> AnyObject? }
struct ReductionEntryPoint { let call: (MLCReductionType, __owned [Int]) -> AnyObject? }

func table<F>(_ label: String, _ name: String, _ type: F.Type, _ expected: String, _ call: (F) -> AnyObject?) {
    checkEntryPoint(label, name, as: type, makes: true, expected, call)
}
table("MLCTensor(shape:randomInitializerType:)", "$sSo9MLCTensorC9MLComputeE5shape21randomInitializerTypeABSaySiG_So09MLCRandomeF0Vtcfc",
      TensorRandomEntryPoint.self, "tensorWithShape:randomInitializerType: [2, 3] 1") { $0.call([2, 3], .uniform) }
table("MLCTensor(shape:dataType:)", "$sSo9MLCTensorC9MLComputeE5shape8dataTypeABSaySiG_So07MLCDataE0Vtcfc",
      TensorTypeEntryPoint.self, "tensorWithShape:dataType: [2, 3] 7") { $0.call([2, 3], .int32) }
table("MLCTensor(shape:data:dataType:)", "$sSo9MLCTensorC9MLComputeE5shape4data0D4TypeABSaySiG_So0A4DataCSo07MLCDataE0Vtcfc",
      TensorDataEntryPoint.self, "tensorWithShape:data:dataType: [2, 3] true 1") { $0.call([2, 3], NSObject(), .float32) }
table("MLCTensor(shape:fillWithData:dataType:)", "$sSo9MLCTensorC9MLComputeE5shape12fillWithData8dataTypeABSaySiG_So8NSNumberCSo07MLCDataH0Vtcfc",
      TensorFillEntryPoint.self, "tensorWithShape:fillWithData:dataType: [2, 3] 9 8") { $0.call([2, 3], 9 as NSNumber, .int8) }
table("MLCTensor(sequenceLengths:...randomInitializerType:)",
      "$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize21randomInitializerTypeABSgSaySiG_SbS2iSo09MLCRandommN0Vtcfc",
      SequenceRandomEntryPoint.self,
      "tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:randomInitializerType: [4, 2] true 8 3 2") {
    $0.call([4, 2], true, 8, 3, .glorotUniform)
}
table("MLCTensor(sequenceLengths:...data:)",
      "$sSo9MLCTensorC9MLComputeE15sequenceLengths15sortedSequences19featureChannelCount9batchSize4dataABSgSaySiG_SbS2iSo0A4DataCSgtcfc",
      SequenceDataEntryPoint.self, "tensorWithSequenceLengths:sortedSequences:featureChannelCount:batchSize:data: [4, 2] false 8 3 true") {
    $0.call([4, 2], false, 8, 3, nil)
}
table("MLCTensorDescriptor(shape:sequenceLengths:...)",
      "$sSo19MLCTensorDescriptorC9MLComputeE5shape15sequenceLengths15sortedSequences8dataTypeABSgSaySiG_AISbSo07MLCDataJ0Vtcfc",
      DescriptorSequencesEntryPoint.self, "descriptorWithShape:sequenceLengths:sortedSequences:dataType: [2, 3] [4, 5] true 5") {
    $0.call([2, 3], [4, 5], true, .int64)
}
table("MLCEmbeddingDescriptor(embeddingCount:embeddingDimension:)",
      "$sSo22MLCEmbeddingDescriptorC9MLComputeE14embeddingCount0D9DimensionABSgSi_Sitcfc",
      EmbeddingPairEntryPoint.self, "descriptorWithEmbeddingCount:embeddingDimension: 10 4") { $0.call(10, 4) }
table("MLCPaddingLayer(reflectionPadding:)", "$sSo15MLCPaddingLayerC9MLComputeE17reflectionPaddingABSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithReflectionPadding: [1, 2]") { $0.call([1, 2]) }
table("MLCPaddingLayer(symmetricPadding:)", "$sSo15MLCPaddingLayerC9MLComputeE16symmetricPaddingABSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithSymmetricPadding: [3, 4]") { $0.call([3, 4]) }
table("MLCPaddingLayer(zeroPadding:)", "$sSo15MLCPaddingLayerC9MLComputeE11zeroPaddingABSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithZeroPadding: [5, 6]") { $0.call([5, 6]) }
table("MLCPaddingLayer(constantPadding:constantValue:)", "$sSo15MLCPaddingLayerC9MLComputeE15constantPadding0D5ValueABSaySiG_Sftcfc",
      ConstantPaddingEntryPoint.self, "layerWithConstantPadding:constantValue: [1, 2] 0.25") { $0.call([1, 2], 0.25) }
table("MLCLayerNormalizationLayer(normalizedShape:beta:gamma:...) non-optional",
      "$sSo26MLCLayerNormalizationLayerC9MLComputeE15normalizedShape4beta5gamma15varianceEpsilonABSgSaySiG_So9MLCTensorCAKSftcfc",
      NormalizationNonOptionalEntryPoint.self, "normalization [5] false false 0.5") {
    $0.call([5], NSObject(), NSObject(), 0.5)
}
table("MLCSplitLayer(splitSectionLengths:dimension:)", "$sSo13MLCSplitLayerC9MLComputeE19splitSectionLengths9dimensionABSaySiG_Sitcfc",
      SplitEntryPoint.self, "layerWithSplitSectionLengths:dimension: [2, 2] 3") { $0.call([2, 2], 3) }
table("MLCUpsampleLayer(shape:)", "$sSo16MLCUpsampleLayerC9MLComputeE5shapeABSgSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithShape: [7, 8]") { $0.call([7, 8]) }
table("MLCUpsampleLayer(shape:sampleMode:alignsCorners:)",
      "$sSo16MLCUpsampleLayerC9MLComputeE5shape10sampleMode13alignsCornersABSgSaySiG_So09MLCSampleF0VSbtcfc",
      UpsampleEntryPoint.self, "layerWithShape:sampleMode:alignsCorners: [7, 8] 1 true") { $0.call([7, 8], .linear, true) }
table("MLCSliceLayer(start:end:stride:)", "$sSo13MLCSliceLayerC9MLComputeE5start3end6strideABSgSaySiG_A2HSgtcfc",
      SliceEntryPoint.self, "sliceLayerWithStart:end:stride: [0, 1] [2, 3] Optional([1, 2])") { $0.call([0, 1], [2, 3], [1, 2]) }
table("MLCReductionLayer(reductionType:dimensions:)", "$sSo17MLCReductionLayerC9MLComputeE13reductionType10dimensionsABSgSo0aE0V_SaySiGtcfc",
      ReductionEntryPoint.self, "layerWithReductionType:dimensions: 2 [1, 3]") { $0.call(.mean, [1, 3]) }
table("MLCTransposeLayer(dimensions:)", "$sSo17MLCTransposeLayerC9MLComputeE10dimensionsABSgSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithDimensions: [1, 0]") { $0.call([1, 0]) }
table("MLCReshapeLayer(shape:)", "$sSo15MLCReshapeLayerC9MLComputeE5shapeABSgSaySiG_tcfc",
      ArrayEntryPoint.self, "layerWithShape: [9, 1]") { $0.call([9, 1]) }
// The pooling entry point picks one of three factories by type; the average one is covered above.
for (type, selector) in [(MLCPoolingType.max, "max"), (.l2Norm, "l2Norm")] {
    table("MLCPoolingDescriptor(type: \(selector))",
          "$sSo20MLCPoolingDescriptorC9MLComputeE4type11kernelSizes7strides13dilationRates13paddingPolicyAbC0A4TypeO_Si6height_Si5widthtSi1y_Si1xtSiAM_SiANtAC010MLCPaddingK0Otcfc",
          PoolingEntryPoint.self,
          "\(selector)PoolingDescriptorWithKernelSizes:strides:dilationRates:paddingPolicy:paddingSizes: [2, 3] [4, 5] [6, 7] 0 nil") {
        $0.call(type, (2, 3), (4, 5), (6, 7), .same)
    }
}

// Regression: a pure Objective-C receiver class (not a Swift class). A Swift-defined class hides the failure: boxing
// its metatype gives the class itself. For a pure Objective-C class, unsafeBitCast(cls, to: AnyObject.self) goes
// through swift_getObjCClassMetadata, which returns a Swift wrapper record rather than the class object, so the
// factory message went to a non-class (commit 9c4675c, reverted).
let pureName = "DarlingPureObjCReceiver"
var pureReceiver: UnsafeRawPointer?
var pureShape: [Int]?
let pureResult = NSObject()
let pureFactory: @convention(c) (AnyObject, Selector, NSArray) -> UnsafeMutableRawPointer? = { receiver, _, shape in
    pureReceiver = unsafeBitCast(receiver, to: UnsafeRawPointer.self)
    pureShape = ints(shape)
    return Unmanaged.passUnretained(pureResult).toOpaque()
}
if let pureClass = objc_allocateClassPair(NSObject.self, pureName, 0) {
    objc_registerClassPair(pureClass)
    let added = (objc_getMetaClass(pureName) as? AnyClass).map {
        class_addMethod($0, NSSelectorFromString("tensorWithShape:"), unsafeBitCast(pureFactory, to: IMP.self), "@@:@")
    }
    check(added == true, "pure Objective-C class gets tensorWithShape: on its metaclass")
    weak var watched: AnyObject?
    do {
        // The receiver reaches the entry point through entryPoint()'s FcBox thunk, never as a Swift closure context.
        let receiver: NSObject = (pureClass as! NSObject.Type).init()
        watched = receiver
        if let function = entryPoint("$sSo9MLCTensorC9MLComputeE5shapeABSaySiG_tcfc", receiver, as: TensorEntryPoint.self) {
            let made = function.call([2, 3])
            check(made === pureResult, "pure Objective-C receiver: the factory's object is returned")
            check(pureReceiver == UnsafeRawPointer(Unmanaged.passUnretained(pureClass as AnyObject).toOpaque()),
                  "pure Objective-C receiver: the factory message goes to the class object")
            check(pureShape == [2, 3], "pure Objective-C receiver: the shape argument arrives")
        } else {
            check(false, "pure Objective-C receiver: MLCTensor(shape:) fc exported")
        }
    }
    print("step: pure Objective-C receiver scope left"); fflush(stdout)
    check(watched == nil, "pure Objective-C receiver: fc releases its receiver")
} else {
    check(false, "allocate the pure Objective-C receiver class")
}

if NSClassFromString("MLCTensor") != nil {
    roundTrips()
} else {
    print("note: no MLCompute framework loaded; Objective-C round trips skipped")
}

print("SWIFTOVL-MLCOMPUTE-7A4C", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
