// SPDX-License-Identifier: Apache-2.0
// libswiftMLCompute under Darling: the overlay loads without an MLCompute framework (its Objective-C classes and
// functions are weak), and the Swift padding policy and pooling type enums work. When an MLCompute framework is loaded
// (macOS), the refinements also round-trip through the Objective-C descriptors and layers.
// The async graph methods need a compiled MLCompute graph, which Darling cannot make; their failure path (the
// handler's NSError, thrown, as probe X126 observed on macOS) is not exercised here.
// Marker: SWIFTOVL-MLCOMPUTE-5E1D
import Darwin
import Foundation
import MLCompute

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func exported(_ name: String) -> Bool {
    return dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) != nil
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

if NSClassFromString("MLCTensor") != nil {
    roundTrips()
} else {
    print("note: no MLCompute framework loaded; Objective-C round trips skipped")
}

print("SWIFTOVL-MLCOMPUTE-5E1D", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
