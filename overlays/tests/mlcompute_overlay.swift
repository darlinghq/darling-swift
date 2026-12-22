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
        step("FakeFactory.tensor entered on \(self)")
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
}
final class FakeSubclass: FakeFactory {}

func step(_ message: String) {
    print("step: \(message)")
    fflush(stdout)
}

func entryPoint<F>(_ name: String, _ receiver: AnyObject, as type: F.Type) -> F? {
    guard let function = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
    return unsafeBitCast((function, Unmanaged.passRetained(receiver).toOpaque()), to: type)
}

/// Calls `call` on a fresh FakeSubclass receiver and checks the factory ran on FakeSubclass with `expected`, the result
/// (when `makes`) is a new FakeSubclass, and the receiver is released afterwards.
func checkEntryPoint<F>(_ label: String, _ name: String, as type: F.Type, makes: Bool, _ expected: String,
                        _ call: (F) -> AnyObject?) {
    weak var watched: FakeSubclass?
    factoryLog = []
    step("\(label): begin")
    do {
        let receiver = FakeSubclass()
        watched = receiver
        guard let function = entryPoint(name, receiver, as: type) else {
            check(false, "\(label) fc exported")
            return
        }
        step("\(label): dlsym ok, calling")
        let made = call(function)
        step("\(label): returned")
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

if NSClassFromString("MLCTensor") != nil {
    roundTrips()
} else {
    print("note: no MLCompute framework loaded; Objective-C round trips skipped")
}

print("SWIFTOVL-MLCOMPUTE-7A4C", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
